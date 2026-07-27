// lib/screens/email_verification_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/firebase_service.dart';
import 'dashboard_screen.dart';
import 'patient/patient_dashboard.dart';

class EmailVerificationScreen extends StatefulWidget {
  const EmailVerificationScreen({super.key});

  @override
  State<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  Timer? _timer;
  bool _resendCooldown = false;
  int _cooldownSeconds = 0;
  Timer? _cooldownTimer;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    // Send verification email as soon as this screen opens
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _sendVerification(silent: true);
    });
    // Poll every 4 seconds
    _timer =
        Timer.periodic(const Duration(seconds: 4), (_) => _checkVerified());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _cooldownTimer?.cancel();
    super.dispose();
  }

  Future<void> _sendVerification({bool silent = false}) async {
    final auth = Provider.of<AuthService>(context, listen: false);
    await auth.sendVerificationEmail();
    if (!silent && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Verification email sent!'),
          backgroundColor: Colors.green,
        ),
      );
    }
    _startCooldown();
  }

  void _startCooldown() {
    setState(() {
      _resendCooldown = true;
      _cooldownSeconds = 60;
    });
    _cooldownTimer?.cancel();
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _cooldownSeconds--);
      if (_cooldownSeconds <= 0) {
        t.cancel();
        setState(() => _resendCooldown = false);
      }
    });
  }

  Future<void> _checkVerified() async {
    if (_checking || !mounted) return;
    _checking = true;
    final auth = Provider.of<AuthService>(context, listen: false);
    final verified = await auth.checkEmailVerified();
    _checking = false;
    if (!mounted) return;
    if (verified) {
      _timer?.cancel();
      // Route by role
      final uid = auth.user!.uid;
      final role = await FirebaseService.getUserRole(uid);
      if (!mounted) return;
      if (role == 'patient') {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const PatientDashboard()),
          (route) => false,
        );
      } else {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const DashboardScreen()),
          (route) => false,
        );
      }
    }
  }

  Future<void> _logout() async {
    final auth = Provider.of<AuthService>(context, listen: false);
    await auth.logout();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (r) => false);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final email = auth.user?.email ?? '';

    return Scaffold(
      backgroundColor: const Color(0xFF060E1C),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          child: Column(
            children: [
              const Spacer(),

              // Icon
              Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF00D2D2), Color(0xFF0D47A1)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF00D2D2).withValues(alpha: 0.3),
                      blurRadius: 24,
                      spreadRadius: 4,
                    ),
                  ],
                ),
                child: const Icon(Icons.mark_email_unread_rounded,
                    size: 54, color: Colors.white),
              ),
              const SizedBox(height: 32),

              // Title
              Text(
                'Verify Your Email',
                style: GoogleFonts.poppins(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 14),

              // Body text
              Text(
                'We sent a verification link to',
                style: GoogleFonts.poppins(fontSize: 15, color: Colors.white60),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                email,
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF00D2D2),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                'Open your email app and tap the link to activate your account. This screen will automatically continue once verified.',
                style: GoogleFonts.poppins(
                    fontSize: 13, color: Colors.white38, height: 1.6),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 36),

              // Polling indicator
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFF00D2D2),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Waiting for verification…',
                    style: GoogleFonts.poppins(
                        fontSize: 13, color: Colors.white38),
                  ),
                ],
              ),
              const SizedBox(height: 36),

              // Resend button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _resendCooldown
                        ? Colors.white12
                        : const Color(0xFF00D2D2),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  onPressed: _resendCooldown ? null : () => _sendVerification(),
                  icon: const Icon(Icons.send_rounded, size: 18),
                  label: Text(
                    _resendCooldown
                        ? 'Resend in ${_cooldownSeconds}s'
                        : 'Resend Verification Email',
                    style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Manual check button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white70,
                    side: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _checkVerified,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(
                    'I\'ve Verified — Check Now',
                    style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w500, fontSize: 14),
                  ),
                ),
              ),
              const Spacer(),

              // Sign out link
              TextButton(
                onPressed: _logout,
                child: Text(
                  'Use a different account? Sign out',
                  style:
                      GoogleFonts.poppins(color: Colors.white38, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
