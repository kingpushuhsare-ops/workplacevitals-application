// lib/services/firebase_service.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

class FirebaseService {
  static FirebaseAuth auth = FirebaseAuth.instance;
  static FirebaseFirestore firestore = FirebaseFirestore.instance;

  // ── Collections ───────────────────────────────────────────────────────────
  static CollectionReference nurses = firestore.collection('nurses');
  static CollectionReference patients = firestore.collection('patients');
  static CollectionReference vitals = firestore.collection('vitals');
  static CollectionReference questions = firestore.collection('questions');
  static CollectionReference reminders = firestore.collection('reminders');
  static CollectionReference doseLogs = firestore.collection('doseLogs');
  static CollectionReference facilities = firestore.collection('facilities');
  static CollectionReference appUsers = firestore.collection('appUsers');

  static Future<void> initialize() async {
    firestore.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
    await auth.setPersistence(Persistence.LOCAL);
  }

  // ── FIXED isOnline — works with ALL versions of connectivity_plus ─────────
  static Future<bool> isOnline() async {
    try {
      final result = await Connectivity().checkConnectivity();
      return (result as List).any((r) => r != ConnectivityResult.none);
    } catch (_) {
      return true;
    }
  }

  // ── Register nurse ────────────────────────────────────────────────────────
  static Future<UserCredential?> registerNurse({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    String otherName = '',
    required String fullName,
    required String phoneNumber,
    required String licenseNumber,
    required String ghanaCardNumber,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final credential = await auth.createUserWithEmailAndPassword(
      email: normalizedEmail,
      password: password,
    );
    final uid = credential.user!.uid;
    await nurses.doc(uid).set({
      'uid': uid,
      'firstName': firstName,
      'lastName': lastName,
      'otherName': otherName,
      'fullName': fullName,
      'email': normalizedEmail,
      'phoneNumber': phoneNumber.trim(),
      'licenseNumber': licenseNumber.trim(),
      'ghanaCardNumber': ghanaCardNumber.trim(),
      'createdAt': FieldValue.serverTimestamp(),
      'role': 'nurse',
      'isActive': true,
      'totalPatientsTreated': 0,
    });
    await appUsers.doc(uid).set({
      'uid': uid,
      'role': 'nurse',
      'firstName': firstName,
      'lastName': lastName,
      'otherName': otherName,
      'fullName': fullName,
      'email': normalizedEmail,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return credential;
  }

  // ── Register patient ──────────────────────────────────────────────────────
  static Future<UserCredential?> registerPatient({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    String otherName = '',
    required String fullName,
    required String phoneNumber,
    required String location,
    required DateTime dateOfBirth,
    String nhisNumber = '',
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final credential = await auth.createUserWithEmailAndPassword(
      email: normalizedEmail,
      password: password,
    );
    final uid = credential.user!.uid;
    final now = DateTime.now();
    int age = now.year - dateOfBirth.year;
    if (now.month < dateOfBirth.month ||
        (now.month == dateOfBirth.month && now.day < dateOfBirth.day)) {
      age--;
    }
    await appUsers.doc(uid).set({
      'uid': uid,
      'role': 'patient',
      'firstName': firstName,
      'lastName': lastName,
      'otherName': otherName,
      'fullName': fullName,
      'email': normalizedEmail,
      'phoneNumber': phoneNumber.trim(),
      'location': location.trim(),
      'dateOfBirth': Timestamp.fromDate(dateOfBirth),
      'age': age,
      if (nhisNumber.isNotEmpty) 'nhisNumber': nhisNumber,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return credential;
  }

  // ── Login ─────────────────────────────────────────────────────────────────
  static Future<UserCredential?> loginNurse({
    required String email,
    required String password,
  }) async {
    return await auth.signInWithEmailAndPassword(
      email: email.trim().toLowerCase(),
      password: password,
    );
  }

  // ── Get user role ─────────────────────────────────────────────────────────
  static Future<String> getUserRole(String uid) async {
    try {
      final doc = await appUsers.doc(uid).get();
      if (doc.exists) {
        return (doc.data() as Map<String, dynamic>)['role'] ?? 'patient';
      }
    } catch (_) {}
    try {
      final doc = await nurses.doc(uid).get();
      if (doc.exists) return 'nurse';
    } catch (_) {}
    return 'patient';
  }

  // ── Reset password ────────────────────────────────────────────────────────
  static Future<void> resetPassword({required String email}) async {
    await auth.sendPasswordResetEmail(email: email.trim().toLowerCase());
  }

  // ── Send question ─────────────────────────────────────────────────────────
  static Future<String> sendQuestion({
    required String patientId,
    required String patientName,
    required String patientLocation,
    required String message,
  }) async {
    final doc = await questions.add({
      'patientId': patientId,
      'patientName': patientName,
      'patientLocation': patientLocation,
      'message': message,
      'thread': [],
      'status': 'unassigned',
      'createdAt': FieldValue.serverTimestamp(),
      'textsSentToday': 1,
      'voicesSentToday': 0,
    });
    return doc.id;
  }

  // ── Assign question to nurse ──────────────────────────────────────────────
  static Future<void> assignQuestion({
    required String questionId,
    required String nurseId,
    required String nurseName,
  }) async {
    await questions.doc(questionId).update({
      'assignedNurseId': nurseId,
      'assignedNurseName': nurseName,
      'status': 'assigned',
    });
  }

  // ── Nurse sends official answer to the ORIGINAL question ─────────────────
  // Marks the whole question doc as answered (status='answered').
  // replyToText: the specific patient message the nurse was responding to.
  static Future<void> answerQuestion({
    required String questionId,
    required String answer,
    String? replyToText,
  }) async {
    await questions.doc(questionId).update({
      'answer': answer,
      'status': 'answered',
      'answeredAt': FieldValue.serverTimestamp(),
      if (replyToText != null) 'replyToText': replyToText,
    });
  }

  // ── Nurse sends an official answer to a SPECIFIC follow-up message ───────
  // Used when the original question is already answered, but a later
  // patient follow-up message needs its own official "Write Answer".
  // Appends to thread with type:'answer' so the UI can mark THIS specific
  // message as resolved (ticked), without affecting other messages.
  static Future<void> answerFollowUp({
    required String questionId,
    required String answer,
    required String replyToText,
  }) async {
    await questions.doc(questionId).update({
      'thread': FieldValue.arrayUnion([
        {
          'from': 'nurse',
          'text': answer,
          'sentAt': DateTime.now().toIso8601String(),
          'replyToText': replyToText,
          'type': 'answer',
        }
      ]),
    });
  }

  // ── Follow-up thread message (quick reply, does NOT close the question) ──
  // Used by both patient and nurse to send back-and-forth messages.
  // replyToText: optional quoted message shown as context inside the bubble.
  static Future<void> sendFollowUp({
    required String questionId,
    required String from,
    required String text,
    String? replyToText,
  }) async {
    await questions.doc(questionId).update({
      'thread': FieldValue.arrayUnion([
        {
          'from': from,
          'text': text,
          'sentAt': DateTime.now().toIso8601String(),
          if (replyToText != null) 'replyToText': replyToText,
          'type': 'reply',
        }
      ]),
    });
  }

  // ── Save reminder ─────────────────────────────────────────────────────────
  static Future<String> saveReminder({
    required String patientId,
    required String medicineName,
    required String timeString,
    required List<int> days,
    DateTime? endDate,
    required int notificationId,
  }) async {
    final doc = await reminders.add({
      'patientId': patientId,
      'medicineName': medicineName,
      'timeString': timeString,
      'days': days,
      if (endDate != null) 'endDate': Timestamp.fromDate(endDate),
      'isActive': true,
      'notificationId': notificationId,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  // ── Log dose ──────────────────────────────────────────────────────────────
  static Future<void> logDose({
    required String reminderId,
    required String patientId,
    required bool taken,
  }) async {
    await doseLogs.add({
      'reminderId': reminderId,
      'patientId': patientId,
      'taken': taken,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  // ── Save vitals ───────────────────────────────────────────────────────────
  static Future<void> saveVitals({
    required String patientId,
    required Map<String, dynamic> vitalsData,
  }) async {
    final String nurseId = auth.currentUser?.uid ?? 'unknown';
    await vitals.add({
      ...vitalsData,
      'patientId': patientId,
      'nurseId': nurseId,
      'recordedAt': FieldValue.serverTimestamp(),
    });
  }

  // ── Save patient ──────────────────────────────────────────────────────────
  static Future<DocumentReference> savePatient({
    required Map<String, dynamic> patientData,
  }) async {
    return await patients.add({
      ...patientData,
      'createdAt': FieldValue.serverTimestamp(),
      'createdBy': auth.currentUser?.uid,
    });
  }

  static User? getCurrentUser() => auth.currentUser;
  static Future<void> signOut() async => await auth.signOut();
}
