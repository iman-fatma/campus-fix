import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../theme/app_theme.dart';
import '../controllers/auth_controller.dart';
import '../services/auth_service.dart';
import '../utils/validators.dart';
import '../widgets/widgets.dart';
import '../widgets/name_availability_field.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameKey = GlobalKey<NameAvailabilityFieldState>();
  final _fullNameController = TextEditingController();
  final _studentIdController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _checkingName = false;

  final AuthController _authController = Get.find<AuthController>();

  @override
  void initState() {
    super.initState();
    // Redraw the password checklist as the student types.
    _passwordController.addListener(() {
      if (mounted) setState(() {});
    });
    // Clear any leftover error from the login screen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _authController.errorMessage.value = '';
    });
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _studentIdController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    if (_checkingName) return;
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    // Fresh availability check right before submitting.
    setState(() => _checkingName = true);
    final nameOk = await _nameKey.currentState!.ensureAvailable();
    if (mounted) setState(() => _checkingName = false);

    if (!nameOk) {
      _authController.showErrorSnackbar(
        'Name not available',
        'Please choose a different name.',
      );
      return;
    }

    await _authController.register(
      email: _emailController.text.trim().toLowerCase(),
      password: _passwordController.text,
      fullName: NameRules.clean(_fullNameController.text),
      studentId: _studentIdController.text.trim().toUpperCase(),
      role: 'Student', // ignored by the controller: always Student
    );
  }

  Widget _buildPasswordChecklist() {
    final checks = PasswordRules.checks(_passwordController.text);

    return Padding(
      padding: const EdgeInsets.only(top: 10, left: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: checks.map((c) {
          final color = c.passed ? Colors.green.shade700 : AppTheme.textMuted;
          return Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: [
                Icon(
                  c.passed
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 16,
                  color: color,
                ),
                const SizedBox(width: 8),
                Text(
                  c.label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: c.passed ? FontWeight.w600 : FontWeight.w400,
                    color: color,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        backgroundColor: AppTheme.backgroundLight,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_rounded,
            color: AppTheme.primaryNavy,
          ),
          onPressed: () => Get.back(),
        ),
        title: Text(
          'Create Account',
          style: TextStyle(
            color: AppTheme.primaryNavy,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Join CampusFix',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Register with your KFUEIT email to submit maintenance requests and track campus fixes.',
                  style: TextStyle(fontSize: 14, color: AppTheme.textMuted),
                ),
                const SizedBox(height: 24),

                Obx(() {
                  if (_authController.errorMessage.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  return Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red.shade200),
                    ),
                    child: Text(
                      _authController.errorMessage.value,
                      style: TextStyle(
                        color: Colors.red.shade700,
                        fontSize: 13,
                      ),
                    ),
                  );
                }),

                // Full Name: availability is checked against Firebase live
                NameAvailabilityField(
                  key: _nameKey,
                  controller: _fullNameController,
                ),
                const SizedBox(height: 16),

                // Registration Number Field
                CustomTextField(
                  label: 'Registration Number',
                  controller: _studentIdController,
                  hintText: 'e.g. COSC231101093',
                  prefixIcon: Icons.badge_outlined,
                  validator: (val) {
                    final v = (val ?? '').trim();
                    if (v.isEmpty)
                      return 'Please enter your registration number';
                    if (!RegExp(r'^[A-Za-z]{2,6}\d{5,}$').hasMatch(v)) {
                      return 'Enter it like COSC231101093';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // University Email Field
                CustomTextField(
                  label: 'University Email',
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  hintText: 'student@${AuthService.uniDomain}',
                  prefixIcon: Icons.mail_outline_rounded,
                  validator: (val) {
                    final v = (val ?? '').trim().toLowerCase();
                    if (v.isEmpty) return 'Please enter your email';
                    if (!v.contains('@')) return 'Enter a valid email address';
                    if (!v.endsWith('@${AuthService.uniDomain}')) {
                      return 'Use your university email (@${AuthService.uniDomain})';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Password Field + live checklist
                CustomTextField(
                  label: 'Password',
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  hintText: 'Create a strong password',
                  prefixIcon: Icons.lock_outline_rounded,
                  suffixIcon: TextButton(
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                    child: Text(
                      _obscurePassword ? 'Show' : 'Hide',
                      style: TextStyle(
                        color: AppTheme.primaryNavy,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  validator: PasswordRules.validate,
                ),
                _buildPasswordChecklist(),
                const SizedBox(height: 20),

                // What happens next
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFFDBEAFE),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.mark_email_read_outlined,
                        size: 20,
                        color: Color(0xFF0369A1),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          "We'll email you a verification link. Tap it to activate your account.",
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.45,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                Obx(
                  () => CustomButton(
                    text: 'Create Account',
                    isLoading: _authController.isLoading.value || _checkingName,
                    onPressed: _handleRegister,
                  ),
                ),
                const SizedBox(height: 16),

                Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Already have an account? ',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppTheme.textMuted,
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Get.back(),
                        child: Text(
                          'Log in',
                          style: TextStyle(
                            fontSize: 14,
                            color: AppTheme.primaryNavy,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
