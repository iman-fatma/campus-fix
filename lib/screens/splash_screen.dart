import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../theme/app_theme.dart';
import '../controllers/auth_controller.dart';
import '../widgets/widgets.dart';
import 'complete_profile_screen.dart';
import 'login_screen.dart';
import 'home_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _navigateToNextScreen();
  }

  Future<void> _navigateToNextScreen() async {
    final authController = Get.find<AuthController>();

    // React the moment auth is ready instead of polling every second.
    if (!authController.isInitialized.value) {
      await authController.isInitialized.stream.firstWhere((ready) => ready);
    }

    // Keep the branding moment.
    await Future.delayed(const Duration(milliseconds: 1200));

    if (!authController.isLoggedIn.value) {
      Get.offAll(() => const LoginScreen());
    } else if (authController.needsProfile) {
      Get.offAll(() => const CompleteProfileScreen());
    } else {
      Get.offAll(() => const MainNavigationContainer());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(),
            // Main Logo & Tagline Section
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const AppLogoHeader(
                    iconBoxSize: 56,
                    iconSize: 32,
                    fontSize: 28,
                  ),
                  const SizedBox(height: 24),
                  // Subtitle
                  Text(
                    'Report campus issues. Track progress.\nHelp improve your university.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.45,
                      color: AppTheme.textMuted,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            // Bottom Loading Indicator & Workspace Info
            Padding(
              padding: const EdgeInsets.only(bottom: 40.0),
              child: Column(
                children: [
                  const SizedBox(
                    width: 34,
                    height: 34,
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AppTheme.accentTeal,
                      ),
                      strokeWidth: 3.2,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Preparing your campus workspace',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textMedium,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '     Khwaja Fareed University of Engineering                               and Technology',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: AppTheme.textSubtle),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
