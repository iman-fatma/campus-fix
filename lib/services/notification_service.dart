import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  // Notification payloads are shown by the system automatically here.
}

/// MUST match the slug rule in seed_departments.js
String departmentSlug(String name) {
  return name
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');
}

class NotificationService extends GetxService {
  final _fcm = FirebaseMessaging.instance;
  final _local = FlutterLocalNotificationsPlugin();

  String? _deptTopic;
  String? _userTopic;
  StreamSubscription<User?>? _authSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _profileSub;

  static const _channel = AndroidNotificationChannel(
    'notices',
    'Campus Notices',
    importance: Importance.high,
  );

  Future<NotificationService> init() async {
    debugPrint('PUSH: NotificationService.init started');

    final settings = await _fcm.requestPermission();
    debugPrint('PUSH: permission = ${settings.authorizationStatus}');

    await _local.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    await _local
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_channel);

    // App open (foreground): FCM does not show a banner, so we do
    FirebaseMessaging.onMessage.listen((m) {
      debugPrint('PUSH: message received in foreground: ${m.messageId}');
      _showForeground(m);
    });

    // User tapped a notification while the app was in the background
    FirebaseMessaging.onMessageOpenedApp.listen(_handleTap);

    // App was terminated and opened via a notification
    final initial = await _fcm.getInitialMessage();
    if (initial != null) _handleTap(initial);

    // Subscribe/unsubscribe automatically on login/logout
    _authSub = FirebaseAuth.instance.authStateChanges().listen(_onAuthChanged);

    return this;
  }

  void _onAuthChanged(User? user) {
    debugPrint('PUSH: auth changed, uid = ${user?.uid}');
    _profileSub?.cancel();
    _profileSub = null;

    if (user == null) {
      _clearSubscriptions();
      return;
    }

    // Personal topic for complaint-status pushes
    _subscribeUserTopic(user.uid);

    // Watching the profile also handles a department change later on
    _profileSub = FirebaseFirestore.instance
        .collection('students')
        .doc(user.uid)
        .snapshots()
        .listen(
          (snap) {
        final dept = (snap.data()?['department'] ?? '').toString();
        debugPrint('PUSH: profile department = "$dept"');
        if (dept.trim().isNotEmpty) subscribeForUser(dept);
      },
      onError: (e) => debugPrint('PUSH: profile listener error: $e'),
    );
  }

  void _showForeground(RemoteMessage m) {
    final n = m.notification;
    if (n == null) return;
    _local.show(
      id: n.hashCode,
      title: n.title,
      body: n.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  }

  void _handleTap(RemoteMessage m) {
    // m.data['type'] == 'complaint' -> m.data['complaintId'] is available
    // e.g. Get.toNamed('/complaint', arguments: m.data['complaintId']);
  }

  Future<void> _subscribeUserTopic(String uid) async {
    final topic = 'user_$uid';
    if (_userTopic == topic) return;
    try {
      if (_userTopic != null) await _fcm.unsubscribeFromTopic(_userTopic!);
      await _fcm.subscribeToTopic(topic);
      _userTopic = topic;
      debugPrint('PUSH: subscribed to $topic');
      final token = await _fcm.getToken();
      debugPrint('PUSH: device token = $token');
    } catch (e) {
      debugPrint('PUSH: user topic subscribe failed: $e');
    }
  }

  /// Pass the student's `department` NAME, e.g. "Computer Science".
  Future<void> subscribeForUser(String departmentName) async {
    final slug = departmentSlug(departmentName);
    if (slug.isEmpty) return;

    final newTopic = 'dept_$slug';
    if (_deptTopic == newTopic) return; // already subscribed

    try {
      await _fcm.subscribeToTopic('all');
      if (_deptTopic != null) await _fcm.unsubscribeFromTopic(_deptTopic!);
      await _fcm.subscribeToTopic(newTopic);
      _deptTopic = newTopic;
      debugPrint('PUSH: subscribed to all and $newTopic');
    } catch (e) {
      debugPrint('PUSH: topic subscribe failed: $e');
    }
  }

  /// On logout: deleting the token drops ALL topic subscriptions at once.
  Future<void> _clearSubscriptions() async {
    _deptTopic = null;
    _userTopic = null;
    try {
      await _fcm.deleteToken();
      debugPrint('PUSH: token deleted (logged out)');
    } catch (e) {
      debugPrint('PUSH: deleteToken failed: $e');
    }
  }

  @override
  void onClose() {
    _authSub?.cancel();
    _profileSub?.cancel();
    super.onClose();
  }
}