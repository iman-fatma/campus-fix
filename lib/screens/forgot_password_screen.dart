import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../controllers/auth_controller.dart';
import '../services/auth_service.dart';
import '../widgets/widgets.dart';

class ForgotPasswordScreen extends StatefulWidget {
  /// Pre-filled from whatever the student already typed on the login screen.
  final String initialEmail;

  const ForgotPasswordScreen({super.key, this.initialEmail = ''});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;

  final AuthController _auth = Get.find<AuthController>();

  bool _sending = false;
  bool _sent = false;
  int _cooldown = 0;
  Timer? _cooldownTimer;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail.trim());
  }

  @override
  void dispose() {
    _emailController.dispose();
    _cooldownTimer?.cancel();
    super.dispose();
  }

  Future<void> _send() async {
    if (_sending || _cooldown > 0) return;
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    setState(() => _sending = true);
    final ok = await _auth.resetPassword(_emailController.text.trim());
    if (!mounted) return;

    setState(() {
      _sending = false;
      if (ok) _sent = true;
    });

    if (ok) _startCooldown();
  }

  void _startCooldown() {
    setState(() => _cooldown = 60);
    _cooldownTimer?.cancel();
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _cooldown--);
      if (_cooldown <= 0) t.cancel();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        backgroundColor: AppTheme.backgroundLight,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded,
              color: AppTheme.primaryNavy),
          onPressed: () => Get.back(),
        ),
        title: Text(
          'Reset Password',
          style: GoogleFonts.inter(
            color: AppTheme.primaryNavy,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: _sent ? _buildSentState() : _buildFormState(),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Step 1: enter email
  // ---------------------------------------------------------------------------
  Widget _buildFormState() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          Center(
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: const Color(0xFFE0F2FE),
                borderRadius: BorderRadius.circular(22),
              ),
              child: const Icon(
                Icons.lock_reset_rounded,
                size: 42,
                color: Color(0xFF0369A1),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Forgot your password?',
            style: GoogleFonts.inter(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppTheme.textDark,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Enter your university email and we'll send you a link to choose a new password.",
            style: GoogleFonts.inter(
              fontSize: 14,
              height: 1.4,
              color: AppTheme.textMuted,
            ),
          ),
          const SizedBox(height: 28),
          CustomTextField(
            label: 'University email',
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            hintText: 'student@${AuthService.uniDomain}',
            prefixIcon: Icons.mail_outline_rounded,
            validator: (value) {
              final v = (value ?? '').trim().toLowerCase();
              if (v.isEmpty) return 'Please enter your university email';
              if (!v.contains('@')) return 'Enter a valid email address';
              if (!v.endsWith('@${AuthService.uniDomain}')) {
                return 'Use your university email (@${AuthService.uniDomain})';
              }
              return null;
            },
          ),
          const SizedBox(height: 24),
          CustomButton(
            text: 'Send reset link',
            isLoading: _sending,
            onPressed: _send,
          ),
          const SizedBox(height: 16),
          Center(
            child: TextButton(
              onPressed: () => Get.back(),
              child: Text(
                'Back to login',
                style: GoogleFonts.inter(
                  color: AppTheme.primaryNavy,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Step 2: "check your inbox"
  // ---------------------------------------------------------------------------
  Widget _buildSentState() {
    final email = _emailController.text.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Center(
          child: Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: const Color(0xFFDCFCE7),
              borderRadius: BorderRadius.circular(22),
            ),
            child: const Icon(
              Icons.mark_email_read_outlined,
              size: 42,
              color: Color(0xFF15803D),
            ),
          ),
        ),
        const SizedBox(height: 24),
        Center(
          child: Text(
            'Check your inbox',
            style: GoogleFonts.inter(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppTheme.textDark,
              letterSpacing: -0.5,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: Text(
            "If an account exists for",
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(fontSize: 14, color: AppTheme.textMuted),
          ),
        ),
        const SizedBox(height: 4),
        Center(
          child: Text(
            email,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppTheme.primaryNavy,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Center(
          child: Text(
            "you'll receive a reset link shortly.",
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(fontSize: 14, color: AppTheme.textMuted),
          ),
        ),
        const SizedBox(height: 24),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6FF),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFDBEAFE), width: 1),
          ),
          child: Text(
            '1. Open the email and tap the reset link\n'
                '2. Choose a new password\n'
                '3. Come back here and log in\n\n'
                "Can't find it? Check your spam or junk folder.",
            style: GoogleFonts.inter(
              fontSize: 13,
              height: 1.6,
              color: AppTheme.textMuted,
            ),
          ),
        ),
        const SizedBox(height: 28),
        CustomButton(
          text: 'Back to login',
          isLoading: false,
          onPressed: () => Get.back(),
        ),
        const SizedBox(height: 12),
        Center(
          child: TextButton(
            onPressed: (_cooldown > 0 || _sending) ? null : _send,
            child: Text(
              _cooldown > 0 ? 'Resend email in ${_cooldown}s' : 'Resend email',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w600,
                color:
                _cooldown > 0 ? AppTheme.textMuted : AppTheme.primaryNavy,
              ),
            ),
          ),
        ),
        Center(
          child: TextButton(
            onPressed: () => setState(() => _sent = false),
            child: Text(
              'Use a different email',
              style: GoogleFonts.inter(
                color: AppTheme.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }
}