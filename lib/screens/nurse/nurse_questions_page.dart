// lib/screens/nurse/nurse_questions_page.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/firebase_service.dart';
import '../../models/question_model.dart';
import '../patient/patient_dashboard.dart'
    show MWColors, poppins, GradientButton;

class NurseQuestionsPage extends StatefulWidget {
  const NurseQuestionsPage({super.key});
  @override
  State<NurseQuestionsPage> createState() => _NurseQuestionsPageState();
}

class _NurseQuestionsPageState extends State<NurseQuestionsPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final String _nurseId = FirebaseAuth.instance.currentUser?.uid ?? '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _setOnline(true);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _setOnline(false);
    super.dispose();
  }

  Future<void> _setOnline(bool value) async {
    if (_nurseId.isEmpty) return;
    try {
      await FirebaseService.nurses.doc(_nurseId).update({
        'isOnline': value,
        'lastSeen': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Questions',
                style: poppins(size: 20, weight: FontWeight.w700)),
            Text('Patient health questions',
                style: poppins(size: 11, color: MWColors.muted)),
          ],
        ),
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: MWColors.cyan,
          indicatorWeight: 2.5,
          labelColor: MWColors.cyanText,
          unselectedLabelColor: MWColors.muted,
          labelStyle:
              const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          tabs: const [
            Tab(text: 'New Questions'),
            Tab(text: 'My Questions'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _UnassignedList(nurseId: _nurseId),
          _MyConversationsList(nurseId: _nurseId),
        ],
      ),
    );
  }
}

// ── New (unassigned) questions ────────────────────────────────────────────────
class _UnassignedList extends StatelessWidget {
  final String nurseId;
  const _UnassignedList({required this.nurseId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseService.questions
          .where('status', isEqualTo: 'unassigned')
          .orderBy('createdAt', descending: false)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
              child: CircularProgressIndicator(color: MWColors.cyan));
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.warning_amber_rounded,
                      color: MWColors.amber, size: 48),
                  const SizedBox(height: 12),
                  Text('Index required',
                      style: poppins(size: 16, weight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Text(
                    'Firebase Console → Firestore → Indexes\nCollection: questions\nFields: status (ASC), createdAt (ASC)',
                    textAlign: TextAlign.center,
                    style: poppins(size: 12, color: MWColors.muted),
                  ),
                ],
              ),
            ),
          );
        }
        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 70,
                  height: 70,
                  decoration: const BoxDecoration(
                    color: MWColors.greenDim,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.inbox_rounded,
                      size: 34, color: MWColors.green),
                ),
                const SizedBox(height: 14),
                Text('All caught up! ✓',
                    style: poppins(
                        size: 16,
                        weight: FontWeight.w600,
                        color: MWColors.green)),
                const SizedBox(height: 4),
                Text('No new questions waiting',
                    style: poppins(size: 13, color: MWColors.muted)),
              ],
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          itemCount: docs.length,
          itemBuilder: (context, i) {
            final q = QuestionModel.fromDoc(docs[i]);
            return _NewQuestionCard(question: q, nurseId: nurseId, index: i);
          },
        );
      },
    );
  }
}

// ── New question card (unassigned tab) ───────────────────────────────────────
class _NewQuestionCard extends StatelessWidget {
  final QuestionModel question;
  final String nurseId;
  final int index;
  const _NewQuestionCard(
      {required this.question, required this.nurseId, required this.index});

  Future<void> _take(BuildContext context) async {
    try {
      final doc = await FirebaseService.nurses.doc(nurseId).get();
      final name =
          (doc.data() as Map<String, dynamic>?)?['fullName'] ?? 'Nurse';
      await FirebaseService.assignQuestion(
          questionId: question.id, nurseId: nurseId, nurseName: name);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Question assigned to you ✓'),
            backgroundColor: MWColors.green));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Error: $e'), backgroundColor: MWColors.red));
      }
    }
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: MWColors.bgCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: MWColors.cyan.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF1E90FF), Color(0xFF00D2D2)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    question.patientName.isNotEmpty
                        ? question.patientName[0].toUpperCase()
                        : '?',
                    style: poppins(
                        size: 16, weight: FontWeight.w700, color: Colors.white),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(question.patientName,
                          style: poppins(size: 14, weight: FontWeight.w700)),
                      Row(
                        children: [
                          const Icon(Icons.location_on_rounded,
                              size: 11, color: MWColors.muted),
                          const SizedBox(width: 2),
                          Text(question.patientLocation,
                              style: poppins(size: 11, color: MWColors.muted)),
                        ],
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: MWColors.cyan.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: MWColors.cyan.withValues(alpha: 0.4)),
                      ),
                      child: Text('NEW',
                          style: poppins(
                              size: 10,
                              weight: FontWeight.w700,
                              color: MWColors.cyan)),
                    ),
                    const SizedBox(height: 4),
                    Text(_timeAgo(question.createdAt),
                        style: poppins(size: 10, color: MWColors.muted)),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: MWColors.border),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: MWColors.bgCard2,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: MWColors.border),
              ),
              child: Text(question.message, style: poppins(size: 14)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: GradientButton(
              label: 'TAKE THIS QUESTION',
              icon: Icons.assignment_turned_in_rounded,
              onPressed: () => _take(context),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: (60 * index).ms).slideY(begin: 0.03);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  My Questions — WhatsApp-style: grouped by patient
// ─────────────────────────────────────────────────────────────────────────────
class _MyConversationsList extends StatelessWidget {
  final String nurseId;
  const _MyConversationsList({required this.nurseId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseService.questions
          .where('assignedNurseId', isEqualTo: nurseId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
              child: CircularProgressIndicator(color: MWColors.cyan));
        }
        if (snapshot.hasError) {
          return Center(
              child: Text('Error: ${snapshot.error}',
                  style: poppins(color: MWColors.red)));
        }

        var docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.chat_bubble_outline_rounded,
                    size: 56, color: MWColors.muted2),
                const SizedBox(height: 12),
                Text('No questions taken yet.',
                    style: poppins(size: 14, color: MWColors.muted)),
                const SizedBox(height: 4),
                Text('Go to New Questions to take one.',
                    style: poppins(size: 12, color: MWColors.muted2)),
              ],
            ),
          );
        }

        final Map<String, _PatientConversation> grouped = {};
        for (final doc in docs) {
          final q = QuestionModel.fromDoc(doc);
          final pid = q.patientId;
          if (!grouped.containsKey(pid)) {
            grouped[pid] = _PatientConversation(
              patientId: pid,
              patientName: q.patientName,
              patientLocation: q.patientLocation,
              questions: [],
            );
          }
          grouped[pid]!.questions.add(q);
        }

        for (final conv in grouped.values) {
          conv.questions.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        }

        final conversations = grouped.values.toList()
          ..sort((a, b) => b.questions.first.createdAt
              .compareTo(a.questions.first.createdAt));

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          itemCount: conversations.length,
          itemBuilder: (context, i) {
            return _ConversationRow(
              conv: conversations[i],
              nurseId: nurseId,
              index: i,
            );
          },
        );
      },
    );
  }
}

class _PatientConversation {
  final String patientId;
  final String patientName;
  final String patientLocation;
  final List<QuestionModel> questions;
  _PatientConversation({
    required this.patientId,
    required this.patientName,
    required this.patientLocation,
    required this.questions,
  });

  int get pending =>
      questions.where((q) => q.status != QuestionStatus.answered).length;

  QuestionModel get latest => questions.first;
}

class _ConversationRow extends StatelessWidget {
  final _PatientConversation conv;
  final String nurseId;
  final int index;
  const _ConversationRow(
      {required this.conv, required this.nurseId, required this.index});

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    return '${dt.day}/${dt.month}';
  }

  @override
  Widget build(BuildContext context) {
    final hasPending = conv.pending > 0;
    final latest = conv.latest;

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => _PatientChatPage(conv: conv, nurseId: nurseId),
        ),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 2),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: hasPending
              ? MWColors.bgCard
              : MWColors.bgCard.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: hasPending
                ? MWColors.amber.withValues(alpha: 0.3)
                : MWColors.border,
          ),
        ),
        child: Row(
          children: [
            Stack(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: hasPending
                          ? [const Color(0xFF1E90FF), const Color(0xFF00D2D2)]
                          : [MWColors.bgCard2, MWColors.bgCard2],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: hasPending
                          ? MWColors.cyan.withValues(alpha: 0.4)
                          : MWColors.border,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    conv.patientName.isNotEmpty
                        ? conv.patientName[0].toUpperCase()
                        : '?',
                    style: poppins(
                        size: 18,
                        weight: FontWeight.w700,
                        color: hasPending ? Colors.white : MWColors.muted),
                  ),
                ),
                if (conv.pending > 0)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        color: MWColors.amber,
                        shape: BoxShape.circle,
                        border: Border.all(color: MWColors.bgDeep, width: 2),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '${conv.pending}',
                        style: poppins(
                            size: 9,
                            weight: FontWeight.w800,
                            color: const Color(0xFF003344)),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(conv.patientName,
                            style: poppins(
                                size: 14,
                                weight: hasPending
                                    ? FontWeight.w700
                                    : FontWeight.w500)),
                      ),
                      Text(_timeAgo(latest.createdAt),
                          style: poppins(
                              size: 11,
                              color: hasPending
                                  ? MWColors.amber
                                  : MWColors.muted)),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const Icon(Icons.location_on_rounded,
                          size: 10, color: MWColors.muted),
                      const SizedBox(width: 2),
                      Text(conv.patientLocation,
                          style: poppins(size: 10, color: MWColors.muted)),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    latest.status == QuestionStatus.answered &&
                            latest.answer != null
                        ? '✓ ${latest.answer!}'
                        : latest.message,
                    style: poppins(
                        size: 12,
                        color: latest.status == QuestionStatus.answered
                            ? MWColors.green
                            : hasPending
                                ? Colors.white.withValues(alpha: 0.9)
                                : MWColors.muted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (conv.questions.length > 1) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        _MiniChip(
                          label: '${conv.questions.length} questions',
                          color: MWColors.cyan,
                        ),
                        if (conv.pending > 0) ...[
                          const SizedBox(width: 6),
                          _MiniChip(
                            label: '${conv.pending} pending',
                            color: MWColors.amber,
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.chevron_right_rounded,
              color: hasPending ? MWColors.amber : MWColors.muted2,
              size: 20,
            ),
          ],
        ),
      ),
    ).animate().fadeIn(delay: (50 * index).ms).slideX(begin: -0.02);
  }
}

class _MiniChip extends StatelessWidget {
  final String label;
  final Color color;
  const _MiniChip({required this.label, required this.color});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(label, style: poppins(size: 10, color: color)),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Patient Chat Page
// ─────────────────────────────────────────────────────────────────────────────
class _PatientChatPage extends StatefulWidget {
  final _PatientConversation conv;
  final String nurseId;
  const _PatientChatPage({required this.conv, required this.nurseId});

  @override
  State<_PatientChatPage> createState() => _PatientChatPageState();
}

class _PatientChatPageState extends State<_PatientChatPage> {
  // Tracks which single message (by its exact text) is currently selected
  // for a quick "Reply". Only ONE message can be selected at a time across
  // the whole conversation. While a message is selected, its own
  // "Write Answer" button is hidden — all other messages' Write Answer
  // buttons remain visible and untouched.
  String? _replyingToText;

  void _setReplyTarget(String text) {
    if (text.isEmpty) {
      _clearReply();
      return;
    }
    HapticFeedback.mediumImpact();
    setState(() => _replyingToText = text);
  }

  void _clearReply() => setState(() => _replyingToText = null);

  void _openReplySheet(
      BuildContext ctx, String quotedText, QuestionModel question) {
    final ctrl = TextEditingController();

    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => AnimatedPadding(
        duration: const Duration(milliseconds: 150),
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(sheetCtx).viewInsets.bottom,
        ),
        child: Container(
          decoration: const BoxDecoration(
            color: Color(0xFF1A2C37),
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Reply to patient',
                          style: poppins(size: 16, weight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text(
                          'Quick reply — this message stays open for an official answer',
                          style: poppins(size: 11, color: MWColors.muted)),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    _clearReply();
                  },
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    child: const Icon(Icons.close_rounded,
                        size: 20, color: MWColors.muted),
                  ),
                ),
              ]),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                decoration: BoxDecoration(
                  color: MWColors.cyanDim,
                  borderRadius: BorderRadius.circular(8),
                  border: const Border(
                      left: BorderSide(color: MWColors.cyan, width: 3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const Icon(Icons.reply_rounded,
                          size: 11, color: MWColors.cyan),
                      const SizedBox(width: 4),
                      Text('Replying to:',
                          style: poppins(size: 10, color: MWColors.cyan)),
                    ]),
                    const SizedBox(height: 3),
                    Text(quotedText,
                        style: poppins(
                            size: 12,
                            color: Colors.white.withValues(alpha: 0.85)),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF2A3942),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: MWColors.borderCyan),
                ),
                child: TextField(
                  controller: ctrl,
                  autofocus: true,
                  style: poppins(size: 14, color: Colors.white),
                  maxLines: 5,
                  minLines: 3,
                  decoration: InputDecoration(
                    hintText: 'Type your message...',
                    hintStyle: poppins(size: 13, color: MWColors.muted),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.all(12),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              GradientButton(
                label: 'SEND',
                icon: Icons.send_rounded,
                onPressed: () async {
                  final text = ctrl.text.trim();
                  if (text.isEmpty) return;
                  Navigator.pop(sheetCtx);
                  _clearReply();
                  try {
                    await FirebaseService.sendFollowUp(
                      questionId: question.id,
                      from: 'nurse',
                      text: text,
                      replyToText: quotedText,
                    );
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text('Error: $e'),
                          backgroundColor: MWColors.red));
                    }
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1B22),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A2C37),
        elevation: 0,
        foregroundColor: Colors.white,
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                  color: MWColors.blueDim, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: Text(
                widget.conv.patientName.isNotEmpty
                    ? widget.conv.patientName[0].toUpperCase()
                    : '?',
                style: poppins(
                    size: 15,
                    weight: FontWeight.w700,
                    color: const Color(0xFF7AB8FF)),
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.conv.patientName,
                    style: poppins(size: 15, weight: FontWeight.w600)),
                Text(widget.conv.patientLocation,
                    style: poppins(size: 11, color: MWColors.muted)),
              ],
            ),
          ],
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseService.questions
            .where('assignedNurseId', isEqualTo: widget.nurseId)
            .snapshots(),
        builder: (context, snapshot) {
          var docs = snapshot.data?.docs ?? [];

          docs = docs.where((d) {
            final data = d.data() as Map<String, dynamic>;
            return data['patientId'] == widget.conv.patientId;
          }).toList();

          // Sort by createdAt so questions never reorder.
          docs.sort((a, b) {
            final aT = (a.data() as Map)['createdAt'];
            final bT = (b.data() as Map)['createdAt'];
            if (aT == null || bT == null) return 0;
            return (aT as Timestamp).compareTo(bT as Timestamp);
          });
          final questions = docs.map((d) => QuestionModel.fromDoc(d)).toList();

          return Column(
            children: [
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
                  itemCount: questions.length,
                  itemBuilder: (context, i) {
                    return _QuestionThread(
                      question: questions[i],
                      nurseId: widget.nurseId,
                      isLast: i == questions.length - 1,
                      onReplyToMessage: _setReplyTarget,
                      replyingToText: _replyingToText,
                      onBubbleTap: (text, ctx) {
                        _setReplyTarget(text);
                        _openReplySheet(ctx, text, questions[i]);
                      },
                    );
                  },
                ),
              ),
              if (_replyingToText != null)
                _ReplyPreviewBar(
                  text: _replyingToText!,
                  onCancel: _clearReply,
                ),
            ],
          );
        },
      ),
    );
  }
}

// ── Reply preview bar ─────────────────────────────────────────────────────────
class _ReplyPreviewBar extends StatelessWidget {
  final String text;
  final VoidCallback onCancel;
  const _ReplyPreviewBar({required this.text, required this.onCancel});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF1A2C37),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 38,
            decoration: BoxDecoration(
              color: MWColors.cyan,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Replying to patient',
                    style: poppins(
                        size: 11,
                        weight: FontWeight.w600,
                        color: MWColors.cyan)),
                const SizedBox(height: 2),
                Text(
                  text,
                  style: poppins(size: 12, color: MWColors.muted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: onCancel,
            child: Container(
              padding: const EdgeInsets.all(6),
              child: const Icon(Icons.close_rounded,
                  size: 18, color: MWColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  _QuestionThread
//
//  Renders ONE question document: the original patient message, then every
//  thread message in the exact order they were sent (no reordering, ever).
//
//  For EVERY patient message (the original question + each patient message
//  inside `thread`) that has NOT yet received an official answer, we show a
//  row with two buttons:
//     [ REPLY ]   [ WRITE ANSWER ]
//
//  - REPLY opens the quick-reply sheet for THAT message. While that message
//    is "selected for reply" (replyingToText == this message's text), its
//    own WRITE ANSWER button is hidden — but every other message keeps its
//    buttons untouched.
//  - WRITE ANSWER opens the full answer page for THAT message. Once sent,
//    a thread entry with type:'answer' + replyToText == this message's text
//    is created. That marks ONLY this message as officially answered
//    (double-tick ✓✓), and its action row disappears — other messages'
//    rows are unaffected.
// ─────────────────────────────────────────────────────────────────────────────
class _QuestionThread extends StatelessWidget {
  final QuestionModel question;
  final String nurseId;
  final bool isLast;
  final void Function(String text) onReplyToMessage;
  final String? replyingToText;
  final void Function(String text, BuildContext ctx) onBubbleTap;

  const _QuestionThread({
    required this.question,
    required this.nurseId,
    required this.isLast,
    required this.onReplyToMessage,
    required this.replyingToText,
    required this.onBubbleTap,
  });

  String _fmt(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    final d = '${dt.day}/${dt.month}';
    return '$d $h:$m';
  }

  /// True if some thread entry with type=='answer' and from=='nurse' has
  /// replyToText exactly matching [messageText]. That means THIS message
  /// has already received its official answer.
  bool _hasOfficialAnswerFor(String messageText) {
    return question.thread.any((m) =>
        m['from'] == 'nurse' &&
        (m['type'] ?? 'reply') == 'answer' &&
        m['replyToText'] == messageText);
  }

  @override
  Widget build(BuildContext context) {
    // The ORIGINAL question is considered officially answered if:
    //  - the legacy top-level question.answer/status flow was used, OR
    //  - a thread entry of type 'answer' targets question.message.
    final originalAnswered = question.status == QuestionStatus.answered ||
        _hasOfficialAnswerFor(question.message);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Patient's original question bubble ────────────────────────────
        Builder(
          builder: (ctx) => _TappablePatientBubble(
            text: question.message,
            time: _fmt(question.createdAt),
            isAnswered: originalAnswered,
            isSelected: replyingToText == question.message,
            onTap: () => onBubbleTap(question.message, ctx),
          ),
        ),

        // ── Action row for the original question ───────────────────────────
        if (!originalAnswered)
          _MessageActionRow(
            isSelectedForReply: replyingToText == question.message,
            onReply: (ctx) => onBubbleTap(question.message, ctx),
            onWriteAnswer: (ctx) async {
              await Navigator.push(
                ctx,
                MaterialPageRoute(
                  builder: (_) => AnswerQuestionPage(
                    question: question,
                    nurseId: nurseId,
                    replyToText: question.message,
                    isOriginalQuestion: true,
                  ),
                ),
              );
              onReplyToMessage('');
            },
          ),

        // ── Legacy official answer (top-level question.answer) ─────────────
        if (question.status == QuestionStatus.answered &&
            question.answer != null)
          _OfficialAnswerBubble(
            text: question.answer!,
            replyToText: question.replyToText,
            time: question.answeredAt ?? DateTime.now(),
            helpful: question.helpful,
            fmt: _fmt,
          ),

        // ── Thread messages, strictly in the order they were sent ─────────
        ...question.thread.map((msg) {
          final isFromPatient = msg['from'] == 'patient';
          final time = DateTime.tryParse(msg['sentAt'] ?? '') ?? DateTime.now();
          final replyTo = msg['replyToText'] as String?;
          final msgText = msg['text'] ?? '';
          final msgType = msg['type'] ?? 'reply';

          if (isFromPatient) {
            final officiallyAnswered = _hasOfficialAnswerFor(msgText);

            return Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Builder(
                    builder: (ctx) => _TappablePatientBubble(
                      text: msgText,
                      time: _fmt(time),
                      isAnswered: officiallyAnswered,
                      isSelected: replyingToText == msgText,
                      onTap: () => onBubbleTap(msgText, ctx),
                    ),
                  ),
                  if (!officiallyAnswered)
                    _MessageActionRow(
                      isSelectedForReply: replyingToText == msgText,
                      onReply: (ctx) => onBubbleTap(msgText, ctx),
                      onWriteAnswer: (ctx) async {
                        await Navigator.push(
                          ctx,
                          MaterialPageRoute(
                            builder: (_) => AnswerQuestionPage(
                              question: question,
                              nurseId: nurseId,
                              replyToText: msgText,
                              isOriginalQuestion: false,
                            ),
                          ),
                        );
                        onReplyToMessage('');
                      },
                    ),
                ],
              ),
            );
          } else if (msgType == 'answer') {
            // Official answer to a follow-up message.
            return Padding(
              padding: const EdgeInsets.only(top: 2),
              child: _OfficialAnswerBubble(
                text: msgText,
                replyToText: replyTo,
                time: time,
                helpful: null,
                fmt: _fmt,
              ),
            );
          } else {
            // ── Plain nurse quick-reply bubble ─────────────────────────────
            return Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 4, right: 60),
                  decoration: const BoxDecoration(
                    color: Color(0xFF1F2C34),
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(4),
                      topRight: Radius.circular(16),
                      bottomLeft: Radius.circular(16),
                      bottomRight: Radius.circular(16),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (replyTo != null)
                        _QuotedReply(text: replyTo, isNurseSide: true),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(msgText,
                                style: poppins(size: 14, color: Colors.white)),
                            const SizedBox(height: 3),
                            Text(_fmt(time),
                                style:
                                    poppins(size: 10, color: MWColors.muted)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }
        }),

        if (!isLast)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                const Expanded(
                    child: Divider(color: MWColors.border, height: 1)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text('next question',
                      style: poppins(size: 10, color: MWColors.muted2)),
                ),
                const Expanded(
                    child: Divider(color: MWColors.border, height: 1)),
              ],
            ),
          )
        else
          const SizedBox(height: 16),
      ],
    );
  }
}

// ── Per-message action row: REPLY | WRITE ANSWER ──────────────────────────────
class _MessageActionRow extends StatelessWidget {
  final bool isSelectedForReply;
  final void Function(BuildContext ctx) onReply;
  final Future<void> Function(BuildContext ctx) onWriteAnswer;

  const _MessageActionRow({
    required this.isSelectedForReply,
    required this.onReply,
    required this.onWriteAnswer,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 2, right: 60),
      child: Row(
        children: [
          Expanded(
            child: _OutlineButton(
              label: isSelectedForReply ? 'REPLYING...' : 'REPLY',
              icon: Icons.reply_rounded,
              onPressed: () => onReply(context),
            ),
          ),
          // While this exact message is selected for reply, hide its own
          // Write Answer button. Other messages keep theirs.
          if (!isSelectedForReply) ...[
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: GradientButton(
                label: 'WRITE ANSWER',
                icon: Icons.edit_rounded,
                onPressed: () => onWriteAnswer(context),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Official answer bubble (green, ticked) ────────────────────────────────────
class _OfficialAnswerBubble extends StatelessWidget {
  final String text;
  final String? replyToText;
  final DateTime time;
  final bool? helpful;
  final String Function(DateTime) fmt;

  const _OfficialAnswerBubble({
    required this.text,
    required this.replyToText,
    required this.time,
    required this.helpful,
    required this.fmt,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 4, right: 60),
        decoration: BoxDecoration(
          color: const Color(0xFF1B3A2D),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(4),
            topRight: Radius.circular(16),
            bottomLeft: Radius.circular(16),
            bottomRight: Radius.circular(16),
          ),
          border: Border.all(color: MWColors.green.withValues(alpha: 0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (replyToText != null)
              _QuotedReply(text: replyToText!, isNurseSide: true),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Icon(Icons.check_circle_rounded,
                        size: 12, color: MWColors.green),
                    const SizedBox(width: 4),
                    Text('Your Answer',
                        style: poppins(size: 11, color: MWColors.green)),
                  ]),
                  const SizedBox(height: 4),
                  Text(text, style: poppins(size: 14, color: Colors.white)),
                  const SizedBox(height: 3),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(fmt(time),
                          style: poppins(size: 10, color: MWColors.muted)),
                      if (helpful != null) ...[
                        const SizedBox(width: 6),
                        Icon(
                          helpful!
                              ? Icons.thumb_up_rounded
                              : Icons.thumb_down_rounded,
                          size: 11,
                          color: helpful! ? MWColors.green : MWColors.red,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Outline button ────────────────────────────────────────────────────────────
class _OutlineButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  const _OutlineButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: MWColors.cyan.withValues(alpha: 0.5)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: MWColors.cyan),
            const SizedBox(width: 6),
            Text(label,
                style: poppins(
                    size: 12, weight: FontWeight.w700, color: MWColors.cyan)),
          ],
        ),
      ),
    );
  }
}

// ── Tappable patient bubble ───────────────────────────────────────────────────
class _TappablePatientBubble extends StatelessWidget {
  final String text;
  final String time;
  final bool isAnswered;
  final bool isSelected;
  final VoidCallback onTap;

  const _TappablePatientBubble({
    required this.text,
    required this.time,
    required this.isAnswered,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.only(bottom: 4, left: 60),
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
          decoration: BoxDecoration(
            color:
                isSelected ? const Color(0xFF2A6B52) : const Color(0xFF1E4D3B),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(16),
              topRight: Radius.circular(16),
              bottomLeft: Radius.circular(16),
              bottomRight: Radius.circular(4),
            ),
            border: isSelected
                ? Border.all(
                    color: MWColors.cyan.withValues(alpha: 0.6), width: 1.5)
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (!isSelected)
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.reply_rounded,
                          size: 10, color: MWColors.muted2),
                      const SizedBox(width: 3),
                      Text('tap to reply',
                          style: poppins(size: 9, color: MWColors.muted2)),
                    ],
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.reply_rounded,
                          size: 10, color: MWColors.cyan),
                      const SizedBox(width: 3),
                      Text('selected to reply',
                          style: poppins(size: 9, color: MWColors.cyan)),
                    ],
                  ),
                ),
              Text(text, style: poppins(size: 14, color: Colors.white)),
              const SizedBox(height: 3),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(time, style: poppins(size: 10, color: MWColors.muted)),
                  const SizedBox(width: 3),
                  Icon(
                    isAnswered
                        ? Icons.done_all_rounded
                        : Icons.access_time_rounded,
                    size: 12,
                    color:
                        isAnswered ? const Color(0xFF53BDEB) : MWColors.muted,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Quoted reply block ────────────────────────────────────────────────────────
class _QuotedReply extends StatelessWidget {
  final String text;
  final bool isNurseSide;
  const _QuotedReply({required this.text, required this.isNurseSide});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(10, 10, 10, 0),
      padding: const EdgeInsets.fromLTRB(10, 7, 10, 7),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(8),
        border: Border(
          left: BorderSide(
            color: isNurseSide ? MWColors.cyan : MWColors.green,
            width: 3,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(Icons.person_rounded,
                size: 10, color: MWColors.cyan.withValues(alpha: 0.8)),
            const SizedBox(width: 4),
            Text('Patient',
                style: poppins(
                    size: 10,
                    weight: FontWeight.w600,
                    color: MWColors.cyan.withValues(alpha: 0.8))),
          ]),
          const SizedBox(height: 2),
          Text(
            text,
            style:
                poppins(size: 12, color: Colors.white.withValues(alpha: 0.7)),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

// ── Answer Question Page ──────────────────────────────────────────────────────
class AnswerQuestionPage extends StatefulWidget {
  final QuestionModel question;
  final String nurseId;

  /// The exact text of the patient message being officially answered.
  final String replyToText;

  /// True when this is the ORIGINAL question (question.message);
  /// false when answering a later follow-up message in `thread`.
  final bool isOriginalQuestion;

  const AnswerQuestionPage({
    super.key,
    required this.question,
    required this.nurseId,
    required this.replyToText,
    required this.isOriginalQuestion,
  });
  @override
  State<AnswerQuestionPage> createState() => _AnswerQuestionPageState();
}

class _AnswerQuestionPageState extends State<AnswerQuestionPage> {
  final _answerCtrl = TextEditingController();
  bool _isSending = false;

  @override
  void dispose() {
    _answerCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendAnswer() async {
    final answer = _answerCtrl.text.trim();
    if (answer.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please write an answer first')));
      return;
    }
    setState(() => _isSending = true);
    try {
      if (widget.question.assignedNurseId == null) {
        final doc = await FirebaseService.nurses.doc(widget.nurseId).get();
        final name =
            (doc.data() as Map<String, dynamic>?)?['fullName'] ?? 'Nurse';
        await FirebaseService.assignQuestion(
            questionId: widget.question.id,
            nurseId: widget.nurseId,
            nurseName: name);
      }

      if (widget.isOriginalQuestion) {
        // Closes the whole question (status -> answered).
        await FirebaseService.answerQuestion(
          questionId: widget.question.id,
          answer: answer,
          replyToText: widget.replyToText,
        );
      } else {
        // Officially answers ONLY this follow-up message. Question stays
        // open for any other unanswered follow-ups.
        await FirebaseService.answerFollowUp(
          questionId: widget.question.id,
          answer: answer,
          replyToText: widget.replyToText,
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Answer sent to patient ✓'),
            backgroundColor: MWColors.green));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Error: $e'), backgroundColor: MWColors.red));
      }
    }
    if (mounted) setState(() => _isSending = false);
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.question;
    return Scaffold(
      backgroundColor: MWColors.bgDeep,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
        title: Text('Write Answer',
            style: poppins(size: 18, weight: FontWeight.w700)),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: MWColors.bgCard,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: MWColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFF1E90FF), Color(0xFF00D2D2)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        q.patientName.isNotEmpty
                            ? q.patientName[0].toUpperCase()
                            : '?',
                        style: poppins(
                            size: 13,
                            weight: FontWeight.w700,
                            color: Colors.white),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(q.patientName,
                            style: poppins(size: 13, weight: FontWeight.w600)),
                        Text(q.patientLocation,
                            style: poppins(size: 11, color: MWColors.muted)),
                      ],
                    ),
                  ]),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: MWColors.cyanDim,
                      borderRadius: BorderRadius.circular(10),
                      border: const Border(
                        left: BorderSide(color: MWColors.cyan, width: 3),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          const Icon(Icons.reply_rounded,
                              size: 12, color: MWColors.cyan),
                          const SizedBox(width: 4),
                          Text('Writing official answer to:',
                              style: poppins(size: 11, color: MWColors.cyan)),
                        ]),
                        const SizedBox(height: 4),
                        Text(widget.replyToText,
                            style: poppins(
                                size: 13,
                                color: Colors.white.withValues(alpha: 0.85))),
                      ],
                    ),
                  ),
                  if (!widget.isOriginalQuestion) ...[
                    const SizedBox(height: 8),
                    Text('Original question:',
                        style: poppins(size: 11, color: MWColors.muted)),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E4D3B),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(q.message, style: poppins(size: 14)),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text('Your Answer',
                style: poppins(size: 16, weight: FontWeight.w700)),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: MWColors.bgCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: MWColors.border),
              ),
              child: TextField(
                controller: _answerCtrl,
                style: poppins(size: 14),
                maxLines: 7,
                minLines: 5,
                maxLength: 1000,
                autofocus: true,
                decoration: InputDecoration(
                  hintText:
                      'Write a clear, helpful answer in simple language...',
                  hintStyle: poppins(size: 13, color: MWColors.muted),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.all(14),
                  counterStyle: poppins(size: 11, color: MWColors.muted),
                ),
              ),
            ),
            const SizedBox(height: 20),
            GradientButton(
              label: 'SEND ANSWER TO PATIENT',
              icon: Icons.send_rounded,
              isLoading: _isSending,
              onPressed: _isSending ? null : _sendAnswer,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: MWColors.amberDim,
                borderRadius: BorderRadius.circular(12),
                border:
                    Border.all(color: MWColors.amber.withValues(alpha: 0.2)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline_rounded,
                      size: 15, color: MWColors.amber),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Always recommend in-person care for serious symptoms.',
                      style: poppins(size: 12, color: MWColors.amber),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
