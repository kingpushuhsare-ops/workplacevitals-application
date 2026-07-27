// lib/screens/nurse/analytics_screen.dart
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/firebase_service.dart';

// ── Re-export MWColors & poppins locally so all private widgets can use them ──
// (mirrors what patient_dashboard.dart exports)

TextStyle _p({
  double size = 14,
  FontWeight weight = FontWeight.w400,
  Color color = Colors.white,
  double? height,
  double spacing = 0,
}) =>
    GoogleFonts.poppins(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: spacing,
    );

class _C {
  static const bgDeep = Color(0xFF080F1A);
  static const bgCard = Color(0xFF0D1B2A);
  static const border = Color(0xFF1A2E42);
  static const muted = Color(0xFF5A7A94);
  static const muted2 = Color(0xFF2A4060);
  static const cyan = Color(0xFF00C8E0);
  static const cyanDim = Color(0xFF092535);
  static const cyanText = Color(0xFF7DD3E8);
  static const borderCyan = Color(0xFF1A4A5A);
  static const green = Color(0xFF00C896);
  static const greenDim = Color(0xFF092A20);
  static const blue = Color(0xFF0080FF);
  static const blueDim = Color(0xFF091830);
  static const amber = Color(0xFFFFA040);
  static const amberDim = Color(0xFF2A1A08);
  static const purple = Color(0xFF9060FF);
  static const red = Color(0xFFFF4060);
}

// ═════════════════════════════════════════════════════════════════════════════

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});
  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  bool _loading = true;
  String? _error;

  int _totalQuestions = 0;
  int _answeredQuestions = 0;
  int _totalNurses = 0;
  int _uniquePatients = 0;
  int _newThisMonth = 0;

  final List<int> _weeklyAsked = List.filled(7, 0);
  final List<int> _weeklyAnswered = List.filled(7, 0);
  final Map<String, int> _symptoms = {};
  final Map<String, int> _regions = {};

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await Future.wait([_loadQuestions(), _loadNurses()]);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadQuestions() async {
    final snap = await FirebaseService.questions
        .orderBy('createdAt', descending: false)
        .get();

    final now = DateTime.now();
    final todayMid = DateTime(now.year, now.month, now.day);
    final monthStart = DateTime(now.year, now.month, 1);

    final wAsked = List.filled(7, 0);
    final wAnswered = List.filled(7, 0);
    final Map<String, int> symptoms = {};
    final Map<String, int> regions = {};
    final Set<String> patients = {};
    int answered = 0;
    int newMonth = 0;

    for (final doc in snap.docs) {
      final d = doc.data() as Map<String, dynamic>;
      final status = (d['status'] ?? '') as String;
      if (status == 'answered') answered++;

      final pid = (d['patientId'] ?? '') as String;
      if (pid.isNotEmpty) patients.add(pid);

      final ts = d['createdAt'];
      DateTime? created;
      if (ts is Timestamp) created = ts.toDate();
      if (created != null) {
        if (!created.isBefore(monthStart)) newMonth++;
        final diff = todayMid
            .difference(DateTime(created.year, created.month, created.day))
            .inDays;
        if (diff >= 0 && diff < 7) {
          final idx = 6 - diff;
          wAsked[idx]++;
          if (status == 'answered') wAnswered[idx]++;
        }
      }

      final text = ((d['message'] ?? '') as String).toLowerCase();
      for (final kw in _kw) {
        if (text.contains(kw)) symptoms[kw] = (symptoms[kw] ?? 0) + 1;
      }

      final loc = (d['patientLocation'] ?? '') as String;
      if (loc.isNotEmpty) {
        final r = _tc(loc.trim());
        regions[r] = (regions[r] ?? 0) + 1;
      }
    }

    setState(() {
      _totalQuestions = snap.docs.length;
      _answeredQuestions = answered;
      _uniquePatients = patients.length;
      _newThisMonth = newMonth;
      for (int i = 0; i < 7; i++) {
        _weeklyAsked[i] = wAsked[i];
        _weeklyAnswered[i] = wAnswered[i];
      }
      _symptoms
        ..clear()
        ..addAll(symptoms);
      _regions
        ..clear()
        ..addAll(regions);
    });
  }

  Future<void> _loadNurses() async {
    final snap = await FirebaseService.nurses.get();
    if (mounted) setState(() => _totalNurses = snap.docs.length);
  }

  static const _kw = [
    'headache',
    'fever',
    'malaria',
    'cough',
    'stomach',
    'vomit',
    'diarrhea',
    'chest',
    'fatigue',
    'rash',
    'cold',
    'pain',
    'bleed',
    'swelling',
  ];

  String _tc(String s) => s
      .split(' ')
      .map((w) => w.isEmpty
          ? ''
          : '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
      .join(' ');

  double get _rate =>
      _totalQuestions == 0 ? 0 : _answeredQuestions / _totalQuestions;

  List<MapEntry<String, int>> get _topSymptoms =>
      (_symptoms.entries.toList()..sort((a, b) => b.value.compareTo(a.value)))
          .take(6)
          .toList();

  List<MapEntry<String, int>> get _topRegions =>
      (_regions.entries.toList()..sort((a, b) => b.value.compareTo(a.value)))
          .take(5)
          .toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Impact Report', style: _p(size: 20, weight: FontWeight.w700)),
            Text(DateFormat('MMMM yyyy').format(DateTime.now()),
                style: _p(size: 11, color: _C.muted)),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: _C.cyanDim,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _C.borderCyan),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                      color: _C.cyan, shape: BoxShape.circle)),
              const SizedBox(width: 5),
              Text('Live', style: _p(size: 11, color: _C.cyanText)),
            ]),
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded, size: 20, color: _C.muted),
            onPressed: _loadAll,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _C.cyan))
          : _error != null
              ? _ErrorView(error: _error!, onRetry: _loadAll)
              : RefreshIndicator(
                  onRefresh: _loadAll,
                  color: _C.cyan,
                  backgroundColor: _C.bgCard,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
                    children: [
                      const _Label('All nurses · all time'),
                      const SizedBox(height: 8),
                      _KpiGrid(
                        questions: _totalQuestions,
                        answered: _answeredQuestions,
                        nurses: _totalNurses,
                        patients: _uniquePatients,
                      ).animate().fadeIn().slideY(begin: 0.06),
                      const SizedBox(height: 20),
                      const _Label('Response rate'),
                      const SizedBox(height: 8),
                      _RateCard(
                        rate: _rate,
                        answered: _answeredQuestions,
                        total: _totalQuestions,
                        newMonth: _newThisMonth,
                      ).animate().fadeIn(delay: 80.ms),
                      const SizedBox(height: 20),
                      const _Label('Questions — last 7 days'),
                      const SizedBox(height: 8),
                      _BarChart(
                        asked: _weeklyAsked,
                        answered: _weeklyAnswered,
                      ).animate().fadeIn(delay: 120.ms),
                      if (_topSymptoms.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        const _Label('Top symptoms reported'),
                        const SizedBox(height: 8),
                        _SymptomsCard(entries: _topSymptoms)
                            .animate()
                            .fadeIn(delay: 160.ms),
                      ],
                      if (_topRegions.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        const _Label('Active regions'),
                        const SizedBox(height: 8),
                        _RegionsCard(entries: _topRegions)
                            .animate()
                            .fadeIn(delay: 200.ms),
                      ],
                    ],
                  ),
                ),
    );
  }
}

// ── Shared helpers ────────────────────────────────────────────────────────────

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);
  @override
  Widget build(BuildContext context) => Text(text.toUpperCase(),
      style: _p(size: 10.5, color: _C.muted, spacing: 0.05));
}

class _Dot extends StatelessWidget {
  final Color color;
  final String label;
  const _Dot({required this.color, required this.label});
  @override
  Widget build(BuildContext context) => Row(children: [
        Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 7),
        Text(label, style: _p(size: 12, color: _C.muted)),
      ]);
}

// ── KPI grid ─────────────────────────────────────────────────────────────────

class _KpiGrid extends StatelessWidget {
  final int questions, answered, nurses, patients;
  const _KpiGrid(
      {required this.questions,
      required this.answered,
      required this.nurses,
      required this.patients});

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        'Questions received',
        questions,
        Icons.help_outline_rounded,
        _C.cyan,
        _C.cyanDim
      ),
      (
        'Answers given',
        answered,
        Icons.check_circle_outline_rounded,
        _C.green,
        _C.greenDim
      ),
      (
        'Active nurses',
        nurses,
        Icons.medical_services_outlined,
        _C.blue,
        _C.blueDim
      ),
      (
        'Patients served',
        patients,
        Icons.people_outline_rounded,
        _C.amber,
        _C.amberDim
      ),
    ];
    return GridView.count(
      crossAxisCount: 2,
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.55,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: items
          .map((e) => _KpiCard(
                label: e.$1,
                value: e.$2,
                icon: e.$3,
                color: e.$4,
                bg: e.$5,
              ))
          .toList(),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;
  final Color color, bg;
  const _KpiCard(
      {required this.label,
      required this.value,
      required this.icon,
      required this.color,
      required this.bg});

  @override
  Widget build(BuildContext context) {
    final display =
        value >= 1000 ? '${(value / 1000).toStringAsFixed(1)}k' : '$value';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _C.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
                color: bg, borderRadius: BorderRadius.circular(9)),
            child: Icon(icon, color: color, size: 16),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(display, style: _p(size: 22, weight: FontWeight.w700)),
            Text(label, style: _p(size: 10.5, color: _C.muted)),
          ]),
        ],
      ),
    );
  }
}

// ── Response rate card ────────────────────────────────────────────────────────

class _RateCard extends StatelessWidget {
  final double rate;
  final int answered, total, newMonth;
  const _RateCard(
      {required this.rate,
      required this.answered,
      required this.total,
      required this.newMonth});

  @override
  Widget build(BuildContext context) {
    final pct = (rate * 100).toStringAsFixed(1);
    final unanswered = total - answered;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _C.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.border),
      ),
      child: Row(children: [
        SizedBox(
          width: 90,
          height: 90,
          child: Stack(alignment: Alignment.center, children: [
            PieChart(PieChartData(
              startDegreeOffset: -90,
              sectionsSpace: 2,
              centerSpaceRadius: 30,
              sections: [
                PieChartSectionData(
                    value: rate * 100,
                    color: _C.cyan,
                    radius: 14,
                    showTitle: false),
                PieChartSectionData(
                    value: (1 - rate) * 100,
                    color: const Color(0xFF0D1B2A),
                    radius: 14,
                    showTitle: false),
              ],
            )),
            Text('$pct%', style: _p(size: 13, weight: FontWeight.w700)),
          ]),
        ),
        const SizedBox(width: 20),
        Expanded(
            child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$answered answered',
                style: _p(size: 14, weight: FontWeight.w600)),
            const SizedBox(height: 8),
            _Dot(color: _C.cyan, label: 'Answered: $answered'),
            const SizedBox(height: 4),
            _Dot(color: _C.muted2, label: 'Pending: $unanswered'),
            const SizedBox(height: 4),
            _Dot(color: _C.amber, label: 'This month: $newMonth'),
          ],
        )),
      ]),
    );
  }
}

// ── Weekly bar chart ──────────────────────────────────────────────────────────

class _BarChart extends StatelessWidget {
  final List<int> asked, answered;
  const _BarChart({required this.asked, required this.answered});

  @override
  Widget build(BuildContext context) {
    final dayLabels = List.generate(7, (i) {
      final d = DateTime.now().subtract(Duration(days: 6 - i));
      return DateFormat('E').format(d);
    });
    final maxVal = ([...asked, ...answered].fold(0, math.max)).toDouble();
    final yMax = maxVal < 5 ? 5.0 : (maxVal * 1.3).ceilToDouble();

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 18, 14, 8),
      decoration: BoxDecoration(
        color: _C.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.border),
      ),
      child: Column(children: [
        const Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          _Dot(color: _C.cyan, label: 'Asked'),
          SizedBox(width: 16),
          _Dot(color: _C.green, label: 'Answered'),
        ]),
        const SizedBox(height: 16),
        SizedBox(
          height: 160,
          child: BarChart(BarChartData(
            maxY: yMax,
            minY: 0,
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              horizontalInterval: yMax / 4,
              getDrawingHorizontalLine: (_) =>
                  const FlLine(color: _C.border, strokeWidth: 0.6),
            ),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 26,
                interval: yMax / 4,
                getTitlesWidget: (v, _) => Text(v.toInt().toString(),
                    style: _p(size: 9, color: _C.muted)),
              )),
              rightTitles:
                  const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              topTitles:
                  const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (v, _) => Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(dayLabels[v.toInt()],
                      style: _p(size: 10, color: _C.muted)),
                ),
              )),
            ),
            barGroups: List.generate(
                7,
                (i) => BarChartGroupData(
                      x: i,
                      barsSpace: 4,
                      barRods: [
                        BarChartRodData(
                          toY: asked[i].toDouble(),
                          color: _C.cyan.withValues(alpha: 0.85),
                          width: 10,
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4)),
                        ),
                        BarChartRodData(
                          toY: answered[i].toDouble(),
                          color: _C.green.withValues(alpha: 0.85),
                          width: 10,
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4)),
                        ),
                      ],
                    )),
            barTouchData: BarTouchData(
              touchTooltipData: BarTouchTooltipData(
                getTooltipColor: (_) => _C.bgDeep,
                tooltipRoundedRadius: 8,
                getTooltipItem: (group, _, rod, rodIndex) => BarTooltipItem(
                  '${rodIndex == 0 ? 'Asked' : 'Answered'}\n${rod.toY.toInt()}',
                  _p(size: 11),
                ),
              ),
            ),
          )),
        ),
      ]),
    );
  }
}

// ── Symptoms ──────────────────────────────────────────────────────────────────

class _SymptomsCard extends StatelessWidget {
  final List<MapEntry<String, int>> entries;
  const _SymptomsCard({required this.entries});

  static final _colors = [
    _C.cyan,
    _C.green,
    _C.amber,
    _C.purple,
    _C.blue,
    _C.red,
  ];

  @override
  Widget build(BuildContext context) {
    final max = entries.isEmpty ? 1 : entries.first.value;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _C.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.border),
      ),
      child: Column(
        children: List.generate(entries.length, (i) {
          final e = entries[i];
          final color = _colors[i % _colors.length];
          final label = e.key.isEmpty
              ? ''
              : '${e.key[0].toUpperCase()}${e.key.substring(1)}';
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(children: [
              SizedBox(
                  width: 88,
                  child: Text(label,
                      style: _p(size: 12, color: _C.muted),
                      overflow: TextOverflow.ellipsis)),
              const SizedBox(width: 8),
              Expanded(
                  child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: e.value / max,
                  minHeight: 10,
                  backgroundColor: color.withValues(alpha: 0.12),
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
              )),
              const SizedBox(width: 10),
              SizedBox(
                  width: 28,
                  child: Text('${e.value}',
                      style: _p(size: 12), textAlign: TextAlign.right)),
            ]),
          );
        }),
      ),
    );
  }
}

// ── Regions ───────────────────────────────────────────────────────────────────

class _RegionsCard extends StatelessWidget {
  final List<MapEntry<String, int>> entries;
  const _RegionsCard({required this.entries});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _C.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.border),
      ),
      child: Column(
        children: List.generate(entries.length, (i) {
          final e = entries[i];
          final isLast = i == entries.length - 1;
          return Column(children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              child: Row(children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                      color: _C.cyanDim,
                      borderRadius: BorderRadius.circular(8)),
                  alignment: Alignment.center,
                  child: Text('${i + 1}',
                      style: _p(
                          size: 12,
                          weight: FontWeight.w700,
                          color: _C.cyanText)),
                ),
                const SizedBox(width: 12),
                Expanded(
                    child: Text(e.key,
                        style: _p(size: 13, weight: FontWeight.w500))),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _C.cyanDim,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _C.borderCyan),
                  ),
                  child: Text('${e.value} questions',
                      style: _p(size: 11, color: _C.cyanText)),
                ),
              ]),
            ),
            if (!isLast)
              const Divider(height: 1, color: _C.border, indent: 60, endIndent: 16),
          ]);
        }),
      ),
    );
  }
}

// ── Error view ────────────────────────────────────────────────────────────────

class _ErrorView extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;
  const _ErrorView({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.wifi_off_rounded, size: 48, color: _C.muted2),
            const SizedBox(height: 12),
            Text('Could not load analytics',
                style: _p(size: 15, weight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text(error,
                style: _p(size: 12, color: _C.muted),
                textAlign: TextAlign.center),
            const SizedBox(height: 20),
            GestureDetector(
              onTap: onRetry,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                decoration: BoxDecoration(
                  color: _C.cyanDim,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _C.borderCyan),
                ),
                child: Text('Retry',
                    style: _p(
                        size: 13, weight: FontWeight.w600, color: _C.cyanText)),
              ),
            ),
          ]),
        ),
      );
}
