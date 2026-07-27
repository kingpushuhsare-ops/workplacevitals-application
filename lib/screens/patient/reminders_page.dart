// lib/screens/patient/reminders_page.dart
// ─────────────────────────────────────────────────────────────────────────────
// Patient adds medication reminders → local notifications fire offline
// Patient marks Taken / Skip → logs to Firestore
// ─────────────────────────────────────────────────────────────────────────────
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import '../../services/firebase_service.dart';
import '../../models/question_model.dart';
import 'patient_dashboard.dart';

class RemindersPage extends StatefulWidget {
  final String patientId;
  const RemindersPage({super.key, required this.patientId});

  @override
  State<RemindersPage> createState() => _RemindersPageState();
}

class _RemindersPageState extends State<RemindersPage> {
  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  @override
  void initState() {
    super.initState();
    _initNotifications();
  }

  Future<void> _initNotifications() async {
    tz.initializeTimeZones();
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    await _notifications.initialize(
      const InitializationSettings(android: android, iOS: ios),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text('Medication Reminders',
            style: poppins(size: 20, weight: FontWeight.w700)),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: GradientButton(
              label: 'ADD MEDICATION',
              icon: Icons.add_rounded,
              onPressed: () => _showAddSheet(context),
            ),
          ).animate().fadeIn(delay: 50.ms),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseService.reminders
                  .where('patientId', isEqualTo: widget.patientId)
                  .where('isActive', isEqualTo: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                      child: CircularProgressIndicator(color: MWColors.cyan));
                }
                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.medication_outlined,
                            size: 56, color: MWColors.muted2),
                        const SizedBox(height: 12),
                        Text('No reminders yet.\nTap ADD MEDICATION.',
                            textAlign: TextAlign.center,
                            style: poppins(size: 14, color: MWColors.muted)),
                      ],
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: docs.length,
                  itemBuilder: (context, i) {
                    final r = ReminderModel.fromDoc(docs[i]);
                    return _ReminderCard(
                      reminder: r,
                      patientId: widget.patientId,
                      notifications: _notifications,
                      index: i,
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showAddSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddReminderSheet(
        patientId: widget.patientId,
        notifications: _notifications,
      ),
    );
  }
}

// ─── Reminder Card ────────────────────────────────────────────────────────────
class _ReminderCard extends StatelessWidget {
  final ReminderModel reminder;
  final String patientId;
  final FlutterLocalNotificationsPlugin notifications;
  final int index;

  const _ReminderCard({
    required this.reminder,
    required this.patientId,
    required this.notifications,
    required this.index,
  });

  static const _dayNames = [
    '',
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun'
  ];

  String get _daysText {
    if (reminder.days.isEmpty) return 'Every day';
    return reminder.days.map((d) => _dayNames[d]).join(', ');
  }

  Future<void> _markTaken(BuildContext context, bool taken) async {
    await FirebaseService.logDose(
      reminderId: reminder.id,
      patientId: patientId,
      taken: taken,
    );
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(taken ? 'Marked as taken ✓' : 'Skipped'),
      backgroundColor: taken ? MWColors.green : MWColors.amber,
      duration: const Duration(seconds: 2),
    ));
  }

  Future<void> _delete(BuildContext context) async {
    await FirebaseService.reminders
        .doc(reminder.id)
        .update({'isActive': false});
    await notifications.cancel(reminder.notificationId);
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Reminder deleted')));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: MWColors.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MWColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: MWColors.cyanDim,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.medication_rounded,
                    color: MWColors.cyan, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(reminder.medicineName,
                        style: poppins(size: 16, weight: FontWeight.w600)),
                    Text('${reminder.timeString} · $_daysText',
                        style: poppins(size: 12, color: MWColors.muted)),
                  ],
                ),
              ),
              // Delete
              GestureDetector(
                onTap: () => _delete(context),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: MWColors.redDim,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: MWColors.red.withValues(alpha: 0.2)),
                  ),
                  child: const Icon(Icons.delete_outline_rounded,
                      color: MWColors.red, size: 16),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _ActionBtn(
                  label: 'Taken',
                  icon: Icons.check_circle_outline_rounded,
                  color: MWColors.green,
                  onTap: () => _markTaken(context, true),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ActionBtn(
                  label: 'Skip',
                  icon: Icons.cancel_outlined,
                  color: MWColors.amber,
                  onTap: () => _markTaken(context, false),
                ),
              ),
            ],
          ),

          // Last 7 days adherence
          const SizedBox(height: 12),
          _AdherenceBar(reminderId: reminder.id, patientId: patientId),
        ],
      ),
    ).animate().fadeIn(delay: (60 * index).ms).slideX(begin: -0.04);
  }
}

class _ActionBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _ActionBtn(
      {required this.label,
      required this.icon,
      required this.color,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(width: 6),
            Text(label,
                style:
                    poppins(size: 13, weight: FontWeight.w600, color: color)),
          ],
        ),
      ),
    );
  }
}

class _AdherenceBar extends StatelessWidget {
  final String reminderId;
  final String patientId;
  const _AdherenceBar({required this.reminderId, required this.patientId});

  @override
  Widget build(BuildContext context) {
    final sevenDaysAgo = DateTime.now().subtract(const Duration(days: 7));
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseService.doseLogs
          .where('reminderId', isEqualTo: reminderId)
          .where('timestamp',
              isGreaterThanOrEqualTo: Timestamp.fromDate(sevenDaysAgo))
          .orderBy('timestamp', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) return const SizedBox.shrink();
        final taken = docs.where((d) {
          final data = d.data() as Map<String, dynamic>;
          return data['taken'] == true;
        }).length;
        final total = docs.length;
        final pct = total > 0 ? taken / total : 0.0;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Last 7 days: $taken/$total doses taken',
                style: poppins(size: 11, color: MWColors.muted)),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: pct,
                backgroundColor: MWColors.bgCard2,
                valueColor: AlwaysStoppedAnimation(
                  pct >= 0.8
                      ? MWColors.green
                      : pct >= 0.5
                          ? MWColors.amber
                          : MWColors.red,
                ),
                minHeight: 6,
              ),
            ),
          ],
        );
      },
    );
  }
}

// ─── Add Reminder Sheet ───────────────────────────────────────────────────────
class _AddReminderSheet extends StatefulWidget {
  final String patientId;
  final FlutterLocalNotificationsPlugin notifications;
  const _AddReminderSheet(
      {required this.patientId, required this.notifications});

  @override
  State<_AddReminderSheet> createState() => _AddReminderSheetState();
}

class _AddReminderSheetState extends State<_AddReminderSheet> {
  final _nameCtrl = TextEditingController();
  TimeOfDay _time = const TimeOfDay(hour: 8, minute: 0);
  final Set<int> _selectedDays = {}; // empty = every day
  bool _isSaving = false;

  static const _dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Enter medicine name')));
      return;
    }
    setState(() => _isSaving = true);

    final timeString =
        '${_time.hour.toString().padLeft(2, '0')}:${_time.minute.toString().padLeft(2, '0')}';
    final notifId = DateTime.now().millisecondsSinceEpoch % 100000;

    await FirebaseService.saveReminder(
      patientId: widget.patientId,
      medicineName: name,
      timeString: timeString,
      days: _selectedDays.toList()..sort(),
      notificationId: notifId,
    );

    // Schedule local notification
    await _scheduleNotification(name, notifId);

    if (mounted) Navigator.pop(context);
  }

  Future<void> _scheduleNotification(String medicine, int id) async {
    // Daily notification at the chosen time
    final now = DateTime.now();
    var scheduled =
        DateTime(now.year, now.month, now.day, _time.hour, _time.minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    try {
      await widget.notifications.zonedSchedule(
        id,
        'Time to take your medicine 💊',
        'Take $medicine now',
        tz.TZDateTime.from(scheduled, tz.local),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'reminders',
            'Medication Reminders',
            channelDescription: 'Daily medication reminder',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.wallClockTime,
        matchDateTimeComponents: DateTimeComponents.time, // repeat daily
      );
    } catch (e) {
      debugPrint('Notification scheduling error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: MWColors.bgCard,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        left: 20,
        right: 20,
        top: 8,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 44,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                  color: MWColors.muted2,
                  borderRadius: BorderRadius.circular(10)),
            ),
          ),
          Text('Add Medication Reminder',
              style: poppins(size: 20, weight: FontWeight.w700)),
          const SizedBox(height: 20),

          // Medicine name
          Container(
            decoration: BoxDecoration(
              color: MWColors.bgCard2,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: MWColors.border),
            ),
            child: TextField(
              controller: _nameCtrl,
              style: poppins(size: 14),
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                hintText: 'Medicine name (e.g. Coartem)',
                hintStyle: poppins(size: 13, color: MWColors.muted),
                prefixIcon: const Icon(Icons.medication_rounded,
                    color: MWColors.cyan, size: 20),
                border: InputBorder.none,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Time picker
          GestureDetector(
            onTap: () async {
              final picked = await showTimePicker(
                context: context,
                initialTime: _time,
                builder: (ctx, child) => Theme(
                  data: Theme.of(ctx).copyWith(
                    colorScheme: const ColorScheme.dark(
                        primary: MWColors.cyan,
                        onPrimary: MWColors.bgDeep,
                        surface: MWColors.bgCard,
                        onSurface: Colors.white),
                  ),
                  child: child!,
                ),
              );
              if (picked != null) setState(() => _time = picked);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                color: MWColors.bgCard2,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: MWColors.border),
              ),
              child: Row(
                children: [
                  const Icon(Icons.access_time_rounded,
                      color: MWColors.cyan, size: 20),
                  const SizedBox(width: 10),
                  Text(_time.format(context),
                      style: poppins(size: 14, weight: FontWeight.w600)),
                  const Spacer(),
                  Text('Tap to change',
                      style: poppins(size: 12, color: MWColors.muted)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Days selector
          Text('Repeat on (leave empty for every day)',
              style: poppins(size: 12, color: MWColors.muted)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: List.generate(7, (i) {
              final day = i + 1;
              final on = _selectedDays.contains(day);
              return GestureDetector(
                onTap: () => setState(() {
                  if (on) {
                    _selectedDays.remove(day);
                  } else {
                    _selectedDays.add(day);
                  }
                }),
                child: AnimatedContainer(
                  duration: 150.ms,
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: on ? MWColors.cyanDim : MWColors.bgCard2,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: on ? MWColors.borderCyan : MWColors.border),
                  ),
                  alignment: Alignment.center,
                  child: Text(_dayNames[i],
                      style: poppins(
                          size: 11,
                          weight: on ? FontWeight.w700 : FontWeight.w400,
                          color: on ? MWColors.cyanText : MWColors.muted)),
                ),
              );
            }),
          ),
          const SizedBox(height: 20),

          GradientButton(
            label: 'SAVE REMINDER',
            icon: Icons.check_rounded,
            isLoading: _isSaving,
            onPressed: _isSaving ? null : _save,
          ),
        ],
      ),
    );
  }
}
