// lib/screens/splash_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/firebase_service.dart';
import 'login_screen.dart';
import 'email_verification_screen.dart';
import 'dashboard_screen.dart';
import 'patient/patient_dashboard.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _navigateToNext();
  }

  Future<void> _navigateToNext() async {
    await Future.delayed(const Duration(seconds: 3));
    if (!mounted) return;

    final authService = Provider.of<AuthService>(context, listen: false);

    // Not logged in → go to login
    if (authService.user == null) {
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => const LoginScreen()));
      return;
    }

    // Reload to get fresh emailVerified status
    await authService.checkEmailVerified();
    if (!mounted) return;

    // Email not verified → send to verification screen
    if (!authService.isEmailVerified) {
      Navigator.pushReplacement(context,
          MaterialPageRoute(builder: (_) => const EmailVerificationScreen()));
      return;
    }

    // Logged in → get role DIRECTLY from Firestore (don't rely on cached value)
    final uid = authService.user!.uid;
    final role = await FirebaseService.getUserRole(uid);

    if (!mounted) return;

    if (role == 'patient') {
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => const PatientDashboard()));
    } else {
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => const DashboardScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1E88E5), Color(0xFF0D47A1)],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 20,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: const Icon(Icons.medical_services,
                    size: 80, color: Color(0xFF0D47A1)),
              ).animate().scale(duration: 1000.ms).then().shake(),
              const SizedBox(height: 30),
              Text('MaWoHo NURSE',
                  style: GoogleFonts.poppins(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: 2,
                  )).animate().fadeIn(duration: 800.ms).slideY(),
              const SizedBox(height: 10),
              Text('Health Advice for Ghana',
                      style: GoogleFonts.poppins(
                          fontSize: 16, color: Colors.white70))
                  .animate()
                  .fadeIn(delay: 300.ms),
              const SizedBox(height: 50),
              const CircularProgressIndicator(color: Colors.white)
                  .animate()
                  .fadeIn(delay: 600.ms),
            ],
          ),
        ),
      ),
    );
  }
}
