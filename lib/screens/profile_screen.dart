import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../models/user_model.dart';
import '../controllers/auth_controller.dart';
import '../widgets/widgets.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AuthController authController = Get.find<AuthController>();

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          'Profile',
          style: GoogleFonts.inter(
            color: AppTheme.primaryNavy,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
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
                          border: Border.all(color: const Color(0xFFBAE6FD), width: 2),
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
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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

                // Details List Container
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.borderLight),
                  ),
                  child: Column(
                    children: [
                      _buildInfoRow(
                        icon: Icons.domain_rounded,
                        label: 'Dept ID',
                        value: user.displayDeptId,
                      ),
                      const Divider(height: 24),
                      _buildInfoRow(
                        icon: Icons.badge_outlined,
                        label: 'Student / Staff ID',
                        value: user.studentId.isNotEmpty ? user.studentId : user.displayDeptId,
                      ),
                      const Divider(height: 24),
                      _buildInfoRow(
                        icon: Icons.mail_outline_rounded,
                        label: 'University Email',
                        value: user.email.isNotEmpty ? user.email : 'N/A',
                      ),
                      const Divider(height: 24),
                      _buildInfoRow(
                        icon: Icons.school_outlined,
                        label: 'Department',
                        value: user.department.isNotEmpty ? user.department : 'Computer Science',
                      ),
                      const Divider(height: 24),
                      _buildInfoRow(
                        icon: Icons.account_balance_outlined,
                        label: 'University',
                        value: 'Northbridge University',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                // Reusable Sign Out Button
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
