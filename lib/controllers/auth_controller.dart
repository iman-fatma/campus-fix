import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../screens/home_screen.dart';
import '../screens/login_screen.dart';
import '../screens/complete_profile_screen.dart';
import '../screens/verify_email_screen.dart';

class AuthController extends GetxController {
  final AuthService _authService = AuthService();

  final Rxn<UserModel> rxUser = Rxn<UserModel>();
  final RxBool isLoggedIn = false.obs;
  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;
  final RxBool rememberMe = false.obs;
  final RxBool isInitialized = false.obs;

  // Typed at registration, used once the email is verified.
  String? _pendingStudentId;
  bool _completingVerification = false;

  UserModel? get currentUser => rxUser.value;

  /// Email shown on the "check your inbox" screen.
  String get pendingEmail => _authService.currentUser?.email ?? '';

  /// True when the student still has to fill in reg no / department.
  bool get needsProfile {
    final u = rxUser.value;
    if (u == null) return false;
    return u.studentId.trim().isEmpty || u.department.trim().isEmpty;
  }

  @override
  void onInit() {
    super.onInit();
    _checkInitialAuthSession();
  }

  // ---------------------------------------------------------------------------
  // STARTUP SESSION CHECK
  // ---------------------------------------------------------------------------
  Future<void> _checkInitialAuthSession() async {
    try {
      final firebaseUser = _authService.currentUser;

      if (firebaseUser == null) {
        await _clearSessionPrefs();
        return;
      }

      // Unverified password accounts must log in again (then see the
      // verify screen). Only enforced when the verification switch is on.
      if (AuthService.requireEmailVerification && !firebaseUser.emailVerified) {
        await _forceSignOut();
        return;
      }

      final email = (firebaseUser.email ?? '').toLowerCase();
      if (!email.endsWith('@${AuthService.uniDomain}')) {
        await _forceSignOut();
        return;
      }

      // Show the cached profile instantly, only if it belongs to this account.
      final prefs = await SharedPreferences.getInstance();
      final cachedEmail = prefs.getString('logged_user_email')?.toLowerCase();
      if (cachedEmail != null && cachedEmail == email) {
        final cachedUser = UserModel(
          uid: prefs.getString('logged_user_id') ?? firebaseUser.uid,
          email: cachedEmail,
          fullName: prefs.getString('logged_user_name') ?? 'Student',
          studentId: prefs.getString('logged_user_student_id') ?? '',
          deptId: prefs.getString('logged_user_dept_id') ?? '',
          role: prefs.getString('logged_user_role') ?? 'Student',
          department: prefs.getString('logged_user_department') ?? '',
        );
        rxUser.value = cachedUser;
        isLoggedIn.value = true;
        AuthService.currentUserData = cachedUser;
      }

      // Refresh from Firestore (creates the profile if it was deleted)
      try {
        final updated = await _authService.loadOrCreateProfile(firebaseUser);
        rxUser.value = updated;
        isLoggedIn.value = true;
        AuthService.currentUserData = updated;
        await _saveSessionToPrefs(updated);
      } on AdminAccountException {
        // This account is an admin: the student app is not for them.
        await _forceSignOut();
      } on FirebaseException catch (e) {
        if (e.code == 'permission-denied') {
          await _forceSignOut();
        }
        // Other errors (e.g. offline): keep the cached session.
      }
    } catch (e) {
      debugPrint('Error checking initial auth session: $e');
    } finally {
      isInitialized.value = true;
    }
  }

  // ---------------------------------------------------------------------------
  // SESSION CACHE (SharedPreferences)
  // ---------------------------------------------------------------------------
  Future<void> _saveSessionToPrefs(UserModel user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('is_logged_in', true);
      await prefs.setString('logged_user_id', user.uid);
      await prefs.setString('logged_user_email', user.email);
      await prefs.setString('logged_user_name', user.fullName);
      await prefs.setString('logged_user_student_id', user.studentId);
      await prefs.setString('logged_user_dept_id', user.deptId);
      await prefs.setString('logged_user_role', user.role);
      await prefs.setString('logged_user_department', user.department);
    } catch (e) {
      debugPrint('Error saving session: $e');
    }
  }

  Future<void> _clearSessionPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final key in [
        'is_logged_in',
        'logged_user_id',
        'logged_user_email',
        'logged_user_name',
        'logged_user_student_id',
        'logged_user_dept_id',
        'logged_user_role',
        'logged_user_department',
      ]) {
        await prefs.remove(key);
      }
    } catch (_) {}
  }

  Future<void> _forceSignOut() async {
    await _authService.signOutAll();
    await _clearSessionPrefs();
    rxUser.value = null;
    isLoggedIn.value = false;
    AuthService.currentUserData = null;
    _pendingStudentId = null;
  }

  // ---------------------------------------------------------------------------
  // After any successful auth: go to profile form or home
  // ---------------------------------------------------------------------------
  Future<void> _onAuthSuccess(UserModel user, {required String welcome}) async {
    rxUser.value = user;
    isLoggedIn.value = true;
    AuthService.currentUserData = user;
    await _saveSessionToPrefs(user);

    Get.snackbar(
      welcome,
      'Logged in as ${user.fullName}',
      snackPosition: SnackPosition.TOP,
      backgroundColor: const Color(0xFF10355B),
      colorText: Colors.white,
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
      icon: const Icon(Icons.check_circle_rounded, color: Colors.greenAccent),
      duration: const Duration(seconds: 3),
    );

    if (needsProfile) {
      Get.offAll(() => const CompleteProfileScreen());
    } else {
      Get.offAll(() => const MainNavigationContainer());
    }
  }

  // ---------------------------------------------------------------------------
  // GOOGLE SIGN-IN
  // ---------------------------------------------------------------------------
  Future<void> signInWithGoogle() async {
    if (isLoading.value) return;

    try {
      isLoading.value = true;
      errorMessage.value = '';

      final user = await _authService.signInWithGoogle();
      if (user == null) return; // user cancelled the picker

      await _onAuthSuccess(user, welcome: 'Welcome! 👋');
    } catch (e) {
      final cleanMsg = e.toString().replaceAll('Exception:', '').trim();
      errorMessage.value = cleanMsg;
      showErrorSnackbar('Sign-in Failed', cleanMsg);
    } finally {
      isLoading.value = false;
    }
  }

  // ---------------------------------------------------------------------------
  // EMAIL + PASSWORD LOGIN
  // ---------------------------------------------------------------------------
  Future<void> login({
    required String email,
    required String password,
    required bool remember,
  }) async {
    if (email.trim().isEmpty || password.isEmpty) {
      showErrorSnackbar(
          'Missing Input', 'Please fill in both email and password.');
      return;
    }
    if (isLoading.value) return;

    try {
      isLoading.value = true;
      errorMessage.value = '';

      final user = await _authService.signInWithEmail(
        email: email,
        password: password,
        rememberMe: remember,
      );
      rememberMe.value = remember;

      await _onAuthSuccess(user, welcome: 'Welcome Back! 👋');
    } on EmailNotVerifiedException {
      // Correct password, but the link hasn't been clicked yet.
      Get.offAll(() => const VerifyEmailScreen());
    } catch (e) {
      final cleanMsg = e.toString().replaceAll('Exception:', '').trim();
      errorMessage.value = cleanMsg;
      showErrorSnackbar('Login Failed', cleanMsg);
    } finally {
      isLoading.value = false;
    }
  }

  // ---------------------------------------------------------------------------
  // EMAIL + PASSWORD REGISTRATION
  // fullName and studentId are used. role is IGNORED (always Student).
  // ---------------------------------------------------------------------------
  Future<void> register({
    required String email,
    required String password,
    required String fullName,
    required String studentId,
    required String role,
  }) async {
    if (isLoading.value) return;

    try {
      isLoading.value = true;
      errorMessage.value = '';

      final user = await _authService.signUpWithEmail(
        email: email,
        password: password,
        fullName: fullName,
        studentId: studentId,
      );

      if (user == null) {
        // Verification email sent: wait for the click.
        _pendingStudentId = studentId.trim();
        Get.offAll(() => const VerifyEmailScreen());
      } else {
        await _onAuthSuccess(user, welcome: 'Account Created 🎉');
      }
    } catch (e) {
      final cleanMsg = e.toString().replaceAll('Exception:', '').trim();
      errorMessage.value = cleanMsg;
      showErrorSnackbar('Registration Failed', cleanMsg);
    } finally {
      isLoading.value = false;
    }
  }

  // ---------------------------------------------------------------------------
  // EMAIL VERIFICATION (used by VerifyEmailScreen)
  // ---------------------------------------------------------------------------

  /// Returns true when verified (and navigates on). Called by the screen's
  /// timer and by its "I've verified" button.
  Future<bool> checkVerification({bool manual = false}) async {
    if (_completingVerification) return false;

    try {
      final verified = await _authService.refreshEmailVerified();

      if (verified) {
        _completingVerification = true;
        final firebaseUser = _authService.currentUser!;
        final profile = await _authService.loadOrCreateProfile(
          firebaseUser,
          studentId: _pendingStudentId,
        );
        _pendingStudentId = null;
        await _onAuthSuccess(profile, welcome: 'Email verified ✅');
        _completingVerification = false;
        return true;
      }

      if (manual) {
        showErrorSnackbar('Not verified yet',
            'Open the link in your email first, then tap this again.');
      }
    } on AdminAccountException {
      _completingVerification = false;
      await _forceSignOut();
      showErrorSnackbar('Admin account',
          'This is an admin account. Please use the admin app.');
      Get.offAll(() => const LoginScreen());
    } catch (e) {
      _completingVerification = false;
      if (manual) {
        showErrorSnackbar('Check failed',
            'Could not check right now. Check your connection.');
      }
    }
    return false;
  }

  Future<void> resendVerification() async {
    try {
      await _authService.resendVerificationEmail();
      Get.snackbar(
        'Email sent 📧',
        'A new verification link is on its way to $pendingEmail.',
        snackPosition: SnackPosition.TOP,
        backgroundColor: const Color(0xFF10355B),
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
        icon: const Icon(Icons.mark_email_read_rounded,
            color: Colors.cyanAccent),
      );
    } catch (e) {
      showErrorSnackbar(
          'Could not send', e.toString().replaceAll('Exception:', '').trim());
    }
  }

  /// "Back to login" on the verify screen.
  Future<void> cancelVerification() async {
    await _forceSignOut();
    Get.offAll(() => const LoginScreen());
  }

  // ---------------------------------------------------------------------------
  // COMPLETE PROFILE (form shown when reg no / department are missing)
  // ---------------------------------------------------------------------------
  Future<void> completeProfile({
    required String fullName,
    required String studentId,
    required String department,
  }) async {
    if (isLoading.value) return;

    try {
      isLoading.value = true;

      final updated = await _authService.completeProfile(
        fullName: fullName,
        studentId: studentId,
        department: department,
      );

      rxUser.value = updated;
      AuthService.currentUserData = updated;
      await _saveSessionToPrefs(updated);

      Get.offAll(() => const MainNavigationContainer());
    } catch (e) {
      showErrorSnackbar(
          'Could not save', e.toString().replaceAll('Exception:', '').trim());
    } finally {
      isLoading.value = false;
    }
  }

  // ---------------------------------------------------------------------------
  // UPDATE PROFILE (called from ProfileScreen edit mode)
  // Only name, reg no and department can change. Role and email are NOT
  // parameters here, so this method can never touch them.
  // Errors are rethrown so the screen can show its own "Update failed" message.
  // ---------------------------------------------------------------------------
  Future<void> updateProfile({
    required String fullName,
    required String studentId,
    required String department,
  }) async {
    // Reuses the same service call as completeProfile: saves to Firestore
    // and returns the fresh UserModel.
    final updated = await _authService.completeProfile(
      fullName: fullName,
      studentId: studentId,
      department: department,
    );

    // Update local state so the Obx() in ProfileScreen rebuilds instantly.
    rxUser.value = updated;
    AuthService.currentUserData = updated;
    await _saveSessionToPrefs(updated);
  }

  // ---------------------------------------------------------------------------
  // PASSWORD RESET
  // ---------------------------------------------------------------------------

  /// Sends the reset email. Returns true if the request went through.
  /// (ForgotPasswordScreen uses the result to show its "check your inbox" state.)
  Future<bool> resetPassword(String email) async {
    if (email.trim().isEmpty) {
      showErrorSnackbar('Missing Email', 'Enter your university email first.');
      return false;
    }
    try {
      await _authService.sendPasswordReset(email);
      return true;
    } catch (e) {
      showErrorSnackbar(
          'Reset Failed', e.toString().replaceAll('Exception:', '').trim());
      return false;
    }
  }

  // ---------------------------------------------------------------------------
  // LOGOUT
  // ---------------------------------------------------------------------------
  Future<void> logout() async {
    try {
      isLoading.value = true;
      await _forceSignOut();

      Get.snackbar(
        'Signed Out',
        'You have logged out of CampusFix.',
        snackPosition: SnackPosition.TOP,
        backgroundColor: const Color(0xFF334155),
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
        icon: const Icon(Icons.logout_rounded, color: Colors.orangeAccent),
        duration: const Duration(seconds: 2),
      );

      Get.offAll(() => const LoginScreen());
    } catch (e) {
      showErrorSnackbar('Logout Error', e.toString());
    } finally {
      isLoading.value = false;
    }
  }

  // ---------------------------------------------------------------------------
  // HELPERS
  // ---------------------------------------------------------------------------
  void showErrorSnackbar(String title, String message) {
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.TOP,
      backgroundColor: Colors.red.shade700,
      colorText: Colors.white,
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
      icon: const Icon(Icons.error_outline_rounded, color: Colors.white),
      duration: const Duration(seconds: 4),
    );
  }
}