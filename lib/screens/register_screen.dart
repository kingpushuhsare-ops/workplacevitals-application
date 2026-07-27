// lib/screens/register_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_textfield.dart';
import 'email_verification_screen.dart';

// ── Ghana Card input formatter ────────────────────────────────────────────
// Forces the format GHA-000000000-0 as the user types: digits only,
// 9-digit body + 1 check digit, with the GHA- prefix always present.
class GhanaCardInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    String digits =
        newValue.text.toUpperCase().replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length > 10) digits = digits.substring(0, 10);

    String formatted = 'GHA-';
    if (digits.isNotEmpty) {
      formatted += digits.length > 9 ? digits.substring(0, 9) : digits;
    }
    if (digits.length > 9) {
      formatted += '-${digits.substring(9)}';
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // ── Nurse form controllers ─────────────────────────────────────────────────
  final _nurseFormKey = GlobalKey<FormState>();
  final _nurseFirstNameCtrl = TextEditingController();
  final _nurseLastNameCtrl = TextEditingController();
  final _nurseOtherNameCtrl = TextEditingController();
  final _nurseEmailCtrl = TextEditingController();
  final _nursePhoneCtrl = TextEditingController();
  final _nurseLicenseCtrl = TextEditingController();
  final _nurseGhanaCardCtrl = TextEditingController(text: 'GHA-');
  final _nursePasswordCtrl = TextEditingController();
  final _nurseConfirmCtrl = TextEditingController();
  bool _nurseObscure = true;
  bool _nurseConfirmObscure = true;

  // ── Patient form controllers ───────────────────────────────────────────────
  final _patientFormKey = GlobalKey<FormState>();
  final _patientFirstNameCtrl = TextEditingController();
  final _patientLastNameCtrl = TextEditingController();
  final _patientOtherNameCtrl = TextEditingController();
  final _patientEmailCtrl = TextEditingController();
  final _patientPhoneCtrl = TextEditingController();
  final _patientLocationCtrl = TextEditingController();
  final _patientNhisCtrl = TextEditingController();
  final _patientPasswordCtrl = TextEditingController();
  final _patientConfirmCtrl = TextEditingController();
  bool _patientObscure = true;
  bool _patientConfirmObscure = true;
  DateTime? _patientDob;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    // Put the cursor after "GHA-" so users type straight into the digits.
    _nurseGhanaCardCtrl.selection = TextSelection.fromPosition(
      TextPosition(offset: _nurseGhanaCardCtrl.text.length),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    for (final c in [
      _nurseFirstNameCtrl,
      _nurseLastNameCtrl,
      _nurseOtherNameCtrl,
      _nurseEmailCtrl,
      _nursePhoneCtrl,
      _nurseLicenseCtrl,
      _nurseGhanaCardCtrl,
      _nursePasswordCtrl,
      _nurseConfirmCtrl,
      _patientFirstNameCtrl,
      _patientLastNameCtrl,
      _patientOtherNameCtrl,
      _patientEmailCtrl,
      _patientPhoneCtrl,
      _patientLocationCtrl,
      _patientNhisCtrl,
      _patientPasswordCtrl,
      _patientConfirmCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  // ── Helpers ────────────────────────────────────────────────────────────────
  int _calcAge(DateTime dob) {
    final now = DateTime.now();
    int age = now.year - dob.year;
    if (now.month < dob.month ||
        (now.month == dob.month && now.day < dob.day)) {
      age--;
    }
    return age;
  }

  Future<void> _pickDob() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(2000),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: Color(0xFF00D2D2),
            onPrimary: Colors.black,
            surface: Color(0xFF0D1428),
            onSurface: Colors.white,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _patientDob = picked);
  }

  String _nurseFullName() {
    final parts = [
      _nurseFirstNameCtrl.text.trim(),
      _nurseOtherNameCtrl.text.trim(),
      _nurseLastNameCtrl.text.trim(),
    ].where((s) => s.isNotEmpty).toList();
    return parts.join(' ');
  }

  String _patientFullName() {
    final parts = [
      _patientFirstNameCtrl.text.trim(),
      _patientOtherNameCtrl.text.trim(),
      _patientLastNameCtrl.text.trim(),
    ].where((s) => s.isNotEmpty).toList();
    return parts.join(' ');
  }

  // ── Validators ─────────────────────────────────────────────────────────────
  // Password: min 8 chars, must contain a letter, a number, and a symbol.
  String? _validatePassword(String? v) {
    if (v == null || v.isEmpty) return 'Password is required';
    if (v.length < 8) return 'Must be at least 8 characters';
    if (!RegExp(r'[A-Za-z]').hasMatch(v)) return 'Must include a letter';
    if (!RegExp(r'[0-9]').hasMatch(v)) return 'Must include a number';
    if (!RegExp(r'[!@#$%^&*(),.?":{}|<>_\-\[\]/\\+=~`]').hasMatch(v)) {
      return 'Must include a symbol (e.g. ! @ # \$ %)';
    }
    return null;
  }

  // Ghana Card: strict GHA-000000000-0 format (9-digit body + 1 check digit).
  String? _validateGhanaCard(String? v) {
    if (v == null || v.isEmpty) return 'Required';
    if (!RegExp(r'^GHA-\d{9}-\d$').hasMatch(v)) {
      return 'Format: GHA-000000000-0';
    }
    return null;
  }

  // NHIS: optional, but if filled must be exactly 8 digits.
  String? _validateNhis(String? v) {
    if (v == null || v.isEmpty) return null;
    if (v.length != 8) return 'Must be exactly 8 digits';
    return null;
  }

  // ── Register nurse ─────────────────────────────────────────────────────────
  Future<void> _registerNurse() async {
    if (!_nurseFormKey.currentState!.validate()) return;
    final authService = Provider.of<AuthService>(context, listen: false);
    authService.clearError();
    final success = await authService.register(
      email: _nurseEmailCtrl.text,
      password: _nursePasswordCtrl.text,
      firstName: _nurseFirstNameCtrl.text.trim(),
      lastName: _nurseLastNameCtrl.text.trim(),
      otherName: _nurseOtherNameCtrl.text.trim(),
      fullName: _nurseFullName(),
      phoneNumber: _nursePhoneCtrl.text,
      licenseNumber: _nurseLicenseCtrl.text,
      ghanaCardNumber: _nurseGhanaCardCtrl.text,
    );
    if (!mounted) return;
    if (success) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const EmailVerificationScreen()),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(authService.errorMessage ?? 'Error'),
            backgroundColor: Colors.red),
      );
    }
  }

  // ── Register patient ───────────────────────────────────────────────────────
  Future<void> _registerPatient() async {
    if (!_patientFormKey.currentState!.validate()) return;
    if (_patientDob == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please select your date of birth'),
            backgroundColor: Colors.orange),
      );
      return;
    }
    final authService = Provider.of<AuthService>(context, listen: false);
    authService.clearError();
    final success = await authService.registerPatient(
      email: _patientEmailCtrl.text,
      password: _patientPasswordCtrl.text,
      firstName: _patientFirstNameCtrl.text.trim(),
      lastName: _patientLastNameCtrl.text.trim(),
      otherName: _patientOtherNameCtrl.text.trim(),
      fullName: _patientFullName(),
      phoneNumber: _patientPhoneCtrl.text,
      location: _patientLocationCtrl.text,
      dateOfBirth: _patientDob!,
      nhisNumber: _patientNhisCtrl.text.trim(),
    );
    if (!mounted) return;
    if (success) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const EmailVerificationScreen()),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(authService.errorMessage ?? 'Error'),
            backgroundColor: Colors.red),
      );
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();
    return Scaffold(
      backgroundColor: const Color(0xFF060E1C),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Create Account',
            style: GoogleFonts.poppins(
                color: Colors.white, fontWeight: FontWeight.w600)),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFF00D2D2),
          labelColor: const Color(0xFF00D2D2),
          unselectedLabelColor: Colors.white54,
          labelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600),
          tabs: const [
            Tab(text: 'Patient'),
            Tab(text: 'Nurse'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildPatientForm(authService),
          _buildNurseForm(authService),
        ],
      ),
    );
  }

  // ── Patient form ───────────────────────────────────────────────────────────
  Widget _buildPatientForm(AuthService authService) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _patientFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            Text('Register as Patient',
                style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('Free health advice from real nurses',
                style:
                    GoogleFonts.poppins(color: Colors.white54, fontSize: 13)),
            const SizedBox(height: 24),

            // ── Name fields ────────────────────────────────────────────────
            _sectionLabel('Full Name'),
            const SizedBox(height: 10),
            CustomTextField(
              controller: _patientFirstNameCtrl,
              label: 'First Name',
              icon: Icons.person_rounded,
              validator: (v) =>
                  (v == null || v.isEmpty) ? 'First name is required' : null,
            ),
            const SizedBox(height: 14),
            CustomTextField(
              controller: _patientLastNameCtrl,
              label: 'Last Name',
              icon: Icons.person_rounded,
              validator: (v) =>
                  (v == null || v.isEmpty) ? 'Last name is required' : null,
            ),
            const SizedBox(height: 14),
            _optionalLabel(
              child: CustomTextField(
                controller: _patientOtherNameCtrl,
                label: 'Other Name',
                icon: Icons.person_outline_rounded,
              ),
            ),
            const SizedBox(height: 20),

            // ── Date of birth ──────────────────────────────────────────────
            _sectionLabel('Date of Birth'),
            const SizedBox(height: 10),
            _buildDobPicker(),
            const SizedBox(height: 20),

            // ── Contact ────────────────────────────────────────────────────
            _sectionLabel('Contact & Location'),
            const SizedBox(height: 10),
            CustomTextField(
              controller: _patientPhoneCtrl,
              label: 'Phone Number',
              icon: Icons.phone_rounded,
              keyboardType: TextInputType.phone,
              validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 14),
            CustomTextField(
              controller: _patientLocationCtrl,
              label: 'Your Location (e.g. Tamale, Northern Region)',
              icon: Icons.location_on_rounded,
              validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 20),

            // ── NHIS ───────────────────────────────────────────────────────
            _sectionLabel('Health Insurance'),
            const SizedBox(height: 10),
            _optionalLabel(
              child: CustomTextField(
                controller: _patientNhisCtrl,
                label: 'NHIS Number (8 digits)',
                icon: Icons.health_and_safety_rounded,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(8),
                ],
                validator: _validateNhis,
              ),
            ),
            const SizedBox(height: 20),

            // ── Account ────────────────────────────────────────────────────
            _sectionLabel('Account'),
            const SizedBox(height: 10),
            CustomTextField(
              controller: _patientEmailCtrl,
              label: 'Email Address',
              icon: Icons.email_rounded,
              keyboardType: TextInputType.emailAddress,
              validator: (v) {
                if (v == null || v.isEmpty) return 'Required';
                if (!v.contains('@')) return 'Invalid email';
                return null;
              },
            ),
            const SizedBox(height: 14),
            CustomTextField(
              controller: _patientPasswordCtrl,
              label: 'Password',
              icon: Icons.lock_rounded,
              obscureText: _patientObscure,
              suffixIcon: IconButton(
                icon: Icon(
                    _patientObscure ? Icons.visibility : Icons.visibility_off,
                    color: Colors.grey),
                onPressed: () =>
                    setState(() => _patientObscure = !_patientObscure),
              ),
              validator: _validatePassword,
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Text(
                'Min 8 characters, with letters, numbers & a symbol',
                style: GoogleFonts.poppins(color: Colors.white38, fontSize: 11),
              ),
            ),
            const SizedBox(height: 14),
            CustomTextField(
              controller: _patientConfirmCtrl,
              label: 'Confirm Password',
              icon: Icons.lock_outline_rounded,
              obscureText: _patientConfirmObscure,
              suffixIcon: IconButton(
                icon: Icon(
                    _patientConfirmObscure
                        ? Icons.visibility
                        : Icons.visibility_off,
                    color: Colors.grey),
                onPressed: () => setState(
                    () => _patientConfirmObscure = !_patientConfirmObscure),
              ),
              validator: (v) => v != _patientPasswordCtrl.text
                  ? 'Passwords do not match'
                  : null,
            ),
            const SizedBox(height: 28),
            CustomButton(
              text: 'CREATE PATIENT ACCOUNT',
              isLoading: authService.isLoading,
              onPressed: _registerPatient,
              backgroundColor: const Color(0xFF1B7A4A),
            ),
            const SizedBox(height: 16),
            Center(
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Already have an account? Login',
                    style: GoogleFonts.poppins(
                        color: const Color(0xFF00D2D2), fontSize: 13)),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  // ── Nurse form ─────────────────────────────────────────────────────────────
  Widget _buildNurseForm(AuthService authService) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _nurseFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            Text('Register as Nurse',
                style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('Answer questions and help patients',
                style:
                    GoogleFonts.poppins(color: Colors.white54, fontSize: 13)),
            const SizedBox(height: 24),

            // ── Name fields ────────────────────────────────────────────────
            _sectionLabel('Full Name'),
            const SizedBox(height: 10),
            CustomTextField(
              controller: _nurseFirstNameCtrl,
              label: 'First Name',
              icon: Icons.person_rounded,
              validator: (v) =>
                  (v == null || v.isEmpty) ? 'First name is required' : null,
            ),
            const SizedBox(height: 14),
            CustomTextField(
              controller: _nurseLastNameCtrl,
              label: 'Last Name',
              icon: Icons.person_rounded,
              validator: (v) =>
                  (v == null || v.isEmpty) ? 'Last name is required' : null,
            ),
            const SizedBox(height: 14),
            _optionalLabel(
              child: CustomTextField(
                controller: _nurseOtherNameCtrl,
                label: 'Other Name',
                icon: Icons.person_outline_rounded,
              ),
            ),
            const SizedBox(height: 20),

            // ── Contact ────────────────────────────────────────────────────
            _sectionLabel('Contact'),
            const SizedBox(height: 10),
            CustomTextField(
              controller: _nurseEmailCtrl,
              label: 'Email Address',
              icon: Icons.email_rounded,
              keyboardType: TextInputType.emailAddress,
              validator: (v) {
                if (v == null || v.isEmpty) return 'Required';
                if (!v.contains('@')) return 'Invalid email';
                return null;
              },
            ),
            const SizedBox(height: 14),
            CustomTextField(
              controller: _nursePhoneCtrl,
              label: 'Phone Number',
              icon: Icons.phone_rounded,
              keyboardType: TextInputType.phone,
              validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 20),

            // ── Credentials ────────────────────────────────────────────────
            _sectionLabel('Professional Credentials'),
            const SizedBox(height: 10),
            _optionalLabel(
              child: CustomTextField(
                controller: _nurseLicenseCtrl,
                label: 'License Number',
                icon: Icons.badge_rounded,
              ),
            ),
            const SizedBox(height: 14),
            CustomTextField(
              controller: _nurseGhanaCardCtrl,
              label: 'Ghana Card Number',
              icon: Icons.credit_card_rounded,
              keyboardType: TextInputType.number,
              inputFormatters: [GhanaCardInputFormatter()],
              validator: _validateGhanaCard,
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Text(
                'Format: GHA-000000000-0',
                style: GoogleFonts.poppins(color: Colors.white38, fontSize: 11),
              ),
            ),
            const SizedBox(height: 20),

            // ── Account ────────────────────────────────────────────────────
            _sectionLabel('Account'),
            const SizedBox(height: 10),
            CustomTextField(
              controller: _nursePasswordCtrl,
              label: 'Password',
              icon: Icons.lock_rounded,
              obscureText: _nurseObscure,
              suffixIcon: IconButton(
                icon: Icon(
                    _nurseObscure ? Icons.visibility : Icons.visibility_off,
                    color: Colors.grey),
                onPressed: () => setState(() => _nurseObscure = !_nurseObscure),
              ),
              validator: _validatePassword,
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Text(
                'Min 8 characters, with letters, numbers & a symbol',
                style: GoogleFonts.poppins(color: Colors.white38, fontSize: 11),
              ),
            ),
            const SizedBox(height: 14),
            CustomTextField(
              controller: _nurseConfirmCtrl,
              label: 'Confirm Password',
              icon: Icons.lock_outline_rounded,
              obscureText: _nurseConfirmObscure,
              suffixIcon: IconButton(
                icon: Icon(
                    _nurseConfirmObscure
                        ? Icons.visibility
                        : Icons.visibility_off,
                    color: Colors.grey),
                onPressed: () => setState(
                    () => _nurseConfirmObscure = !_nurseConfirmObscure),
              ),
              validator: (v) => v != _nursePasswordCtrl.text
                  ? 'Passwords do not match'
                  : null,
            ),
            const SizedBox(height: 28),
            CustomButton(
              text: 'CREATE NURSE ACCOUNT',
              isLoading: authService.isLoading,
              onPressed: _registerNurse,
            ),
            const SizedBox(height: 16),
            Center(
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Already have an account? Login',
                    style: GoogleFonts.poppins(
                        color: const Color(0xFF00D2D2), fontSize: 13)),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  // ── DOB picker widget ──────────────────────────────────────────────────────
  Widget _buildDobPicker() {
    final hasDob = _patientDob != null;
    final age = hasDob ? _calcAge(_patientDob!) : null;
    return GestureDetector(
      onTap: _pickDob,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: hasDob
                ? const Color(0xFF00D2D2).withValues(alpha: 0.6)
                : Colors.white.withValues(alpha: 0.15),
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.cake_rounded,
              color: hasDob ? const Color(0xFF00D2D2) : Colors.white38,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: hasDob
                  ? RichText(
                      text: TextSpan(children: [
                        TextSpan(
                          text:
                              '${_patientDob!.day.toString().padLeft(2, '0')} / '
                              '${_patientDob!.month.toString().padLeft(2, '0')} / '
                              '${_patientDob!.year}',
                          style: GoogleFonts.poppins(
                              color: Colors.white, fontSize: 14),
                        ),
                        TextSpan(
                          text: '   •   Age $age',
                          style: GoogleFonts.poppins(
                              color: const Color(0xFF00D2D2),
                              fontSize: 13,
                              fontWeight: FontWeight.w600),
                        ),
                      ]),
                    )
                  : Text('Select Date of Birth',
                      style: GoogleFonts.poppins(
                          color: Colors.white38, fontSize: 14)),
            ),
            Icon(Icons.calendar_today_rounded,
                color: hasDob ? const Color(0xFF00D2D2) : Colors.white24,
                size: 18),
          ],
        ),
      ),
    );
  }

  // ── Section label ──────────────────────────────────────────────────────────
  Widget _sectionLabel(String text) {
    return Text(
      text.toUpperCase(),
      style: GoogleFonts.poppins(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: const Color(0xFF00D2D2).withValues(alpha: 0.7),
        letterSpacing: 1.4,
      ),
    );
  }

  // ── Optional field wrapper ─────────────────────────────────────────────────
  Widget _optionalLabel({required Widget child}) {
    return Stack(
      children: [
        child,
        Positioned(
          top: 0,
          right: 0,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: const BorderRadius.only(
                topRight: Radius.circular(12),
                bottomLeft: Radius.circular(8),
              ),
            ),
            child: Text('optional',
                style: GoogleFonts.poppins(
                    fontSize: 9,
                    color: Colors.white38,
                    fontWeight: FontWeight.w500)),
          ),
        ),
      ],
    );
  }
}
