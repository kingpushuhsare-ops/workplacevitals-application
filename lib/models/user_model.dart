import 'package:cloud_firestore/cloud_firestore.dart';

class NurseModel {
  final String uid;
  final String fullName;
  final String email;
  final String phoneNumber;
  final String licenseNumber;
  final String ghanaCardNumber; // NEW
  final DateTime createdAt;
  final String role;
  final bool isActive;
  final String? profileImageUrl;
  final String? hospitalAffiliation;
  final int totalPatientsTreated;

  NurseModel({
    required this.uid,
    required this.fullName,
    required this.email,
    required this.phoneNumber,
    required this.licenseNumber,
    required this.ghanaCardNumber, // NEW
    required this.createdAt,
    required this.role,
    required this.isActive,
    this.profileImageUrl,
    this.hospitalAffiliation,
    this.totalPatientsTreated = 0,
  });

  factory NurseModel.fromFirestore(Map<String, dynamic> data, String uid) {
    return NurseModel(
      uid: uid,
      fullName: data['fullName'] ?? '',
      email: data['email'] ?? '',
      phoneNumber: data['phoneNumber'] ?? '',
      licenseNumber: data['licenseNumber'] ?? '',
      ghanaCardNumber: data['ghanaCardNumber'] ?? '', // NEW
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      role: data['role'] ?? 'nurse',
      isActive: data['isActive'] ?? true,
      profileImageUrl: data['profileImageUrl'],
      hospitalAffiliation: data['hospitalAffiliation'],
      totalPatientsTreated: data['totalPatientsTreated'] ?? 0,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'fullName': fullName,
      'email': email,
      'phoneNumber': phoneNumber,
      'licenseNumber': licenseNumber,
      'ghanaCardNumber': ghanaCardNumber, // NEW
      'createdAt': Timestamp.fromDate(createdAt),
      'role': role,
      'isActive': isActive,
      'profileImageUrl': profileImageUrl,
      'hospitalAffiliation': hospitalAffiliation,
      'totalPatientsTreated': totalPatientsTreated,
    };
  }

  NurseModel copyWith({
    String? uid,
    String? fullName,
    String? email,
    String? phoneNumber,
    String? licenseNumber,
    String? ghanaCardNumber, // NEW
    DateTime? createdAt,
    String? role,
    bool? isActive,
    String? profileImageUrl,
    String? hospitalAffiliation,
    int? totalPatientsTreated,
  }) {
    return NurseModel(
      uid: uid ?? this.uid,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      licenseNumber: licenseNumber ?? this.licenseNumber,
      ghanaCardNumber: ghanaCardNumber ?? this.ghanaCardNumber, // NEW
      createdAt: createdAt ?? this.createdAt,
      role: role ?? this.role,
      isActive: isActive ?? this.isActive,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      hospitalAffiliation: hospitalAffiliation ?? this.hospitalAffiliation,
      totalPatientsTreated: totalPatientsTreated ?? this.totalPatientsTreated,
    );
  }
}

class PatientModel {
  final String uid;
  final String nurseId;
  final String fullName;
  final int age;
  final String gender;
  final String occupation;
  final String workplaceLocation;
  final String? phoneNumber;
  final String? emergencyContact;
  final DateTime createdAt;
  final DateTime lastCheckup;
  final List<String> medicalConditions;
  final List<String> allergies;
  final bool isActive;

  PatientModel({
    required this.uid,
    required this.nurseId,
    required this.fullName,
    required this.age,
    required this.gender,
    required this.occupation,
    required this.workplaceLocation,
    this.phoneNumber,
    this.emergencyContact,
    required this.createdAt,
    required this.lastCheckup,
    this.medicalConditions = const [],
    this.allergies = const [],
    this.isActive = true,
  });

  factory PatientModel.fromFirestore(Map<String, dynamic> data, String uid) {
    return PatientModel(
      uid: uid,
      nurseId: data['nurseId'] ?? '',
      fullName: data['fullName'] ?? '',
      age: data['age'] ?? 0,
      gender: data['gender'] ?? '',
      occupation: data['occupation'] ?? '',
      workplaceLocation: data['workplaceLocation'] ?? '',
      phoneNumber: data['phoneNumber'],
      emergencyContact: data['emergencyContact'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      lastCheckup:
          (data['lastCheckup'] as Timestamp?)?.toDate() ?? DateTime.now(),
      medicalConditions: List<String>.from(data['medicalConditions'] ?? []),
      allergies: List<String>.from(data['allergies'] ?? []),
      isActive: data['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'nurseId': nurseId,
      'fullName': fullName,
      'age': age,
      'gender': gender,
      'occupation': occupation,
      'workplaceLocation': workplaceLocation,
      'phoneNumber': phoneNumber,
      'emergencyContact': emergencyContact,
      'createdAt': Timestamp.fromDate(createdAt),
      'lastCheckup': Timestamp.fromDate(lastCheckup),
      'medicalConditions': medicalConditions,
      'allergies': allergies,
      'isActive': isActive,
    };
  }

  PatientModel copyWith({
    String? uid,
    String? nurseId,
    String? fullName,
    int? age,
    String? gender,
    String? occupation,
    String? workplaceLocation,
    String? phoneNumber,
    String? emergencyContact,
    DateTime? createdAt,
    DateTime? lastCheckup,
    List<String>? medicalConditions,
    List<String>? allergies,
    bool? isActive,
  }) {
    return PatientModel(
      uid: uid ?? this.uid,
      nurseId: nurseId ?? this.nurseId,
      fullName: fullName ?? this.fullName,
      age: age ?? this.age,
      gender: gender ?? this.gender,
      occupation: occupation ?? this.occupation,
      workplaceLocation: workplaceLocation ?? this.workplaceLocation,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      emergencyContact: emergencyContact ?? this.emergencyContact,
      createdAt: createdAt ?? this.createdAt,
      lastCheckup: lastCheckup ?? this.lastCheckup,
      medicalConditions: medicalConditions ?? this.medicalConditions,
      allergies: allergies ?? this.allergies,
      isActive: isActive ?? this.isActive,
    );
  }
}

class VitalsRecord {
  final String id;
  final String patientId;
  final String nurseId;
  final DateTime recordedAt;
  final String? bloodPressure;
  final double? temperature;
  final double? bloodSugar;
  final double? weight;
  final double? heartRate;
  final double? oxygenSaturation;
  final String? notes;
  final String? recommendations;

  VitalsRecord({
    required this.id,
    required this.patientId,
    required this.nurseId,
    required this.recordedAt,
    this.bloodPressure,
    this.temperature,
    this.bloodSugar,
    this.weight,
    this.heartRate,
    this.oxygenSaturation,
    this.notes,
    this.recommendations,
  });

  factory VitalsRecord.fromFirestore(Map<String, dynamic> data, String id) {
    return VitalsRecord(
      id: id,
      patientId: data['patientId'] ?? '',
      nurseId: data['nurseId'] ?? '',
      recordedAt:
          (data['recordedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      bloodPressure: data['bloodPressure'],
      temperature: data['temperature']?.toDouble(),
      bloodSugar: data['bloodSugar']?.toDouble(),
      weight: data['weight']?.toDouble(),
      heartRate: data['heartRate']?.toDouble(),
      oxygenSaturation: data['oxygenSaturation']?.toDouble(),
      notes: data['notes'],
      recommendations: data['recommendations'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'patientId': patientId,
      'nurseId': nurseId,
      'recordedAt': Timestamp.fromDate(recordedAt),
      'bloodPressure': bloodPressure,
      'temperature': temperature,
      'bloodSugar': bloodSugar,
      'weight': weight,
      'heartRate': heartRate,
      'oxygenSaturation': oxygenSaturation,
      'notes': notes,
      'recommendations': recommendations,
    };
  }

  Map<String, dynamic> getVitalStatus() {
    Map<String, dynamic> status = {};
    if (bloodPressure != null) {
      status['bloodPressure'] = 'Needs Review';
      status['bloodPressureColor'] = 'warning';
    }
    if (temperature != null) {
      if (temperature! >= 36.1 && temperature! <= 37.2) {
        status['temperature'] = 'Normal';
        status['temperatureColor'] = 'success';
      } else {
        status['temperature'] = 'Abnormal';
        status['temperatureColor'] = 'danger';
      }
    }
    if (bloodSugar != null) {
      if (bloodSugar! >= 70 && bloodSugar! <= 140) {
        status['bloodSugar'] = 'Normal';
        status['bloodSugarColor'] = 'success';
      } else {
        status['bloodSugar'] = 'Abnormal';
        status['bloodSugarColor'] = 'danger';
      }
    }
    return status;
  }
}
