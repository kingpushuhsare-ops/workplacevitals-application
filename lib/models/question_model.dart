// lib/models/question_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';

enum QuestionStatus { unassigned, assigned, answered }

class QuestionModel {
  final String id;
  final String patientId;
  final String patientName;
  final String patientLocation;
  final String message;
  final String? audioUrl;
  final List<Map<String, dynamic>> thread;
  final String? answer;
  final String? answerAudioUrl;
  final String? assignedNurseId;
  final String? assignedNurseName;
  final QuestionStatus status;
  final DateTime createdAt;
  final DateTime? answeredAt;
  final bool? helpful;
  final int textsSentToday;
  final int voicesSentToday;
  final String?
      replyToText; // ← NEW: which patient message the nurse replied to

  QuestionModel({
    required this.id,
    required this.patientId,
    required this.patientName,
    required this.patientLocation,
    required this.message,
    this.audioUrl,
    this.thread = const [],
    this.answer,
    this.answerAudioUrl,
    this.assignedNurseId,
    this.assignedNurseName,
    required this.status,
    required this.createdAt,
    this.answeredAt,
    this.helpful,
    this.textsSentToday = 0,
    this.voicesSentToday = 0,
    this.replyToText, // ← NEW
  });

  factory QuestionModel.fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return QuestionModel(
      id: doc.id,
      patientId: d['patientId'] ?? '',
      patientName: d['patientName'] ?? '',
      patientLocation: d['patientLocation'] ?? '',
      message: d['message'] ?? '',
      audioUrl: d['audioUrl'],
      thread: List<Map<String, dynamic>>.from(d['thread'] ?? []),
      answer: d['answer'],
      answerAudioUrl: d['answerAudioUrl'],
      assignedNurseId: d['assignedNurseId'],
      assignedNurseName: d['assignedNurseName'],
      status: QuestionStatus.values.firstWhere(
        (s) => s.name == (d['status'] ?? 'unassigned'),
        orElse: () => QuestionStatus.unassigned,
      ),
      createdAt: d['createdAt'] != null
          ? (d['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      answeredAt: d['answeredAt'] != null
          ? (d['answeredAt'] as Timestamp).toDate()
          : null,
      helpful: d['helpful'],
      textsSentToday: d['textsSentToday'] ?? 0,
      voicesSentToday: d['voicesSentToday'] ?? 0,
      replyToText: d['replyToText'], // ← NEW
    );
  }

  Map<String, dynamic> toMap() => {
        'patientId': patientId,
        'patientName': patientName,
        'patientLocation': patientLocation,
        'message': message,
        if (audioUrl != null) 'audioUrl': audioUrl,
        'thread': thread,
        if (answer != null) 'answer': answer,
        if (answerAudioUrl != null) 'answerAudioUrl': answerAudioUrl,
        if (assignedNurseId != null) 'assignedNurseId': assignedNurseId,
        if (assignedNurseName != null) 'assignedNurseName': assignedNurseName,
        'status': status.name,
        'createdAt': Timestamp.fromDate(createdAt),
        if (answeredAt != null) 'answeredAt': Timestamp.fromDate(answeredAt!),
        if (helpful != null) 'helpful': helpful,
        'textsSentToday': textsSentToday,
        'voicesSentToday': voicesSentToday,
        if (replyToText != null) 'replyToText': replyToText, // ← NEW
      };
}

// ── Reminder ──────────────────────────────────────────────────────────────────
class ReminderModel {
  final String id;
  final String patientId;
  final String medicineName;
  final String timeString;
  final List<int> days;
  final DateTime? endDate;
  final bool isActive;
  final int notificationId;

  ReminderModel({
    required this.id,
    required this.patientId,
    required this.medicineName,
    required this.timeString,
    required this.days,
    this.endDate,
    this.isActive = true,
    required this.notificationId,
  });

  factory ReminderModel.fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return ReminderModel(
      id: doc.id,
      patientId: d['patientId'] ?? '',
      medicineName: d['medicineName'] ?? '',
      timeString: d['timeString'] ?? '08:00',
      days: List<int>.from(d['days'] ?? []),
      endDate:
          d['endDate'] != null ? (d['endDate'] as Timestamp).toDate() : null,
      isActive: d['isActive'] ?? true,
      notificationId: d['notificationId'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
        'patientId': patientId,
        'medicineName': medicineName,
        'timeString': timeString,
        'days': days,
        if (endDate != null) 'endDate': Timestamp.fromDate(endDate!),
        'isActive': isActive,
        'notificationId': notificationId,
      };
}

// ── Facility ──────────────────────────────────────────────────────────────────
class FacilityModel {
  final String id;
  final String name;
  final String type;
  final String location;
  final String region;
  final String hours;
  final String? prices;
  final String addedByNurseId;
  final DateTime createdAt;

  FacilityModel({
    required this.id,
    required this.name,
    required this.type,
    required this.location,
    required this.region,
    required this.hours,
    this.prices,
    required this.addedByNurseId,
    required this.createdAt,
  });

  factory FacilityModel.fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return FacilityModel(
      id: doc.id,
      name: d['name'] ?? '',
      type: d['type'] ?? 'hospital',
      location: d['location'] ?? '',
      region: d['region'] ?? '',
      hours: d['hours'] ?? '',
      prices: d['prices'],
      addedByNurseId: d['addedByNurseId'] ?? '',
      createdAt: d['createdAt'] != null
          ? (d['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }
}
