// lib/screens/patient/patient_dashboard.dart
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../../services/auth_service.dart';
import 'ask_nurse_page.dart';
import 'reminders_page.dart';
import 'hospital_check_page.dart';

// ── Shared theme ──────────────────────────────────────────────────────────────
class MWColors {
  static const Color bgDeep = Color(0xFF060E1C);
  static const Color bgCard = Color(0xFF0C1829);
  static const Color bgCard2 = Color(0xFF0F1E36);
  static const Color cyan = Color(0xFF00D2D2);
  static const Color cyanDim = Color(0x2600D2D2);
  static const Color cyanText = Color(0xFF7FFAFA);
  static const Color blue = Color(0xFF1E90FF);
  static const Color blueDim = Color(0x261E90FF);
  static const Color green = Color(0xFF00E0A0);
  static const Color greenDim = Color(0x2600E0A0);
  static const Color red = Color(0xFFFF6B6B);
  static const Color redDim = Color(0x26FF6B6B);
  static const Color amber = Color(0xFFFFB347);
  static const Color amberDim = Color(0x26FFB347);
  static const Color purple = Color(0xFFB07AFF);
  static const Color border = Color(0x1AFFFFFF);
  static const Color borderCyan = Color(0x4D00D2D2);
  static const Color muted = Color(0x80FFFFFF);
  static const Color muted2 = Color(0x40FFFFFF);

  static const LinearGradient gradBtn = LinearGradient(
    colors: [Color(0xFF0088BB), Color(0xFF00D2D2), Color(0xFF00E5AA)],
    stops: [0.0, 0.55, 1.0],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );
}

TextStyle poppins({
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

// ── Gradient button ───────────────────────────────────────────────────────────
class GradientButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool isLoading;

  const GradientButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: (isLoading || onPressed == null) ? null : onPressed,
      child: Container(
        width: double.infinity,
        height: 52,
        decoration: BoxDecoration(
          gradient: (onPressed == null && !isLoading) ? null : MWColors.gradBtn,
          color: (onPressed == null && !isLoading) ? MWColors.muted2 : null,
          borderRadius: BorderRadius.circular(16),
        ),
        child: isLoading
            ? const Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                      color: Color(0xFF003344), strokeWidth: 2.5),
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, color: const Color(0xFF003344), size: 18),
                    const SizedBox(width: 7),
                  ],
                  Text(label,
                      style: poppins(
                          size: 14,
                          weight: FontWeight.w700,
                          color: const Color(0xFF003344))),
                ],
              ),
      ),
    );
  }
}

// ── Connectivity Banner ───────────────────────────────────────────────────────
class ConnectivityBanner extends StatelessWidget {
  const ConnectivityBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ConnectivityResult>>(
      stream: Connectivity().onConnectivityChanged,
      builder: (context, snapshot) {
        final isOffline = snapshot.hasData &&
            snapshot.data!.every((r) => r == ConnectivityResult.none);
        return AnimatedSwitcher(
          duration: 300.ms,
          child: isOffline
              ? Container(
                  key: const ValueKey('offline'),
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                        colors: [Color(0xFFB45309), Color(0xFFD97706)]),
                  ),
                  padding:
                      const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                  child: SafeArea(
                    bottom: false,
                    child: Row(
                      children: [
                        const Icon(Icons.wifi_off_rounded,
                            color: Colors.white, size: 15),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Offline — reminders still work, syncs when connected',
                            style: poppins(size: 11.5, weight: FontWeight.w500),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : const SizedBox.shrink(key: ValueKey('online')),
        );
      },
    );
  }
}

// ── Patient Dashboard ─────────────────────────────────────────────────────────
class PatientDashboard extends StatefulWidget {
  const PatientDashboard({super.key});
  @override
  State<PatientDashboard> createState() => _PatientDashboardState();
}

class _PatientDashboardState extends State<PatientDashboard> {
  int _selectedIndex = 0;
  String _patientName = '';
  String _patientLocation = '';
  String _patientEmail = '';
  String _patientPhone = '';
  bool _loadingProfile = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    if (!mounted) return;
    setState(() => _loadingProfile = true);
    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final firebaseUser = FirebaseAuth.instance.currentUser;
      final profile = await authService.getPatientProfile();
      if (mounted) {
        setState(() {
          _patientName = profile?['fullName'] ?? '';
          _patientLocation = profile?['location'] ?? '';
          _patientPhone = profile?['phoneNumber'] ?? profile?['phone'] ?? '';
          _patientEmail = profile?['email'] ?? firebaseUser?.email ?? '';
          _loadingProfile = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingProfile = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';

    final pages = [
      AskNursePage(
        patientId: uid,
        patientName: _patientName,
        patientLocation: _patientLocation,
      ),
      RemindersPage(patientId: uid),
      const HospitalCheckPage(),
      _ProfilePage(
        name: _patientName,
        location: _patientLocation,
        email: _patientEmail,
        phone: _patientPhone,
        loading: _loadingProfile,
        onRefresh: _loadProfile,
      ),
    ];

    return Scaffold(
      backgroundColor: MWColors.bgDeep,
      body: Stack(
        children: [
          Positioned(
            top: -120,
            left: -80,
            child: Container(
              width: 400,
              height: 400,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  const Color(0xFF00A0BE).withValues(alpha: 0.12),
                  Colors.transparent,
                ]),
              ),
            ),
          ),
          Column(
            children: [
              const ConnectivityBanner(),
              Expanded(child: pages[_selectedIndex]),
            ],
          ),
        ],
      ),
      bottomNavigationBar: _BottomNav(
        selectedIndex: _selectedIndex,
        onTap: (i) => setState(() => _selectedIndex = i),
      ),
    );
  }
}

// ── Profile Page ──────────────────────────────────────────────────────────────
class _ProfilePage extends StatelessWidget {
  final String name;
  final String location;
  final String email;
  final String phone;
  final bool loading;
  final VoidCallback onRefresh;

  const _ProfilePage({
    required this.name,
    required this.location,
    required this.email,
    required this.phone,
    required this.loading,
    required this.onRefresh,
  });

  Future<void> _logout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: MWColors.bgCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title:
            Text('Log out?', style: poppins(size: 17, weight: FontWeight.w700)),
        content: Text(
          'You will be returned to the login screen.',
          style: poppins(size: 13, color: MWColors.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child:
                Text('Cancel', style: poppins(size: 13, color: MWColors.muted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Log out',
                style: poppins(
                    size: 13, weight: FontWeight.w600, color: MWColors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      final authService = Provider.of<AuthService>(context, listen: false);
      await authService.logout();
      if (context.mounted) {
        Navigator.of(context)
            .pushNamedAndRemoveUntil('/login', (route) => false);
      }
    }
  }

  void _showTerms(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _TermsSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text('My Profile',
            style: poppins(size: 20, weight: FontWeight.w700)),
        foregroundColor: Colors.white,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: MWColors.muted),
            tooltip: 'Refresh',
            onPressed: onRefresh,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        child: Column(
          children: [
            // Hero card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: MWColors.border),
                gradient: const LinearGradient(
                  colors: [Color(0xFF0C1829), Color(0xFF0A1F38)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF0088BB), Color(0xFF00D2D2)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color: MWColors.cyan.withValues(alpha: 0.25),
                          blurRadius: 20,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: loading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2),
                          )
                        : const Icon(Icons.person_rounded,
                            color: Color(0xFF003344), size: 40),
                  ),
                  const SizedBox(height: 14),
                  loading
                      ? const _Shimmer(width: 140, height: 18)
                      : Text(
                          name.isNotEmpty ? name : 'Patient',
                          style: poppins(size: 22, weight: FontWeight.w700),
                        ),
                  const SizedBox(height: 4),
                  Text('Registered Patient',
                      style: poppins(size: 13, color: MWColors.muted)),
                  const SizedBox(height: 16),
                  _StatsRow(loading: loading),
                ],
              ),
            ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.03),

            const SizedBox(height: 16),

            // Info card
            _InfoCard(
              items: [
                _InfoItem(
                  icon: Icons.email_rounded,
                  iconColor: MWColors.cyan,
                  label: 'Email',
                  value: email.isNotEmpty ? email : '—',
                ),
                _InfoItem(
                  icon: Icons.phone_rounded,
                  iconColor: MWColors.blue,
                  label: 'Phone',
                  value: phone.isNotEmpty ? phone : '—',
                ),
                _InfoItem(
                  icon: Icons.location_on_rounded,
                  iconColor: MWColors.green,
                  label: 'Location',
                  value: location.isNotEmpty ? location : '—',
                ),
              ],
              loading: loading,
            ).animate().fadeIn(delay: 100.ms),

            const SizedBox(height: 16),

            // Actions card
            _ActionCard(
              items: [
                _ActionItem(
                  icon: Icons.description_rounded,
                  iconColor: MWColors.amber,
                  label: 'Terms & Conditions',
                  onTap: () => _showTerms(context),
                ),
                const _ActionItem(
                  icon: Icons.info_rounded,
                  iconColor: MWColors.purple,
                  label: 'App Version',
                  trailing: 'v1.0.0',
                  onTap: null,
                ),
              ],
            ).animate().fadeIn(delay: 150.ms),

            const SizedBox(height: 24),

            // Logout button
            GestureDetector(
              onTap: () => _logout(context),
              child: Container(
                width: double.infinity,
                height: 54,
                decoration: BoxDecoration(
                  color: MWColors.red.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: MWColors.red.withValues(alpha: 0.35)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.logout_rounded,
                        color: MWColors.red, size: 18),
                    const SizedBox(width: 8),
                    Text('LOGOUT',
                        style: poppins(
                            size: 14,
                            weight: FontWeight.w700,
                            color: MWColors.red,
                            spacing: 1.5)),
                  ],
                ),
              ),
            ).animate().fadeIn(delay: 200.ms),
          ],
        ),
      ),
    );
  }
}

// ── Live questions counter ────────────────────────────────────────────────────
class _StatsRow extends StatelessWidget {
  final bool loading;
  const _StatsRow({required this.loading});

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(
          color: MWColors.bgCard2,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const _Shimmer(width: 100, height: 14),
      );
    }
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('questions')
          .where('patientId', isEqualTo: uid)
          .snapshots(),
      builder: (context, snap) {
        final count = snap.data?.docs.length ?? 0;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          decoration: BoxDecoration(
            color: MWColors.bgCard2,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: MWColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('$count',
                  style: poppins(
                      size: 22, weight: FontWeight.w700, color: MWColors.cyan)),
              const SizedBox(width: 8),
              Text('Questions\nAsked',
                  style: poppins(size: 12, color: MWColors.muted)),
            ],
          ),
        );
      },
    );
  }
}

// ── Info card ─────────────────────────────────────────────────────────────────
class _InfoItem {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  const _InfoItem({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });
}

class _InfoCard extends StatelessWidget {
  final List<_InfoItem> items;
  final bool loading;
  const _InfoCard({required this.items, required this.loading});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: MWColors.bgCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: MWColors.border),
      ),
      child: Column(
        children: List.generate(items.length, (i) {
          final item = items[i];
          return Column(
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: item.iconColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: Icon(item.icon, color: item.iconColor, size: 18),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.label,
                              style: poppins(size: 11, color: MWColors.muted)),
                          const SizedBox(height: 2),
                          loading
                              ? const _Shimmer(width: 160, height: 13)
                              : Text(item.value,
                                  style: poppins(
                                      size: 14, weight: FontWeight.w500)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (i < items.length - 1)
                const Divider(
                    height: 1,
                    color: MWColors.border,
                    indent: 66,
                    endIndent: 16),
            ],
          );
        }),
      ),
    );
  }
}

// ── Action card ───────────────────────────────────────────────────────────────
class _ActionItem {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String? trailing;
  final VoidCallback? onTap;
  const _ActionItem({
    required this.icon,
    required this.iconColor,
    required this.label,
    this.trailing,
    this.onTap,
  });
}

class _ActionCard extends StatelessWidget {
  final List<_ActionItem> items;
  const _ActionCard({required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: MWColors.bgCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: MWColors.border),
      ),
      child: Column(
        children: List.generate(items.length, (i) {
          final item = items[i];
          return Column(
            children: [
              InkWell(
                onTap: item.onTap,
                borderRadius: BorderRadius.circular(18),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: item.iconColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        alignment: Alignment.center,
                        child: Icon(item.icon, color: item.iconColor, size: 18),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(item.label,
                            style: poppins(size: 14, weight: FontWeight.w500)),
                      ),
                      if (item.trailing != null)
                        Text(item.trailing!,
                            style: poppins(size: 13, color: MWColors.muted))
                      else if (item.onTap != null)
                        const Icon(Icons.chevron_right_rounded,
                            color: MWColors.muted, size: 20),
                    ],
                  ),
                ),
              ),
              if (i < items.length - 1)
                const Divider(
                    height: 1,
                    color: MWColors.border,
                    indent: 66,
                    endIndent: 16),
            ],
          );
        }),
      ),
    );
  }
}

// ── Terms & Conditions sheet ──────────────────────────────────────────────────
class _TermsSheet extends StatelessWidget {
  const _TermsSheet();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.82,
      decoration: const BoxDecoration(
        color: MWColors.bgCard,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Container(
            width: 44,
            height: 4,
            margin: const EdgeInsets.only(top: 12, bottom: 16),
            decoration: BoxDecoration(
              color: MWColors.muted2,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                const Icon(Icons.description_rounded,
                    color: MWColors.amber, size: 20),
                const SizedBox(width: 8),
                Text('Terms & Conditions',
                    style: poppins(size: 18, weight: FontWeight.w700)),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text('Last updated: January 2025',
                style: poppins(size: 11, color: MWColors.muted)),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _TermsSection(
                    title: '1. Medical Disclaimer',
                    body:
                        'MediWatch is NOT a substitute for professional medical advice, diagnosis, or treatment. Always seek the advice of a qualified healthcare provider with any questions you may have regarding a medical condition. In a medical emergency, call emergency services immediately.',
                  ),
                  const _TermsSection(
                    title: '2. Use of Service',
                    body:
                        'This app connects patients with registered nurses for general health guidance only. Nurses provide informational responses and are not liable for clinical decisions made based on app content. You must be at least 18 years old or have guardian consent to use this service.',
                  ),
                  const _TermsSection(
                    title: '3. Privacy & Data',
                    body:
                        'Your personal health information is stored securely on Firebase. We do not sell or share your data with third parties. You may request deletion of your data at any time by contacting support. All data is encrypted in transit and at rest.',
                  ),
                  const _TermsSection(
                    title: '4. Nurse Conduct',
                    body:
                        'Nurses on MediWatch are verified healthcare professionals. However, responses are for informational purposes only. Nurses follow professional ethical standards and are bound by confidentiality requirements.',
                  ),
                  const _TermsSection(
                    title: '5. Medication Reminders',
                    body:
                        'Reminder notifications are provided as a convenience tool only. MediWatch is not responsible for missed medications or any health outcomes resulting from reminder failures. Always maintain your own medication schedule.',
                  ),
                  const _TermsSection(
                    title: '6. Changes to Terms',
                    body:
                        'We may update these terms from time to time. Continued use of the app after changes constitutes acceptance of the new terms. We will notify users of significant changes via the app.',
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: MWColors.cyanDim,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: MWColors.borderCyan),
                    ),
                    child: Text(
                      'By using MediWatch, you agree to these terms and acknowledge that this service is for informational purposes only and does not constitute medical care.',
                      style: poppins(
                          size: 12,
                          color: MWColors.cyanText,
                          weight: FontWeight.w500),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
                20, 8, 20, MediaQuery.of(context).padding.bottom + 16),
            child: GradientButton(
              label: 'CLOSE',
              icon: Icons.check_rounded,
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _TermsSection extends StatelessWidget {
  final String title;
  final String body;
  const _TermsSection({required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: poppins(
                  size: 13, weight: FontWeight.w700, color: MWColors.cyanText)),
          const SizedBox(height: 6),
          Text(body,
              style: poppins(size: 13, color: MWColors.muted, height: 1.6)),
        ],
      ),
    );
  }
}

// ── Shimmer placeholder ───────────────────────────────────────────────────────
class _Shimmer extends StatefulWidget {
  final double width;
  final double height;
  const _Shimmer({required this.width, required this.height});
  @override
  State<_Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<_Shimmer>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1000))
      ..repeat(reverse: true);
    _anim = Tween(begin: 0.15, end: 0.4).animate(_ctrl);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: _anim.value),
          borderRadius: BorderRadius.circular(6),
        ),
      ),
    );
  }
}

// ── Bottom navigation bar ─────────────────────────────────────────────────────
class _BottomNav extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onTap;
  const _BottomNav({required this.selectedIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.chat_rounded, Icons.chat_outlined, 'Ask Nurse'),
      (Icons.medication_rounded, Icons.medication_outlined, 'Reminders'),
      (
        Icons.local_hospital_rounded,
        Icons.local_hospital_outlined,
        'Hospitals'
      ),
      (Icons.person_rounded, Icons.person_outline_rounded, 'Profile'),
    ];

    return Container(
      decoration: BoxDecoration(
        color: MWColors.bgDeep.withValues(alpha: 0.95),
        border: const Border(
          top: BorderSide(color: MWColors.border, width: 0.8),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          child: Container(
            height: 62,
            decoration: BoxDecoration(
              color: MWColors.bgCard,
              borderRadius: BorderRadius.circular(50),
              border: Border.all(color: MWColors.border),
            ),
            padding: const EdgeInsets.all(5),
            child: Row(
              children: List.generate(items.length, (i) {
                final active = i == selectedIndex;
                final (activeIcon, icon, label) = items[i];
                return Expanded(
                  child: GestureDetector(
                    onTap: () => onTap(i),
                    behavior: HitTestBehavior.opaque,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeInOut,
                      decoration: active
                          ? BoxDecoration(
                              color: MWColors.cyanDim,
                              borderRadius: BorderRadius.circular(44),
                              border: Border.all(color: MWColors.borderCyan),
                            )
                          : BoxDecoration(
                              borderRadius: BorderRadius.circular(44),
                            ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            child: Icon(
                              active ? activeIcon : icon,
                              key: ValueKey(active),
                              color: active ? MWColors.cyan : MWColors.muted,
                              size: 22,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            label,
                            style: poppins(
                              size: 10,
                              weight:
                                  active ? FontWeight.w600 : FontWeight.w400,
                              color:
                                  active ? MWColors.cyanText : MWColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}
