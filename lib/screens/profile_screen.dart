import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../models/user_model.dart';
import '../controllers/auth_controller.dart';
import '../widgets/widgets.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthController authController = Get.find<AuthController>();
  final _formKey = GlobalKey<FormState>();

  final _nameCtrl = TextEditingController();
  final _idCtrl = TextEditingController();
  final _deptCtrl = TextEditingController();

  bool _isEditing = false;
  bool _isSaving = false;

  @override
  void dispose() {
    // Always dispose controllers to avoid memory leaks
    _nameCtrl.dispose();
    _idCtrl.dispose();
    _deptCtrl.dispose();
    super.dispose();
  }

  void _startEditing(UserModel user) {
    // Pre-fill the fields with the current values
    _nameCtrl.text = user.fullName;
    _idCtrl.text = user.studentId;
    _deptCtrl.text = user.department;
    setState(() => _isEditing = true);
  }

  void _cancelEditing() {
    FocusScope.of(context).unfocus();
    setState(() => _isEditing = false);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    setState(() => _isSaving = true);
    try {
      await authController.updateProfile(
        fullName: _nameCtrl.text.trim(),
        studentId: _idCtrl.text.trim().toUpperCase(),
        department: _deptCtrl.text.trim(),
      );
      if (!mounted) return;
      setState(() => _isEditing = false);
      Get.snackbar(
        'Profile updated',
        'Your details were saved successfully.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      Get.snackbar(
        'Update failed',
        'Could not save your changes. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          _isEditing ? 'Edit Profile' : 'Profile',
          style: GoogleFonts.inter(
            color: AppTheme.primaryNavy,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        actions: [
          if (!_isEditing)
            IconButton(
              tooltip: 'Edit profile',
              icon: const Icon(Icons.edit_outlined, color: AppTheme.primaryNavy),
              onPressed: () => _startEditing(
                authController.currentUser ?? UserModel.defaultMock(),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Obx(() {
            final user = authController.currentUser ?? UserModel.defaultMock();
            return Column(
              children: [
                // Avatar & Name Box
                Center(
                  child: Column(
                    children: [
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE0F2FE),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: const Color(0xFFBAE6FD), width: 2),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          user.initials,
                          style: GoogleFonts.inter(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF0369A1),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        user.fullName,
                        style: GoogleFonts.inter(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryNavy.withAlpha(20),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Role: ${user.role}',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryNavy,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                // Details card: view mode OR edit mode
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.borderLight),
                  ),
                  child: _isEditing
                      ? _buildEditForm(user)
                      : _buildViewDetails(user),
                ),
                const SizedBox(height: 28),

                if (_isEditing)
                  _buildEditButtons()
                else
                  CustomOutlinedButton(
                    text: 'Sign Out',
                    icon: Icons.logout_rounded,
                    color: Colors.redAccent,
                    onPressed: () => authController.logout(),
                  ),
              ],
            );
          }),
        ),
      ),
    );
  }

  // ---------- VIEW MODE ----------
  Widget _buildViewDetails(UserModel user) {
    return Column(
      children: [
        _buildInfoRow(
          icon: Icons.person_outline_rounded,
          label: 'Full Name',
          value: user.fullName.isNotEmpty ? user.fullName : 'Not set',
        ),
        const Divider(height: 24),
        _buildInfoRow(
          icon: Icons.badge_outlined,
          label: 'Registration No',
          value: user.studentId.isNotEmpty ? user.studentId : 'Not set',
        ),
        const Divider(height: 24),
        _buildInfoRow(
          icon: Icons.school_outlined,
          label: 'Department',
          value: user.department.isNotEmpty ? user.department : 'Not set',
        ),
        const Divider(height: 24),
        _buildInfoRow(
          icon: Icons.mail_outline_rounded,
          label: 'University Email',
          value: user.email.isNotEmpty ? user.email : 'N/A',
        ),
        const Divider(height: 24),
        _buildInfoRow(
          icon: Icons.account_balance_outlined,
          label: 'University',
          value: 'KFUEIT',
        ),
      ],
    );
  }

  // ---------- EDIT MODE ----------
  Widget _buildEditForm(UserModel user) {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          _buildEditField(
            controller: _nameCtrl,
            label: 'Full Name',
            icon: Icons.person_outline_rounded,
            capitalization: TextCapitalization.words,
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Name is required';
              if (v.trim().length < 3) return 'Name is too short';
              return null;
            },
          ),
          const SizedBox(height: 16),
          _buildEditField(
            controller: _idCtrl,
            label: 'Registration No',
            icon: Icons.badge_outlined,
            capitalization: TextCapitalization.characters,
            validator: (v) {
              if (v == null || v.trim().isEmpty) {
                return 'Registration number is required';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          _buildEditField(
            controller: _deptCtrl,
            label: 'Department',
            icon: Icons.school_outlined,
            capitalization: TextCapitalization.words,
            validator: (v) {
              if (v == null || v.trim().isEmpty) {
                return 'Department is required';
              }
              return null;
            },
          ),
          const Divider(height: 32),
          // Read-only fields: shown but cannot be changed
          _buildInfoRow(
            icon: Icons.mail_outline_rounded,
            label: 'University Email (cannot be changed)',
            value: user.email.isNotEmpty ? user.email : 'N/A',
          ),
        ],
      ),
    );
  }

  Widget _buildEditField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required String? Function(String?) validator,
    TextCapitalization capitalization = TextCapitalization.none,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      textCapitalization: capitalization,
      enabled: !_isSaving,
      style: GoogleFonts.inter(fontSize: 14, color: AppTheme.textDark),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.inter(fontSize: 13, color: AppTheme.textMuted),
        prefixIcon: Icon(icon, color: AppTheme.textMuted, size: 22),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppTheme.borderLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppTheme.borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.primaryNavy, width: 1.5),
        ),
      ),
    );
  }

  Widget _buildEditButtons() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: _isSaving ? null : _cancelEditing,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text('Cancel', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton(
            onPressed: _isSaving ? null : _save,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryNavy,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: _isSaving
                ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
                : Text('Save Changes',
                style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Icon(icon, color: AppTheme.textMuted, size: 22),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: AppTheme.textMuted,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textDark,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}