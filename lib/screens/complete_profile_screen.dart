import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../theme/app_theme.dart';
import '../controllers/auth_controller.dart';
import '../utils/validators.dart';
import '../widgets/widgets.dart';
import '../widgets/name_availability_field.dart';

class CompleteProfileScreen extends StatefulWidget {
  const CompleteProfileScreen({super.key});

  @override
  State<CompleteProfileScreen> createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends State<CompleteProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameKey = GlobalKey<NameAvailabilityFieldState>();
  final _nameController = TextEditingController();
  final _studentIdController = TextEditingController();

  final AuthController _auth = Get.find<AuthController>();

  bool _checkingName = false;

  // Edit this list to match your university's departments.
  static const List<String> _departments = [
    'Computer Science',
    'Software Engineering',
    'Electrical Engineering',
    'Mechanical Engineering',
    'Civil Engineering',
    'Information Technology',
    'Other',
  ];

  String? _department;

  @override
  void initState() {
    super.initState();
    final user = _auth.currentUser;
    if (user != null) {
      _nameController.text = user.fullName;
      _studentIdController.text = user.studentId;
      if (_departments.contains(user.department)) {
        _department = user.department;
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _studentIdController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_checkingName) return;
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    setState(() => _checkingName = true);
    final nameOk = await _nameKey.currentState!.ensureAvailable();
    if (mounted) setState(() => _checkingName = false);

    if (!nameOk) {
      _auth.showErrorSnackbar(
        'Name not available',
        'Please choose a different name.',
      );
      return;
    }

    await _auth.completeProfile(
      fullName: NameRules.clean(_nameController.text),
      studentId: _studentIdController.text.trim().toUpperCase(),
      department: _department!,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false, // the profile is required before entering the app
      child: Scaffold(
        backgroundColor: AppTheme.backgroundLight,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: 24.0,
              vertical: 20.0,
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 12),
                  const AppLogoHeader(),
                  const SizedBox(height: 32),
                  Text(
                    'Complete your profile',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDark,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tell us a bit about you so maintenance teams know who reported an issue.',
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      color: AppTheme.textMuted,
                    ),
                  ),
                  const SizedBox(height: 32),
                  NameAvailabilityField(
                    key: _nameKey,
                    controller: _nameController,
                    hintText: 'Your full name',
                  ),
                  const SizedBox(height: 20),
                  CustomTextField(
                    label: 'Registration number',
                    controller: _studentIdController,
                    hintText: 'e.g. COSC231101001',
                    prefixIcon: Icons.badge_outlined,
                    validator: (v) => (v == null || v.trim().length < 4)
                        ? 'Please enter your registration number'
                        : null,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Department',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: _department,
                    isExpanded: true,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.apartment_rounded),
                      hintText: 'Select your department',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                    ),
                    items: _departments
                        .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                        .toList(),
                    onChanged: (v) => setState(() => _department = v),
                    validator: (v) =>
                        v == null ? 'Please select your department' : null,
                  ),
                  const SizedBox(height: 32),
                  Obx(
                    () => CustomButton(
                      text: 'Continue',
                      isLoading: _auth.isLoading.value || _checkingName,
                      onPressed: _save,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: TextButton(
                      onPressed: _auth.logout,
                      child: Text(
                        'Sign out',
                        style: TextStyle(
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
      ),
    );
  }
}
