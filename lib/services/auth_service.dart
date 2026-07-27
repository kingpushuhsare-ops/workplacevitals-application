// lib/services/auth_service.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_service.dart';
import '../models/user_model.dart';

class AuthService extends ChangeNotifier {
  User? _user;
  bool _isLoading = false;
  String? _errorMessage;
  NurseModel? _currentNurse;
  String _userRole = '';

  User? get user => _user;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  NurseModel? get currentNurse => _currentNurse;
  String get userRole => _userRole;
  bool get isNurse => _userRole == 'nurse';
  bool get isPatient => _userRole == 'patient';

  AuthService() {
    _user = FirebaseService.getCurrentUser();
    _setupAuthListener();
    if (_user != null) _loadCurrentUserData();
  }

  void _setupAuthListener() {
    FirebaseService.auth.authStateChanges().listen((User? user) {
      _user = user;
      if (user != null) {
        _loadCurrentUserData();
      } else {
        _currentNurse = null;
        _userRole = '';
      }
      notifyListeners();
    });
  }

  Future<void> _loadCurrentUserData() async {
    if (_user == null) return;
    try {
      _userRole = await FirebaseService.getUserRole(_user!.uid);
      if (_userRole == 'nurse') {
        final doc = await FirebaseService.nurses.doc(_user!.uid).get();
        if (doc.exists) {
          _currentNurse = NurseModel.fromFirestore(
              doc.data() as Map<String, dynamic>, _user!.uid);
        }
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading user data: $e');
    }
  }

  Future<NurseModel?> getCurrentUserData() async {
    if (_user == null) return null;
    try {
      final doc = await FirebaseService.nurses.doc(_user!.uid).get();
      if (doc.exists) {
        return NurseModel.fromFirestore(
            doc.data() as Map<String, dynamic>, _user!.uid);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // Get patient profile data
  Future<Map<String, dynamic>?> getPatientProfile() async {
    if (_user == null) return null;
    try {
      final doc = await FirebaseService.appUsers.doc(_user!.uid).get();
      if (doc.exists) return doc.data() as Map<String, dynamic>;
      return null;
    } catch (e) {
      return null;
    }
  }

  // ── Register nurse ─────────────────────────────────────────────────────────
  Future<bool> register({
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
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await FirebaseService.registerNurse(
        email: email,
        password: password,
        firstName: firstName,
        lastName: lastName,
        otherName: otherName,
        fullName: fullName,
        phoneNumber: phoneNumber,
        licenseNumber: licenseNumber,
        ghanaCardNumber: ghanaCardNumber,
      );
      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      _errorMessage = _friendlyAuthError(e.code);
      notifyListeners();
      return false;
    } catch (e) {
      _isLoading = false;
      _errorMessage = _friendlyError(e.toString());
      notifyListeners();
      return false;
    }
  }

  // ── Register patient ───────────────────────────────────────────────────────
  Future<bool> registerPatient({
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
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await FirebaseService.registerPatient(
        email: email,
        password: password,
        firstName: firstName,
        lastName: lastName,
        otherName: otherName,
        fullName: fullName,
        phoneNumber: phoneNumber,
        location: location,
        dateOfBirth: dateOfBirth,
        nhisNumber: nhisNumber,
      );
      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      _errorMessage = _friendlyAuthError(e.code);
      notifyListeners();
      return false;
    } catch (e) {
      _isLoading = false;
      _errorMessage = _friendlyError(e.toString());
      notifyListeners();
      return false;
    }
  }

  // ── Login — now detects role ───────────────────────────────────────────────
  // Returns: 'success' | 'unverified' | 'error'
  Future<String> login({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await FirebaseService.loginNurse(email: email, password: password);

      // Reload user to get the latest emailVerified status from Firebase
      await FirebaseService.auth.currentUser?.reload();
      _user = FirebaseService.auth.currentUser;

      if (_user != null && !_user!.emailVerified) {
        // Sign them out so they can't access the app
        await FirebaseService.signOut();
        _isLoading = false;
        _errorMessage = null;
        notifyListeners();
        return 'unverified';
      }

      _isLoading = false;
      notifyListeners();
      return 'success';
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      _errorMessage = _friendlyAuthError(e.code);
      notifyListeners();
      return 'error';
    } catch (e) {
      _isLoading = false;
      _errorMessage = _friendlyError(e.toString());
      notifyListeners();
      return 'error';
    }
  }

  // ── Forgot password ────────────────────────────────────────────────────────
  Future<bool> forgotPassword({required String email}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    final normalizedEmail = email.trim().toLowerCase();
    try {
      await FirebaseService.resetPassword(email: normalizedEmail);
      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      _errorMessage = _friendlyAuthError(e.code);
      notifyListeners();
      return false;
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Something went wrong. Please try again.';
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    await FirebaseService.signOut();
    _currentNurse = null;
    _userRole = '';
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  bool get isEmailVerified => _user?.emailVerified ?? false;

  Future<bool> checkEmailVerified() async {
    try {
      await _user?.reload();
      _user = FirebaseService.auth.currentUser;
      notifyListeners();
      return _user?.emailVerified ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> sendVerificationEmail() async {
    try {
      final user = FirebaseService.auth.currentUser;
      if (user != null && !user.emailVerified) {
        await user.sendEmailVerification();
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  String _friendlyError(String raw) {
    if (raw.contains('email-already-in-use')) {
      return 'This email is already registered.';
    }
    if (raw.contains('weak-password')) {
      return 'Password is too weak. Use at least 6 characters.';
    }
    if (raw.contains('invalid-email')) {
      return 'Please enter a valid email address.';
    }
    if (raw.contains('user-not-found')) {
      return 'No account found with that email.';
    }
    if (raw.contains('wrong-password')) {
      return 'Incorrect password. Please try again.';
    }
    if (raw.contains('too-many-requests')) {
      return 'Too many attempts. Please wait and try again.';
    }
    if (raw.contains('network-request-failed')) {
      return 'No internet connection.';
    }
    return raw;
  }

  String _friendlyAuthError(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'This email is already registered.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-not-found':
        return 'No account found with that email.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait and try again.';
      case 'network-request-failed':
        return 'No internet connection.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'operation-not-allowed':
        return 'Password reset is not enabled. Contact support.';
      default:
        return 'Something went wrong ($code). Please try again.';
    }
  }
}
