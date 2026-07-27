import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:fluttertoast/fluttertoast.dart';
import '../services/auth_service.dart';

class _C {
  static const bgDeep = Color(0xFF060E1C);
  static const bgCard = Color(0xFF0C1829);
  static const bgCard2 = Color(0xFF0F1E36);
  static const cyan = Color(0xFF00D2D2);
  static const cyanDim = Color(0x2600D2D2);
  static const cyanText = Color(0xFF7FFAFA);
  static const border = Color(0x1AFFFFFF);
  static const borderCyan = Color(0x4D00D2D2);
  static const muted = Color(0x80FFFFFF);
  static const muted2 = Color(0x40FFFFFF);
  static const red = Color(0xFFFF6B6B);
  static const green = Color(0xFF00E0A0);
  static const greenDim = Color(0x2600E0A0);

  static const gradBtn = LinearGradient(
    colors: [Color(0xFF0088BB), Color(0xFF00D2D2), Color(0xFF00E5AA)],
    stops: [0.0, 0.55, 1.0],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );
}

TextStyle _p({
  double size = 14,
  FontWeight weight = FontWeight.w400,
  Color color = Colors.white,
  double spacing = 0,
  double? height,
}) =>
    GoogleFonts.poppins(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: spacing,
      height: height,
    );

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});
  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _sent = false;
  String? _inlineError;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _handleResetPassword() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _inlineError = null);

    final authService = Provider.of<AuthService>(context, listen: false);
    final success = await authService.forgotPassword(
      email: _emailController.text.trim(),
    );

    if (!mounted) return;

    if (success) {
      setState(() => _sent = true);
    } else {
      setState(() => _inlineError = authService.errorMessage);
      Fluttertoast.showToast(
        msg: authService.errorMessage ?? 'Something went wrong.',
        backgroundColor: _C.red,
        textColor: Colors.white,
        timeInSecForIosWeb: 4,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);

    return Scaffold(
      backgroundColor: _C.bgDeep,
      body: Stack(
        children: [
          Positioned(
            top: -120,
            left: -80,
            child: Container(
              width: 380,
              height: 380,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  const Color(0xFF00A0BE).withValues(alpha: 0.13),
                  Colors.transparent,
                ]),
              ),
            ),
          ),
          Positioned(
            bottom: -60,
            right: -60,
            child: Container(
              width: 280,
              height: 280,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  const Color(0xFF0064DC).withValues(alpha: 0.09),
                  Colors.transparent,
                ]),
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: _C.bgCard,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _C.border),
                      ),
                      child: const Icon(Icons.arrow_back_rounded,
                          color: Colors.white, size: 20),
                    ),
                  ).animate().fadeIn().slideX(begin: -0.2),
                  const SizedBox(height: 32),
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF004466), Color(0xFF007B8A)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _C.borderCyan),
                      boxShadow: [
                        BoxShadow(
                          color: _C.cyan.withValues(alpha: 0.18),
                          blurRadius: 20,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.lock_reset_rounded,
                        color: _C.cyan, size: 34),
                  )
                      .animate()
                      .fadeIn(delay: 100.ms)
                      .scale(begin: const Offset(0.85, 0.85)),
                  const SizedBox(height: 20),
                  Text('Reset Password',
                          style: _p(size: 30, weight: FontWeight.w700))
                      .animate()
                      .fadeIn(delay: 150.ms)
                      .slideX(begin: -0.05),
                  const SizedBox(height: 6),
                  Text(
                    _sent
                        ? 'Check your inbox for the reset link.'
                        : 'Enter your registered email address\nand we\'ll send you a reset link.',
                    style: _p(size: 14, color: _C.muted, height: 1.5),
                  ).animate().fadeIn(delay: 200.ms),
                  const SizedBox(height: 36),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 400),
                    child: _sent
                        ? const _SuccessCard()
                        : _FormCard(
                            formKey: _formKey,
                            emailController: _emailController,
                            isLoading: authService.isLoading,
                            onSubmit: _handleResetPassword,
                            inlineError: _inlineError,
                          ),
                  ),
                  const SizedBox(height: 28),
                  Center(
                    child: GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.arrow_back_rounded,
                              size: 14, color: _C.cyanText),
                          const SizedBox(width: 6),
                          Text('Back to Sign In',
                              style: _p(
                                  size: 14,
                                  weight: FontWeight.w600,
                                  color: _C.cyanText)),
                        ],
                      ),
                    ),
                  ).animate().fadeIn(delay: 550.ms),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FormCard extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController emailController;
  final bool isLoading;
  final VoidCallback onSubmit;
  final String? inlineError;

  const _FormCard({
    required this.formKey,
    required this.emailController,
    required this.isLoading,
    required this.onSubmit,
    this.inlineError,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('form'),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _C.bgCard,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _C.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Info notice
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _C.cyanDim,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _C.borderCyan.withValues(alpha: 0.5)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded,
                      color: _C.cyanText, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Enter the email you used to register your account.',
                      style: _p(size: 12, color: _C.cyanText, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text('EMAIL',
                style: _p(
                    size: 11,
                    weight: FontWeight.w600,
                    color: _C.muted,
                    spacing: 1.2)),
            const SizedBox(height: 8),
            TextFormField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              style: _p(size: 14),
              cursorColor: _C.cyan,
              validator: (v) {
                if (v == null || v.isEmpty) return 'Please enter your email';
                if (!v.contains('@') || !v.contains('.')) {
                  return 'Enter a valid email';
                }
                return null;
              },
              decoration: InputDecoration(
                hintText: 'your@email.com',
                hintStyle: _p(size: 13, color: _C.muted2),
                prefixIcon:
                    const Icon(Icons.email_outlined, color: _C.muted, size: 19),
                filled: true,
                fillColor: _C.bgCard2,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: _C.border)),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: _C.border)),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide:
                        const BorderSide(color: _C.borderCyan, width: 1.5)),
                errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: _C.red)),
                focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: _C.red, width: 1.5)),
                errorStyle: _p(size: 11, color: _C.red),
              ),
            ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.1),
            const SizedBox(height: 24),

            // Inline error banner
            if (inlineError != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: _C.red.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _C.red.withValues(alpha: 0.35)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.error_outline_rounded,
                        color: _C.red, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(inlineError!,
                          style: _p(size: 12.5, color: _C.red, height: 1.4)),
                    ),
                  ],
                ),
              ).animate().fadeIn().slideY(begin: -0.1),
            ],

            // Send button
            GestureDetector(
              onTap: isLoading ? null : onSubmit,
              child: Container(
                width: double.infinity,
                height: 52,
                decoration: BoxDecoration(
                  gradient: _C.gradBtn,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: _C.cyan.withValues(alpha: 0.20),
                      blurRadius: 16,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            color: Color(0xFF003344), strokeWidth: 2.5),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.send_rounded,
                              color: Color(0xFF003344), size: 18),
                          const SizedBox(width: 8),
                          Text('SEND RESET LINK',
                              style: _p(
                                  size: 14,
                                  weight: FontWeight.w700,
                                  color: const Color(0xFF003344),
                                  spacing: 0.4)),
                        ],
                      ),
              ),
            ).animate().fadeIn(delay: 400.ms),
          ],
        ),
      ),
    ).animate().fadeIn(delay: 250.ms).slideY(begin: 0.08);
  }
}

class _SuccessCard extends StatelessWidget {
  const _SuccessCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('success'),
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: _C.bgCard,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _C.green.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: _C.greenDim,
              shape: BoxShape.circle,
              border: Border.all(color: _C.green.withValues(alpha: 0.3)),
            ),
            child: const Icon(Icons.mark_email_read_rounded,
                color: _C.green, size: 30),
          ).animate().scale(begin: const Offset(0.5, 0.5)).fadeIn(),
          const SizedBox(height: 16),
          Text('Email Sent!',
                  style: _p(size: 20, weight: FontWeight.w700, color: _C.green))
              .animate()
              .fadeIn(delay: 150.ms),
          const SizedBox(height: 8),
          Text(
            'If your email is registered, you\'ll receive\na password reset link shortly.\n\nCheck your spam folder too.',
            style: _p(size: 13, color: _C.muted, height: 1.6),
            textAlign: TextAlign.center,
          ).animate().fadeIn(delay: 200.ms),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _C.cyanDim,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _C.borderCyan.withValues(alpha: 0.4)),
            ),
            child: Row(
              children: [
                const Icon(Icons.tips_and_updates_rounded,
                    color: _C.cyanText, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Didn\'t receive it? Wait a minute then tap "Back to Sign In" and try again.',
                    style: _p(size: 11.5, color: _C.cyanText, height: 1.4),
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(delay: 300.ms),
        ],
      ),
    ).animate().fadeIn().scale(begin: const Offset(0.97, 0.97));
  }
}
