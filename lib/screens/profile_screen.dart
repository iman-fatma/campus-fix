import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../theme/app_theme.dart';
import '../models/user_model.dart';
import '../controllers/auth_controller.dart';
import '../widgets/widgets.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

// SingleTickerProviderStateMixin lets this State own an AnimationController
class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  final AuthController authController = Get.find<AuthController>();
  final _formKey = GlobalKey<FormState>();

  final _nameCtrl = TextEditingController();
  final _idCtrl = TextEditingController();
  final _deptCtrl = TextEditingController();

  late final AnimationController _entry;

  bool _isEditing = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    // One controller drives the whole staggered entrance, played once.
    _entry = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
  }

  @override
  void dispose() {
    _entry.dispose();
    _nameCtrl.dispose();
    _idCtrl.dispose();
    _deptCtrl.dispose();
    super.dispose();
  }

  /// Staggered reveal: each index starts a bit later on the same controller.
  Widget _reveal(int index, Widget child) {
    final start = (index * 0.15).clamp(0.0, 0.6);
    final end = (start + 0.5).clamp(0.0, 1.0);
    final anim = _entry.drive(
      CurveTween(curve: Interval(start, end, curve: Curves.easeOutCubic)),
    );
    return FadeTransition(
      opacity: anim,
      child: SlideTransition(
        position: anim.drive(
          Tween<Offset>(begin: const Offset(0, 0.12), end: Offset.zero),
        ),
        child: child,
      ),
    );
  }

  void _startEditing(UserModel user) {
    HapticFeedback.selectionClick();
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
    if (!_formKey.currentState!.validate()) {
      HapticFeedback.heavyImpact();
      return;
    }
    FocusScope.of(context).unfocus();

    setState(() => _isSaving = true);
    try {
      await authController.updateProfile(
        fullName: _nameCtrl.text.trim(),
        studentId: _idCtrl.text.trim().toUpperCase(),
        department: _deptCtrl.text.trim(),
      );
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      setState(() => _isEditing = false);
      Get.snackbar(
        'Profile updated',
        'Your details were saved successfully.',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
        borderRadius: 14,
        backgroundColor: const Color(0xFFDCFCE7),
        colorText: const Color(0xFF166534),
        icon: const Icon(Icons.check_circle_rounded,
            color: Color(0xFF16A34A)),
      );
    } catch (e) {
      Get.snackbar(
        'Update failed',
        'Could not save your changes. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
        borderRadius: 14,
        backgroundColor: const Color(0xFFFEE2E2),
        colorText: const Color(0xFF991B1B),
        icon: const Icon(Icons.error_rounded, color: Color(0xFFDC2626)),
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
        scrolledUnderElevation: 0,
        title: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          transitionBuilder: (child, anim) => FadeTransition(
            opacity: anim,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.4),
                end: Offset.zero,
              ).animate(anim),
              child: child,
            ),
          ),
          child: Text(
            _isEditing ? 'Edit Profile' : 'Profile',
            key: ValueKey(_isEditing),
            style: TextStyle(
              color: AppTheme.primaryNavy,
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
          ),
        ),
        actions: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            transitionBuilder: (child, anim) =>
                ScaleTransition(scale: anim, child: child),
            child: _isEditing
                ? const SizedBox.shrink(key: ValueKey('no-edit'))
                : IconButton(
              key: const ValueKey('edit'),
              tooltip: 'Edit profile',
              icon: const Icon(
                Icons.edit_outlined,
                color: AppTheme.primaryNavy,
              ),
              onPressed: () => _startEditing(
                authController.currentUser ?? UserModel.defaultMock(),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Obx(() {
            final user = authController.currentUser ?? UserModel.defaultMock();
            return Column(
              children: [
                _reveal(0, _buildHeader(user)),
                const SizedBox(height: 24),
                _reveal(
                  1,
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppTheme.borderLight),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primaryNavy.withAlpha(15),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    // AnimatedSize smoothly resizes the card between modes,
                    // AnimatedSwitcher cross-fades the content.
                    child: AnimatedSize(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeInOut,
                      alignment: Alignment.topCenter,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        switchInCurve: Curves.easeOut,
                        child: _isEditing
                            ? KeyedSubtree(
                          key: const ValueKey('edit-form'),
                          child: _buildEditForm(user),
                        )
                            : KeyedSubtree(
                          key: const ValueKey('view-details'),
                          child: _buildViewDetails(user),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                _reveal(
                  2,
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: _isEditing
                        ? KeyedSubtree(
                      key: const ValueKey('edit-buttons'),
                      child: _buildEditButtons(),
                    )
                        : KeyedSubtree(
                      key: const ValueKey('signout'),
                      child: CustomOutlinedButton(
                        text: 'Sign Out',
                        icon: Icons.logout_rounded,
                        color: Colors.redAccent,
                        onPressed: () => authController.logout(),
                      ),
                    ),
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }

  // ---------- HEADER ----------
  Widget _buildHeader(UserModel user) {
    final lighter = Color.lerp(AppTheme.primaryNavy, Colors.lightBlueAccent, 0.35)!;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.primaryNavy, lighter],
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryNavy.withAlpha(70),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          // Avatar pops in with an elastic bounce
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 900),
            curve: Curves.elasticOut,
            builder: (context, value, child) =>
                Transform.scale(scale: value, child: child),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withAlpha(60),
              ),
              child: Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F2FE),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                ),
                alignment: Alignment.center,
                child: Text(
                  user.initials,
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0369A1),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          // Name animates smoothly if it changes after saving
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            child: Text(
              user.fullName,
              key: ValueKey(user.fullName),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(40),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withAlpha(70)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.verified_rounded,
                    size: 14, color: Colors.white),
                const SizedBox(width: 6),
                Text(
                  'Role: ${user.role}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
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
          _buildInfoRow(
            icon: Icons.lock_outline_rounded,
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
      style: TextStyle(fontSize: 14, color: AppTheme.textDark),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(fontSize: 13, color: AppTheme.textMuted),
        prefixIcon: Icon(icon, color: AppTheme.textMuted, size: 22),
        filled: true,
        fillColor: AppTheme.backgroundLight,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppTheme.borderLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppTheme.borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppTheme.primaryNavy, width: 1.8),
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
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text(
              'Cancel',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton(
            onPressed: _isSaving ? null : _save,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryNavy,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: _isSaving
                  ? const SizedBox(
                key: ValueKey('saving'),
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
                  : const Text(
                'Save Changes',
                key: ValueKey('save'),
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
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
        // Icon in a soft tinted tile instead of a bare icon
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppTheme.primaryNavy.withAlpha(18),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: AppTheme.primaryNavy, size: 21),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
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