import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../controllers/auth_controller.dart';
import '../widgets/widgets.dart';

class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  final AuthController _auth = Get.find<AuthController>();

  Timer? _pollTimer;
  Timer? _cooldownTimer;
  int _cooldown = 0;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    // Check automatically every 3 seconds.
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      _auth.checkVerification();
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _cooldownTimer?.cancel();
    super.dispose();
  }

  Future<void> _manualCheck() async {
    if (_checking) return;
    setState(() => _checking = true);
    await _auth.checkVerification(manual: true);
    if (mounted) setState(() => _checking = false);
  }

  Future<void> _resend() async {
    if (_cooldown > 0) return;
    await _auth.resendVerification();
    _startCooldown();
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
    final email = _auth.pendingEmail;

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppTheme.backgroundLight,
        body: SafeArea(
          child: SingleChildScrollView(
            padding:
            const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 12),
                const AppLogoHeader(),
                const SizedBox(height: 40),
                Center(
                  child: Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE0F2FE),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: const Icon(
                      Icons.mark_email_unread_outlined,
                      size: 44,
                      color: Color(0xFF0369A1),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                Center(
                  child: Text(
                    'Check your inbox',
                    style: GoogleFonts.inter(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDark,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: Text(
                    'We sent a verification link to',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: AppTheme.textMuted,
                    ),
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
                const SizedBox(height: 24),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(12),
                    border:
                    Border.all(color: const Color(0xFFDBEAFE), width: 1),
                  ),
                  child: Text(
                    '1. Open the email from Firebase\n'
                        '2. Tap the verification link\n'
                        '3. Come back here. The app continues automatically.\n\n'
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
                  text: "I've verified my email",
                  isLoading: _checking,
                  onPressed: _manualCheck,
                ),
                const SizedBox(height: 12),
                Center(
                  child: TextButton(
                    onPressed: _cooldown > 0 ? null : _resend,
                    child: Text(
                      _cooldown > 0
                          ? 'Resend email in ${_cooldown}s'
                          : 'Resend verification email',
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w600,
                        color: _cooldown > 0
                            ? AppTheme.textMuted
                            : AppTheme.primaryNavy,
                      ),
                    ),
                  ),
                ),
                Center(
                  child: TextButton(
                    onPressed: _auth.cancelVerification,
                    child: Text(
                      'Back to login',
                      style: GoogleFonts.inter(
                        color: AppTheme.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}