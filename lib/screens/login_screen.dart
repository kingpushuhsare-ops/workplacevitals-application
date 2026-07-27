// lib/screens/login_screen.dart
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:fluttertoast/fluttertoast.dart';
import '../services/auth_service.dart';
import '../services/firebase_service.dart';
import 'register_screen.dart';
import 'forgot_password_screen.dart';
import 'dashboard_screen.dart';
import 'patient/patient_dashboard.dart';
import 'email_verification_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _errorMessage;

  late AnimationController _logoController;
  late AnimationController _pulseController;
  late AnimationController _contentController;
  late AnimationController _orbController;
  late Animation<double> _logoScale;
  late Animation<double> _logoRotate;
  late Animation<double> _logoBadgeScale;
  late Animation<double> _pulseScale;
  late Animation<double> _pulseOpacity;
  late Animation<double> _titleFade;
  late Animation<Offset> _titleSlide;
  late Animation<double> _cardFade;
  late Animation<Offset> _cardSlide;
  late Animation<double> _footerFade;
  late Animation<double> _orbFloat;

  @override
  void initState() {
    super.initState();
    _logoController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1000));
    _logoScale = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(
        parent: _logoController,
        curve: const Interval(0.0, 0.7, curve: Curves.elasticOut)));
    _logoRotate = Tween<double>(begin: -0.3, end: 0.0).animate(CurvedAnimation(
        parent: _logoController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut)));
    _logoBadgeScale = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
            parent: _logoController,
            curve: const Interval(0.5, 1.0, curve: Curves.elasticOut)));
    _pulseController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2200))
      ..repeat();
    _pulseScale = Tween<double>(begin: 1.0, end: 2.2).animate(
        CurvedAnimation(parent: _pulseController, curve: Curves.easeOut));
    _pulseOpacity = Tween<double>(begin: 0.5, end: 0.0).animate(
        CurvedAnimation(parent: _pulseController, curve: Curves.easeOut));
    _contentController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200));
    _titleFade = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(
        parent: _contentController,
        curve: const Interval(0.0, 0.5, curve: Curves.easeOut)));
    _titleSlide = Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero)
        .animate(CurvedAnimation(
            parent: _contentController,
            curve: const Interval(0.0, 0.5, curve: Curves.easeOut)));
    _cardFade = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(
        parent: _contentController,
        curve: const Interval(0.3, 0.8, curve: Curves.easeOut)));
    _cardSlide = Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero)
        .animate(CurvedAnimation(
            parent: _contentController,
            curve: const Interval(0.3, 0.8, curve: Curves.easeOut)));
    _footerFade = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(
        parent: _contentController,
        curve: const Interval(0.65, 1.0, curve: Curves.easeOut)));
    _orbController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 3500))
      ..repeat(reverse: true);
    _orbFloat = Tween<double>(begin: -18.0, end: 18.0).animate(
        CurvedAnimation(parent: _orbController, curve: Curves.easeInOut));
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) _logoController.forward();
    });
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) _contentController.forward();
    });
    _emailController.addListener(_clearError);
    _passwordController.addListener(_clearError);
  }

  void _clearError() {
    if (_errorMessage != null) setState(() => _errorMessage = null);
  }

  @override
  void dispose() {
    _logoController.dispose();
    _pulseController.dispose();
    _contentController.dispose();
    _orbController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final authService = Provider.of<AuthService>(context, listen: false);
    final result = await authService.login(
      email: _emailController.text.trim(),
      password: _passwordController.text.trim(),
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result == 'unverified') {
      // Logged in but email not verified — block access, send to verify screen
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const EmailVerificationScreen()),
      );
      return;
    }

    if (result == 'success') {
      Fluttertoast.showToast(msg: 'Login successful!');

      final uid = authService.user!.uid;
      final role = await FirebaseService.getUserRole(uid);

      if (!mounted) return;

      if (role == 'patient') {
        Navigator.pushReplacement(context,
            MaterialPageRoute(builder: (_) => const PatientDashboard()));
      } else {
        Navigator.pushReplacement(context,
            MaterialPageRoute(builder: (_) => const DashboardScreen()));
      }
    } else {
      setState(() {
        _errorMessage =
            authService.errorMessage ?? 'Incorrect username or password.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Scaffold(
      backgroundColor: const Color(0xFF060B1A),
      body: Stack(
        children: [
          // ── TOP OVAL / CURVED SHAPE ──────────────────────────────────────
          CustomPaint(
            size: Size(size.width, size.height),
            painter: _TopOvalPainter(),
          ),
          // ── FLOATING ORBS ────────────────────────────────────────────────
          AnimatedBuilder(
            animation: _orbFloat,
            builder: (context, _) {
              return Stack(children: [
                Positioned(
                    top: 80 + _orbFloat.value,
                    right: -40,
                    child: _buildOrb(220, const Color(0xFF0D47A1), 0.18)),
                Positioned(
                    top: 300 - _orbFloat.value * 0.6,
                    left: -60,
                    child: _buildOrb(180, const Color(0xFF006064), 0.15)),
                Positioned(
                    bottom: 100 + _orbFloat.value * 0.4,
                    right: 20,
                    child: _buildOrb(140, const Color(0xFF1565C0), 0.12)),
              ]);
            },
          ),
          // ── GRID ─────────────────────────────────────────────────────────
          CustomPaint(
            size: Size(size.width, size.height),
            painter: _GridPainter(),
          ),
          // ── CONTENT ──────────────────────────────────────────────────────
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                children: [
                  const SizedBox(height: 52),
                  AnimatedBuilder(
                    animation: _logoController,
                    builder: (context, _) {
                      return Transform.rotate(
                        angle: _logoRotate.value,
                        child: Transform.scale(
                          scale: _logoScale.value,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              AnimatedBuilder(
                                animation: _pulseController,
                                builder: (context, _) => Transform.scale(
                                  scale: _pulseScale.value,
                                  child: Container(
                                    width: 80,
                                    height: 80,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: const Color(0xFF2979FF)
                                            .withValues(alpha: _pulseOpacity.value),
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Container(
                                width: 80,
                                height: 80,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Color(0xFF1565C0),
                                      Color(0xFF0097A7)
                                    ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFF2979FF)
                                          .withValues(alpha: 0.45),
                                      blurRadius: 28,
                                      offset: const Offset(0, 10),
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: CustomPaint(
                                    size: const Size(40, 40),
                                    painter: _HeartbeatLogoPainter(),
                                  ),
                                ),
                              ),
                              Positioned(
                                bottom: 2,
                                right: 2,
                                child: Transform.scale(
                                  scale: _logoBadgeScale.value,
                                  child: Container(
                                    width: 22,
                                    height: 22,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF00E5FF),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                          color: const Color(0xFF060B1A),
                                          width: 2),
                                    ),
                                    child: const Icon(Icons.add,
                                        color: Color(0xFF060B1A), size: 12),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 28),
                  FadeTransition(
                    opacity: _titleFade,
                    child: SlideTransition(
                      position: _titleSlide,
                      child: Column(
                        children: [
                          RichText(
                            textAlign: TextAlign.center,
                            text: TextSpan(children: [
                              TextSpan(
                                text: 'MaWoHo ',
                                style: GoogleFonts.dmSerifDisplay(
                                    fontSize: 34,
                                    color: Colors.white,
                                    letterSpacing: -0.5),
                              ),
                              TextSpan(
                                text: 'Nurse',
                                style: GoogleFonts.dmSerifDisplay(
                                  fontSize: 34,
                                  foreground: Paint()
                                    ..shader = const LinearGradient(
                                      colors: [
                                        Color(0xFF2979FF),
                                        Color(0xFF00E5FF)
                                      ],
                                    ).createShader(
                                        const Rect.fromLTWH(0, 0, 200, 40)),
                                  letterSpacing: -0.5,
                                ),
                              ),
                            ]),
                          ),
                          const SizedBox(height: 8),
                          Text('Health advice for Ghana',
                              style: GoogleFonts.dmSans(
                                  fontSize: 13,
                                  color: Colors.white.withValues(alpha: 0.4),
                                  letterSpacing: 0.8)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 36),
                  FadeTransition(
                    opacity: _cardFade,
                    child: SlideTransition(
                      position: _cardSlide,
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0D1428),
                          borderRadius: BorderRadius.circular(28),
                          border:
                              Border.all(color: Colors.white.withValues(alpha: 0.06)),
                          boxShadow: [
                            BoxShadow(
                                color: Colors.black.withValues(alpha: 0.5),
                                blurRadius: 50,
                                offset: const Offset(0, 20)),
                          ],
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Sign in',
                                  style: GoogleFonts.dmSerifDisplay(
                                      fontSize: 24, color: Colors.white)),
                              const SizedBox(height: 4),
                              Text('Patient or nurse — same login.',
                                  style: GoogleFonts.dmSans(
                                      fontSize: 13,
                                      color: Colors.white.withValues(alpha: 0.35))),
                              const SizedBox(height: 24),
                              _buildLabel('Email'),
                              const SizedBox(height: 8),
                              _buildTextField(
                                controller: _emailController,
                                hint: 'your@email.com',
                                icon: Icons.alternate_email_rounded,
                                keyboardType: TextInputType.emailAddress,
                                validator: (v) {
                                  if (v == null || v.isEmpty) {
                                    return 'Enter your email';
                                  }
                                  if (!v.contains('@')) return 'Invalid email';
                                  return null;
                                },
                              ),
                              const SizedBox(height: 20),
                              _buildLabel('Password'),
                              const SizedBox(height: 8),
                              _buildTextField(
                                controller: _passwordController,
                                hint: '••••••••',
                                icon: Icons.lock_outline_rounded,
                                obscureText: _obscurePassword,
                                suffixIcon: GestureDetector(
                                  onTap: () => setState(() =>
                                      _obscurePassword = !_obscurePassword),
                                  child: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_off_rounded
                                        : Icons.visibility_rounded,
                                    color: Colors.white30,
                                    size: 19,
                                  ),
                                ),
                                validator: (v) {
                                  if (v == null || v.isEmpty) {
                                    return 'Enter your password';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 12),
                              Align(
                                alignment: Alignment.centerRight,
                                child: GestureDetector(
                                  onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (_) =>
                                              const ForgotPasswordScreen())),
                                  child: Text('Forgot password?',
                                      style: GoogleFonts.dmSans(
                                          fontSize: 13,
                                          color: const Color(0xFF2979FF),
                                          fontWeight: FontWeight.w600)),
                                ),
                              ),
                              const SizedBox(height: 26),
                              AnimatedSize(
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeInOut,
                                child: _errorMessage != null
                                    ? _buildErrorBanner(_errorMessage!)
                                    : const SizedBox.shrink(),
                              ),
                              if (_errorMessage != null)
                                const SizedBox(height: 16),
                              _AnimatedLoginButton(
                                  isLoading: _isLoading,
                                  onPressed: _handleLogin),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  FadeTransition(
                    opacity: _footerFade,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('New here? ',
                            style: GoogleFonts.dmSans(
                                fontSize: 14,
                                color: Colors.white.withValues(alpha: 0.4))),
                        GestureDetector(
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const RegisterScreen())),
                          child: Text('Create account →',
                              style: GoogleFonts.dmSans(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF00E5FF))),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrb(double size, Color color, double opacity) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
            colors: [color.withValues(alpha: opacity), Colors.transparent]),
      ),
    );
  }

  Widget _buildErrorBanner(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFF1744).withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFF1744).withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded,
              color: Color(0xFFFF6B6B), size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: GoogleFonts.dmSans(
                fontSize: 13,
                color: const Color(0xFFFF8A80),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(text.toUpperCase(),
        style: GoogleFonts.dmSans(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Colors.white.withValues(alpha: 0.4),
            letterSpacing: 1.2));
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool obscureText = false,
    TextInputType? keyboardType,
    Widget? suffixIcon,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      style: GoogleFonts.dmSans(color: Colors.white, fontSize: 15),
      validator: validator,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.dmSans(
            color: Colors.white.withValues(alpha: 0.18), fontSize: 15),
        prefixIcon: Padding(
          padding: const EdgeInsets.only(left: 14, right: 10),
          child: Icon(icon, color: Colors.white24, size: 19),
        ),
        prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
        suffixIcon: suffixIcon != null
            ? Padding(
                padding: const EdgeInsets.only(right: 14), child: suffixIcon)
            : null,
        suffixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.05),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF2979FF), width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
    );
  }
}

// ── ANIMATED LOGIN BUTTON ────────────────────────────────────────────────────

class _AnimatedLoginButton extends StatefulWidget {
  final bool isLoading;
  final VoidCallback onPressed;
  const _AnimatedLoginButton(
      {required this.isLoading, required this.onPressed});
  @override
  State<_AnimatedLoginButton> createState() => _AnimatedLoginButtonState();
}

class _AnimatedLoginButtonState extends State<_AnimatedLoginButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _shimmerController;
  late Animation<double> _shimmerAnim;

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1800))
      ..repeat();
    _shimmerAnim = Tween<double>(begin: -1.0, end: 2.0).animate(
        CurvedAnimation(parent: _shimmerController, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _shimmerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.isLoading ? null : widget.onPressed,
      child: AnimatedBuilder(
        animation: _shimmerAnim,
        builder: (context, _) {
          return Container(
            width: double.infinity,
            height: 54,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: const LinearGradient(colors: [
                Color(0xFF1565C0),
                Color(0xFF2979FF),
                Color(0xFF0097A7)
              ]),
              boxShadow: [
                BoxShadow(
                    color: const Color(0xFF2979FF).withValues(alpha: 0.45),
                    blurRadius: 22,
                    offset: const Offset(0, 8)),
              ],
            ),
            child: Stack(
              children: [
                if (!widget.isLoading)
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: ShaderMask(
                        shaderCallback: (bounds) => LinearGradient(
                          begin: Alignment(_shimmerAnim.value - 0.3, 0),
                          end: Alignment(_shimmerAnim.value + 0.3, 0),
                          colors: [
                            Colors.transparent,
                            Colors.white.withValues(alpha: 0.15),
                            Colors.transparent
                          ],
                        ).createShader(bounds),
                        child: Container(color: Colors.white),
                      ),
                    ),
                  ),
                Center(
                  child: widget.isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2.5))
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('Sign In',
                                style: GoogleFonts.dmSans(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                    letterSpacing: 0.6)),
                            const SizedBox(width: 8),
                            const Icon(Icons.arrow_forward_rounded,
                                color: Colors.white, size: 18),
                          ],
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ── PAINTERS ────────────────────────────────────────────────────────────────

/// Large oval that hangs down from the top of the screen.
/// Uses your existing card color (0xFF0D1428) so it blends naturally.
class _TopOvalPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Outer glow ring — very subtle, uses your accent blue
    final glowPaint = Paint()
      ..color = const Color(0xFF1565C0).withValues(alpha: 0.18)
      ..style = PaintingStyle.fill;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width / 2, -size.height * 0.38),
        width: size.width * 1.6,
        height: size.height * 1.05,
      ),
      glowPaint,
    );

    // Inner filled oval — your card / surface color
    final fillPaint = Paint()
      ..color = const Color(0xFF0D1428).withValues(alpha: 0.72)
      ..style = PaintingStyle.fill;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width / 2, -size.height * 0.42),
        width: size.width * 1.45,
        height: size.height * 0.98,
      ),
      fillPaint,
    );

    // Thin accent border along the curved edge — your cyan accent
    final borderPaint = Paint()
      ..color = const Color(0xFF2979FF).withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width / 2, -size.height * 0.42),
        width: size.width * 1.45,
        height: size.height * 0.98,
      ),
      borderPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _HeartbeatLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final path = Path();
    final w = size.width;
    final h = size.height;
    final midY = h * 0.55;
    path.moveTo(0, midY);
    path.lineTo(w * 0.18, midY);
    path.lineTo(w * 0.28, midY * 0.75);
    path.lineTo(w * 0.36, midY * 1.35);
    path.lineTo(w * 0.44, midY * 0.1);
    path.lineTo(w * 0.52, midY * 1.55);
    path.lineTo(w * 0.60, midY * 0.75);
    path.lineTo(w * 0.68, midY);
    path.lineTo(w, midY);
    canvas.drawPath(path, paint);
    final crossPaint = Paint()
      ..color = const Color(0xFF00E5FF)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
        Offset(w * 0.82, h * 0.12), Offset(w * 0.82, h * 0.32), crossPaint);
    canvas.drawLine(
        Offset(w * 0.72, h * 0.22), Offset(w * 0.92, h * 0.22), crossPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.025)
      ..strokeWidth = 0.8;
    const spacing = 40.0;
    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
