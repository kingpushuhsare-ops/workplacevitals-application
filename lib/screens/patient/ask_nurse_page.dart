// lib/screens/patient/ask_nurse_page.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/firebase_service.dart';
import '../../models/question_model.dart';
import 'patient_dashboard.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  Flat message — one entry in a chat thread
// ─────────────────────────────────────────────────────────────────────────────
class _Msg {
  final String text;
  final bool isFromPatient;
  final DateTime time;
  final bool isOfficialAnswer;
  final String? senderName;

  /// The patient message this reply is specifically responding to
  final String? replyToText;

  const _Msg({
    required this.text,
    required this.isFromPatient,
    required this.time,
    this.isOfficialAnswer = false,
    this.senderName,
    this.replyToText,
  });
}

/// Flattens a list of question docs (all from same nurse) into one message list
List<_Msg> _flatten(List<QuestionModel> questions) {
  final List<_Msg> msgs = [];
  for (final q in questions) {
    // Original question
    msgs.add(_Msg(
      text: q.message,
      isFromPatient: true,
      time: q.createdAt,
    ));
    // Thread follow-ups
    for (final t in q.thread) {
      final isPatient = (t['from'] ?? 'patient') == 'patient';
      final sentAt = DateTime.tryParse(t['sentAt'] ?? '') ?? q.createdAt;
      msgs.add(_Msg(
        text: t['text'] ?? '',
        isFromPatient: isPatient,
        time: sentAt,
        senderName: isPatient ? null : (q.assignedNurseName ?? 'Nurse'),
        // Carry the replyToText from thread message so patient sees context
        replyToText: isPatient ? null : (t['replyToText'] as String?),
      ));
    }
    // Official answer
    if (q.status == QuestionStatus.answered && q.answer != null) {
      msgs.add(_Msg(
        text: q.answer!,
        isFromPatient: false,
        time: q.answeredAt ?? q.createdAt,
        isOfficialAnswer: true,
        senderName: q.assignedNurseName ?? 'Nurse',
        // The specific message the nurse was replying to
        replyToText: q.replyToText,
      ));
    }
  }
  msgs.sort((a, b) => a.time.compareTo(b.time));
  return msgs;
}

// ─────────────────────────────────────────────────────────────────────────────
//  Nurse conversation group
// ─────────────────────────────────────────────────────────────────────────────
class _NurseChat {
  final String nurseId;
  final String nurseName;
  final List<QuestionModel> questions;

  _NurseChat({
    required this.nurseId,
    required this.nurseName,
    required this.questions,
  });

  DateTime get lastTime {
    final msgs = _flatten(questions);
    return msgs.isNotEmpty ? msgs.last.time : questions.last.createdAt;
  }

  String get lastText {
    final msgs = _flatten(questions);
    if (msgs.isEmpty) return '';
    final m = msgs.last;
    return m.isFromPatient ? 'You: ${m.text}' : m.text;
  }

  String get status {
    if (questions.any((q) => q.status == QuestionStatus.unassigned)) {
      return 'unassigned';
    }
    if (questions.any((q) => q.status == QuestionStatus.assigned)) {
      return 'assigned';
    }
    return 'answered';
  }

  bool get hasUnread =>
      questions.any((q) => q.status != QuestionStatus.answered);
}

// ─────────────────────────────────────────────────────────────────────────────
//  AskNursePage — WhatsApp-style list of nurse chats
// ─────────────────────────────────────────────────────────────────────────────
class AskNursePage extends StatelessWidget {
  final String patientId;
  final String patientName;
  final String patientLocation;
  const AskNursePage({
    super.key,
    required this.patientId,
    required this.patientName,
    required this.patientLocation,
  });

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
            Text('Messages', style: poppins(size: 20, weight: FontWeight.w700)),
            Text('Your nurse conversations',
                style: poppins(size: 11, color: MWColors.muted)),
          ],
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseService.questions
            .where('patientId', isEqualTo: patientId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
                child: CircularProgressIndicator(color: MWColors.cyan));
          }

          final docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return _EmptyState(
              patientId: patientId,
              patientName: patientName,
              patientLocation: patientLocation,
            );
          }

          final allQuestions = docs
              .map((d) => QuestionModel.fromDoc(d))
              .toList()
            ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

          final Map<String, _NurseChat> grouped = {};

          for (final q in allQuestions) {
            final key = q.assignedNurseId ?? '__unassigned__';
            final name = q.assignedNurseName ?? 'Waiting for Nurse';

            if (!grouped.containsKey(key)) {
              grouped[key] = _NurseChat(
                nurseId: key,
                nurseName: name,
                questions: [],
              );
            }
            grouped[key]!.questions.add(q);
          }

          final chats = grouped.values.toList()
            ..sort((a, b) {
              if (a.hasUnread != b.hasUnread) {
                return a.hasUnread ? -1 : 1;
              }
              return b.lastTime.compareTo(a.lastTime);
            });

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
            itemCount: chats.length,
            itemBuilder: (context, i) => _ChatRow(
              chat: chats[i],
              patientId: patientId,
              patientName: patientName,
              patientLocation: patientLocation,
              index: i,
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: MWColors.cyan,
        foregroundColor: const Color(0xFF003344),
        icon: const Icon(Icons.add_rounded),
        label: Text('Ask a Nurse',
            style: poppins(
                size: 13,
                weight: FontWeight.w700,
                color: const Color(0xFF003344))),
        onPressed: () => _openSheet(context),
      ),
    );
  }

  void _openSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AskSheet(
        patientId: patientId,
        patientName: patientName,
        patientLocation: patientLocation,
      ),
    );
  }
}

// ── One row in the chat list ──────────────────────────────────────────────────
class _ChatRow extends StatelessWidget {
  final _NurseChat chat;
  final String patientId;
  final String patientName;
  final String patientLocation;
  final int index;

  const _ChatRow({
    required this.chat,
    required this.patientId,
    required this.patientName,
    required this.patientLocation,
    required this.index,
  });

  Color get _statusColor {
    switch (chat.status) {
      case 'answered':
        return MWColors.green;
      case 'assigned':
        return MWColors.amber;
      default:
        return MWColors.cyan;
    }
  }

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
    final isWaiting = chat.nurseId == '__unassigned__';

    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => _ChatPage(
              chat: chat,
              patientId: patientId,
              patientName: patientName,
              patientLocation: patientLocation,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: MWColors.bgCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: chat.hasUnread
                ? _statusColor.withValues(alpha: 0.35)
                : MWColors.border,
          ),
        ),
        child: Row(children: [
          Stack(children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: isWaiting
                    ? MWColors.cyanDim
                    : _statusColor.withValues(alpha: 0.15),
                shape: BoxShape.circle,
                border:
                    Border.all(color: _statusColor.withValues(alpha: 0.4), width: 2),
              ),
              alignment: Alignment.center,
              child: isWaiting
                  ? const Icon(Icons.hourglass_top_rounded,
                      color: MWColors.cyan, size: 22)
                  : Text(
                      chat.nurseName[0].toUpperCase(),
                      style: poppins(
                          size: 20,
                          weight: FontWeight.w700,
                          color: _statusColor),
                    ),
            ),
            if (!isWaiting)
              Positioned(
                right: 1,
                bottom: 1,
                child: StreamBuilder<DocumentSnapshot>(
                  stream: FirebaseService.nurses.doc(chat.nurseId).snapshots(),
                  builder: (ctx, snap) {
                    final data = snap.data?.data() as Map<String, dynamic>?;
                    final online = data?['isOnline'] as bool? ?? false;
                    return Container(
                      width: 13,
                      height: 13,
                      decoration: BoxDecoration(
                        color:
                            online ? const Color(0xFF4ADE80) : MWColors.muted2,
                        shape: BoxShape.circle,
                        border: Border.all(color: MWColors.bgDeep, width: 2),
                      ),
                    );
                  },
                ),
              ),
          ]),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                    child: Text(
                      isWaiting ? 'Waiting for Nurse' : chat.nurseName,
                      style: poppins(
                          size: 14,
                          weight: chat.hasUnread
                              ? FontWeight.w700
                              : FontWeight.w500),
                    ),
                  ),
                  Text(
                    _timeAgo(chat.lastTime),
                    style: poppins(
                        size: 11,
                        color: chat.hasUnread ? _statusColor : MWColors.muted),
                  ),
                ]),
                const SizedBox(height: 4),
                Text(
                  chat.lastText,
                  style: poppins(
                      size: 12,
                      color: chat.hasUnread
                          ? Colors.white.withValues(alpha: 0.85)
                          : MWColors.muted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (chat.hasUnread)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: _statusColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                chat.status == 'unassigned' ? 'NEW' : 'ACTIVE',
                style: poppins(
                    size: 9,
                    weight: FontWeight.w800,
                    color: const Color(0xFF003344)),
              ),
            )
          else
            const Icon(Icons.chevron_right_rounded,
                color: MWColors.muted, size: 20),
        ]),
      ),
    ).animate().fadeIn(delay: (50 * index).ms).slideX(begin: -0.02);
  }
}

// ── Empty state ───────────────────────────────────────────────────────────────
class _EmptyState extends StatelessWidget {
  final String patientId;
  final String patientName;
  final String patientLocation;
  const _EmptyState({
    required this.patientId,
    required this.patientName,
    required this.patientLocation,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration:
                const BoxDecoration(color: MWColors.cyanDim, shape: BoxShape.circle),
            child: const Icon(Icons.chat_bubble_outline_rounded,
                size: 36, color: MWColors.cyan),
          ),
          const SizedBox(height: 16),
          Text('No conversations yet',
              style: poppins(size: 16, weight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text('Tap the button below to ask a nurse',
              style: poppins(size: 13, color: MWColors.muted)),
          const SizedBox(height: 24),
          GestureDetector(
            onTap: () => showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (_) => _AskSheet(
                patientId: patientId,
                patientName: patientName,
                patientLocation: patientLocation,
              ),
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
              decoration: BoxDecoration(
                gradient: MWColors.gradBtn,
                borderRadius: BorderRadius.circular(28),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.add_rounded,
                    color: Color(0xFF003344), size: 18),
                const SizedBox(width: 6),
                Text('Ask a Nurse',
                    style: poppins(
                        size: 14,
                        weight: FontWeight.w700,
                        color: const Color(0xFF003344))),
              ]),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms).scale(begin: const Offset(0.95, 0.95));
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Chat Page — full conversation with ONE nurse
// ─────────────────────────────────────────────────────────────────────────────
class _ChatPage extends StatefulWidget {
  final _NurseChat chat;
  final String patientId;
  final String patientName;
  final String patientLocation;
  const _ChatPage({
    required this.chat,
    required this.patientId,
    required this.patientName,
    required this.patientLocation,
  });
  @override
  State<_ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<_ChatPage> {
  final _scrollCtrl = ScrollController();
  final _msgCtrl = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _scrollCtrl.dispose();
    _msgCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send(List<QuestionModel> questions) async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty) return;

    setState(() => _sending = true);
    _msgCtrl.clear();

    try {
      final unanswered =
          questions.where((q) => q.status != QuestionStatus.answered).toList();

      if (unanswered.isNotEmpty) {
        await FirebaseService.sendFollowUp(
          questionId: unanswered.last.id,
          from: 'patient',
          text: text,
        );
      } else {
        final newId = await FirebaseService.sendQuestion(
          patientId: widget.patientId,
          patientName: widget.patientName,
          patientLocation: widget.patientLocation,
          message: text,
        );
        if (widget.chat.nurseId != '__unassigned__') {
          await FirebaseService.assignQuestion(
            questionId: newId,
            nurseId: widget.chat.nurseId,
            nurseName: widget.chat.nurseName,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Error: $e'), backgroundColor: MWColors.red));
      }
    }

    if (mounted) setState(() => _sending = false);
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final isWaiting = widget.chat.nurseId == '__unassigned__';

    return Scaffold(
      backgroundColor: const Color(0xFF0D1B22),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A2C37),
        elevation: 0,
        foregroundColor: Colors.white,
        titleSpacing: 0,
        title: Row(children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: isWaiting ? MWColors.cyanDim : MWColors.blueDim,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: isWaiting
                ? const Icon(Icons.hourglass_top_rounded,
                    color: MWColors.cyan, size: 18)
                : Text(
                    widget.chat.nurseName[0].toUpperCase(),
                    style: poppins(
                        size: 16,
                        weight: FontWeight.w700,
                        color: const Color(0xFF7AB8FF)),
                  ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isWaiting ? 'Waiting for Nurse' : widget.chat.nurseName,
                  style: poppins(size: 15, weight: FontWeight.w600),
                ),
                if (!isWaiting)
                  StreamBuilder<DocumentSnapshot>(
                    stream: FirebaseService.nurses
                        .doc(widget.chat.nurseId)
                        .snapshots(),
                    builder: (ctx, snap) {
                      final data = snap.data?.data() as Map<String, dynamic>?;
                      final online = data?['isOnline'] as bool? ?? false;
                      return Row(children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: online
                                ? const Color(0xFF4ADE80)
                                : MWColors.muted2,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          online ? 'Online' : 'Offline',
                          style: poppins(
                              size: 11,
                              color: online
                                  ? const Color(0xFF4ADE80)
                                  : MWColors.muted),
                        ),
                      ]);
                    },
                  )
                else
                  Text('Questions will be assigned soon',
                      style: poppins(size: 11, color: MWColors.muted)),
              ],
            ),
          ),
        ]),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseService.questions
            .where('patientId', isEqualTo: widget.patientId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
                child: CircularProgressIndicator(color: MWColors.cyan));
          }

          final docs = snapshot.data?.docs ?? [];
          final allQuestions = docs
              .map((d) => QuestionModel.fromDoc(d))
              .toList()
            ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

          final nurseQuestions = allQuestions.where((q) {
            if (widget.chat.nurseId == '__unassigned__') {
              return q.assignedNurseId == null;
            }
            return q.assignedNurseId == widget.chat.nurseId;
          }).toList();

          final msgs = _flatten(nurseQuestions);

          final hasUnassigned =
              nurseQuestions.any((q) => q.status == QuestionStatus.unassigned);
          final hasAssigned =
              nurseQuestions.any((q) => q.status == QuestionStatus.assigned);
          final status = hasUnassigned
              ? 'unassigned'
              : hasAssigned
                  ? 'assigned'
                  : 'answered';

          _scrollToBottom();

          return Column(
            children: [
              _StatusBanner(status: status, nurseName: widget.chat.nurseName),
              Expanded(
                child: msgs.isEmpty
                    ? Center(
                        child: Text('No messages yet',
                            style: poppins(size: 13, color: MWColors.muted)),
                      )
                    : ListView.builder(
                        controller: _scrollCtrl,
                        padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
                        itemCount: msgs.length,
                        itemBuilder: (_, i) => _Bubble(msg: msgs[i]),
                      ),
              ),
              _InputBar(
                ctrl: _msgCtrl,
                sending: _sending,
                onSend: () => _send(nurseQuestions),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ── Status banner ─────────────────────────────────────────────────────────────
class _StatusBanner extends StatelessWidget {
  final String status;
  final String? nurseName;
  const _StatusBanner({required this.status, required this.nurseName});

  @override
  Widget build(BuildContext context) {
    if (status == 'answered') return const SizedBox.shrink();
    final isAssigned = status == 'assigned';
    final color = isAssigned ? MWColors.amber : MWColors.cyan;
    final text = isAssigned
        ? '🩺 ${nurseName ?? "A nurse"} is reviewing your messages'
        : '⏳ Waiting for an available nurse';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      color: color.withValues(alpha: 0.1),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(text, style: poppins(size: 12, color: color)),
      ]),
    );
  }
}

// ── Chat bubble ───────────────────────────────────────────────────────────────
class _Bubble extends StatelessWidget {
  final _Msg msg;
  const _Bubble({required this.msg});

  String _fmt(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Widget build(BuildContext context) {
    final isMe = msg.isFromPatient;
    final bgColor = msg.isOfficialAnswer
        ? const Color(0xFF1B3A2D)
        : isMe
            ? const Color(0xFF005C4B)
            : const Color(0xFF1F2C34);

    final radius = isMe
        ? const BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
            bottomLeft: Radius.circular(16),
            bottomRight: Radius.circular(4))
        : const BorderRadius.only(
            topLeft: Radius.circular(4),
            topRight: Radius.circular(16),
            bottomLeft: Radius.circular(16),
            bottomRight: Radius.circular(16));

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 4),
        constraints:
            BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: radius,
          border: msg.isOfficialAnswer
              ? Border.all(color: MWColors.green.withValues(alpha: 0.35))
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Quoted reply block: shown to patient so they know
            //    which of their messages the nurse was answering ─────────────
            if (!isMe && msg.replyToText != null)
              _PatientQuotedBlock(
                text: msg.replyToText!,
                isOfficialAnswer: msg.isOfficialAnswer,
              ),

            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Sender name label for nurse messages
                  if (!isMe && msg.senderName != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Text(msg.senderName!,
                          style: poppins(
                              size: 11,
                              weight: FontWeight.w600,
                              color: const Color(0xFF53BDEB))),
                    ),
                  // "Official Answer" label
                  if (msg.isOfficialAnswer)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(children: [
                        const Icon(Icons.check_circle_rounded,
                            size: 13, color: MWColors.green),
                        const SizedBox(width: 4),
                        Text('Official Answer',
                            style: poppins(size: 11, color: MWColors.green)),
                      ]),
                    ),
                  Text(msg.text, style: poppins(size: 14, color: Colors.white)),
                  const SizedBox(height: 3),
                  Align(
                    alignment: Alignment.bottomRight,
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Text(_fmt(msg.time),
                          style: poppins(size: 10, color: MWColors.muted)),
                      if (isMe) ...[
                        const SizedBox(width: 3),
                        const Icon(Icons.done_all_rounded,
                            size: 13, color: Color(0xFF53BDEB)),
                      ],
                    ]),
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

// ── Quoted block shown inside nurse's bubble on PATIENT side ──────────────────
/// This lets the patient instantly see which of their messages the nurse
/// answered without scrolling through the whole conversation.
class _PatientQuotedBlock extends StatelessWidget {
  final String text;
  final bool isOfficialAnswer;
  const _PatientQuotedBlock(
      {required this.text, required this.isOfficialAnswer});

  @override
  Widget build(BuildContext context) {
    final accentColor = isOfficialAnswer ? MWColors.green : MWColors.cyan;

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 10, 10, 0),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.3),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(6),
          topRight: Radius.circular(6),
        ),
        border: Border(
          left: BorderSide(color: accentColor, width: 3),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(Icons.reply_rounded, size: 11, color: accentColor),
            const SizedBox(width: 4),
            Text(
              'Your message',
              style: poppins(
                  size: 10, weight: FontWeight.w600, color: accentColor),
            ),
          ]),
          const SizedBox(height: 3),
          Text(
            text,
            style: poppins(size: 12, color: Colors.white.withValues(alpha: 0.75)),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

// ── Input bar ─────────────────────────────────────────────────────────────────
class _InputBar extends StatelessWidget {
  final TextEditingController ctrl;
  final bool sending;
  final VoidCallback onSend;
  const _InputBar(
      {required this.ctrl, required this.sending, required this.onSend});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 8,
        left: 10,
        right: 10,
        top: 8,
      ),
      color: const Color(0xFF1A2C37),
      child: Row(children: [
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF2A3942),
              borderRadius: BorderRadius.circular(24),
            ),
            child: TextField(
              controller: ctrl,
              style: poppins(size: 14, color: Colors.white),
              maxLines: 4,
              minLines: 1,
              textInputAction: TextInputAction.newline,
              decoration: InputDecoration(
                hintText: 'Type a message...',
                hintStyle: poppins(size: 13, color: MWColors.muted),
                border: InputBorder.none,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: sending ? null : onSend,
          child: Container(
            width: 46,
            height: 46,
            decoration: const BoxDecoration(
                gradient: MWColors.gradBtn, shape: BoxShape.circle),
            child: sending
                ? const Center(
                    child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Color(0xFF003344)),
                  ))
                : const Icon(Icons.send_rounded,
                    color: Color(0xFF003344), size: 20),
          ),
        ),
      ]),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Ask Sheet — sends a brand new question
// ─────────────────────────────────────────────────────────────────────────────
class _AskSheet extends StatefulWidget {
  final String patientId;
  final String patientName;
  final String patientLocation;
  const _AskSheet({
    required this.patientId,
    required this.patientName,
    required this.patientLocation,
  });
  @override
  State<_AskSheet> createState() => _AskSheetState();
}

class _AskSheetState extends State<_AskSheet> {
  final _msgCtrl = TextEditingController();
  bool _isSending = false;

  @override
  void dispose() {
    _msgCtrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please write your question first')));
      return;
    }
    setState(() => _isSending = true);
    try {
      await FirebaseService.sendQuestion(
        patientId: widget.patientId,
        patientName: widget.patientName,
        patientLocation: widget.patientLocation,
        message: text,
      );
      if (mounted) Navigator.pop(context);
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
          Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: MWColors.gradBtn,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.medical_services_rounded,
                  color: Color(0xFF003344), size: 18),
            ),
            const SizedBox(width: 10),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Ask a Nurse',
                  style: poppins(size: 18, weight: FontWeight.w700)),
              Text('Any available nurse will respond',
                  style: poppins(size: 11, color: MWColors.muted)),
            ]),
          ]),
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              color: MWColors.bgCard2,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: MWColors.border),
            ),
            child: TextField(
              controller: _msgCtrl,
              style: poppins(size: 14),
              maxLines: 5,
              minLines: 3,
              maxLength: 500,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Describe your health problem clearly...',
                hintStyle: poppins(size: 13, color: MWColors.muted),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.all(14),
                counterStyle: poppins(size: 11, color: MWColors.muted),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                'Headache',
                'Fever',
                'Stomach pain',
                'Medication',
                'Wound care',
              ]
                  .map((s) => GestureDetector(
                        onTap: () {
                          _msgCtrl.text = 'I have a $s. ';
                          _msgCtrl.selection = TextSelection.fromPosition(
                              TextPosition(offset: _msgCtrl.text.length));
                        },
                        child: Container(
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: MWColors.cyanDim,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: MWColors.borderCyan),
                          ),
                          child: Text(s,
                              style:
                                  poppins(size: 11, color: MWColors.cyanText)),
                        ),
                      ))
                  .toList(),
            ),
          ),
          const SizedBox(height: 16),
          GradientButton(
            label: 'SEND TO NURSE',
            icon: Icons.send_rounded,
            isLoading: _isSending,
            onPressed: _isSending ? null : _send,
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
