import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../screens/home_screen.dart';
import '../screens/login_screen.dart';

class AuthController extends GetxController {
  final AuthService _authService = AuthService();

  final Rxn<UserModel> rxUser = Rxn<UserModel>();
  final RxBool isLoggedIn = false.obs;
  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;
  final RxBool rememberMe = false.obs;
  final RxBool isInitialized = false.obs;

  UserModel? get currentUser => rxUser.value;

  @override
  void onInit() {
    super.onInit();
    _checkInitialAuthSession();
  }

  // Check if student is already logged in on app startup
  Future<void> _checkInitialAuthSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final hasLoggedInSession = prefs.getBool('is_logged_in') ?? false;
      final firebaseUser = _authService.currentUser;

      if (hasLoggedInSession || firebaseUser != null) {
        String? cachedUid = prefs.getString('logged_user_id') ?? firebaseUser?.uid;
        String? cachedEmail = prefs.getString('logged_user_email') ?? firebaseUser?.email;
        String? cachedName = prefs.getString('logged_user_name') ?? firebaseUser?.displayName;
        String? cachedStudentId = prefs.getString('logged_user_student_id');
        String? cachedDeptId = prefs.getString('logged_user_dept_id');
        String? cachedRole = prefs.getString('logged_user_role');
        String? cachedDepartment = prefs.getString('logged_user_department');

        if (cachedUid != null && cachedUid.isNotEmpty) {
          final cachedUser = UserModel(
            uid: cachedUid,
            email: cachedEmail ?? '',
            fullName: cachedName ?? 'Student',
            studentId: cachedStudentId ?? '',
            deptId: cachedDeptId ?? '',
            role: cachedRole ?? 'Student',
            department: cachedDepartment ?? 'Computer Science',
          );
          rxUser.value = cachedUser;
          isLoggedIn.value = true;
          AuthService.currentUserData = cachedUser;
        }

        // Background update from Firestore
        final uidToFetch = firebaseUser?.uid ?? cachedUid ?? '';
        final emailToFetch = firebaseUser?.email ?? cachedEmail ?? '';
        if (uidToFetch.isNotEmpty || emailToFetch.isNotEmpty) {
          final updatedUser = await _authService.fetchUserDataByIdOrEmail(uidToFetch, emailToFetch);
          if (updatedUser != null) {
            rxUser.value = updatedUser;
            isLoggedIn.value = true;
            await _saveSessionToPrefs(updatedUser);
          }
        }
      }
    } catch (e) {
      debugPrint('Error checking initial auth session: $e');
    } finally {
      isInitialized.value = true;
    }
  }

  // Save session details to SharedPreferences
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

  // Student Sign In using GetX
  Future<void> login({
    required String email,
    required String password,
    required bool remember,
  }) async {
    if (email.trim().isEmpty || password.isEmpty) {
      showErrorSnackbar('Missing Input', 'Please fill in both email and password.');
      return;
    }

    try {
      isLoading.value = true;
      errorMessage.value = '';

      final user = await _authService.signIn(
        email: email.trim(),
        password: password,
        rememberMe: remember,
      );

      rxUser.value = user;
      isLoggedIn.value = true;
      rememberMe.value = remember;
      await _saveSessionToPrefs(user);

      Get.snackbar(
        'Welcome Back! 👋',
        'Logged in as ${user.fullName}',
        snackPosition: SnackPosition.TOP,
        backgroundColor: const Color(0xFF10355B),
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
        icon: const Icon(Icons.check_circle_rounded, color: Colors.greenAccent),
        duration: const Duration(seconds: 3),
      );

      Get.offAll(() => const MainNavigationContainer());
    } catch (e) {
      final cleanMsg = e.toString().replaceAll('Exception:', '').trim();
      errorMessage.value = cleanMsg;

      showErrorSnackbar('Login Failed', cleanMsg);
    } finally {
      isLoading.value = false;
    }
  }

  // Student Sign Up using GetX
  Future<void> register({
    required String email,
    required String password,
    required String fullName,
    required String studentId,
    required String role,
  }) async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      final user = await _authService.signUp(
        email: email.trim(),
        password: password,
        fullName: fullName.trim(),
        studentId: studentId.trim(),
        role: role,
      );

      rxUser.value = user;
      isLoggedIn.value = true;
      await _saveSessionToPrefs(user);

      Get.snackbar(
        'Account Created 🎉',
        'Welcome to CampusFix, ${user.fullName}!',
        snackPosition: SnackPosition.TOP,
        backgroundColor: const Color(0xFF10355B),
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
        icon: const Icon(Icons.stars_rounded, color: Colors.amberAccent),
        duration: const Duration(seconds: 3),
      );

      Get.offAll(() => const MainNavigationContainer());
    } catch (e) {
      final cleanMsg = e.toString().replaceAll('Exception:', '').trim();
      errorMessage.value = cleanMsg;

      showErrorSnackbar('Registration Failed', cleanMsg);
    } finally {
      isLoading.value = false;
    }
  }

  // Student Logout using GetX
  Future<void> logout() async {
    try {
      isLoading.value = true;
      await _authService.signOut();

      // Clear session from SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('is_logged_in');
      await prefs.remove('logged_user_id');
      await prefs.remove('logged_user_email');
      await prefs.remove('logged_user_name');
      await prefs.remove('logged_user_student_id');
      await prefs.remove('logged_user_dept_id');
      await prefs.remove('logged_user_role');
      await prefs.remove('logged_user_department');

      rxUser.value = null;
      isLoggedIn.value = false;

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

  // Helper for GetX snackbar error notifications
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

