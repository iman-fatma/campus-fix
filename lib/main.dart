import 'dart:async';

import 'package:campus_fix/services/notification_service.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:get/get.dart';
import 'controllers/notice_controller.dart';
import 'theme/app_theme.dart';
import 'screens/splash_screen.dart';
import 'controllers/auth_controller.dart';
import 'controllers/home_controller.dart';
import 'services/app_services.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  bool firebaseReady = false;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    firebaseReady = true;
  } catch (e) {
    debugPrint('Firebase initialization note: $e');
  }

  // Push notifications: register now, but don't block app start on the
  // permission dialog
  if (firebaseReady) {
    try {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      final notifications = Get.put(NotificationService(), permanent: true);
      unawaited(notifications.init());
    } catch (e) {
      debugPrint('Notification setup note: $e');
    }
  }

  // Offline drafts + background sync (must come AFTER Firebase init)
  await initOfflineServices();

  // Inject GetX Controllers
  Get.put(AuthController(), permanent: true);
  Get.put(HomeController(), permanent: true);
  Get.put(NoticesController(), permanent: true);

  runApp(const CampusFixApp());
}

class CampusFixApp extends StatelessWidget {
  const CampusFixApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'CampusFix',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const SplashScreen(),
    );
  }
}