import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';

import '../models/notification_model.dart';

class NotificationsController extends GetxController {
  final _db = FirebaseFirestore.instance;

  final notifications = <NotificationModel>[].obs;
  final isLoading = true.obs;

  StreamSubscription<User?>? _authSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _notifSub;

  /// The number shown on the bell badge.
  /// Reading `notifications` inside this getter means any Obx that uses it
  /// rebuilds automatically when the list changes.
  int get unreadCount => notifications.where((n) => !n.read).length;

  @override
  void onInit() {
    super.onInit();
    // Re-listen whenever the logged-in user changes (login / logout).
    _authSub = FirebaseAuth.instance.authStateChanges().listen(_listenTo);
  }

  void _listenTo(User? user) {
    _notifSub?.cancel();
    notifications.clear();

    if (user == null) {
      isLoading.value = false;
      return;
    }

    isLoading.value = true;
    _notifSub = _db
        .collection('notifications')
        .where('userId', isEqualTo: user.uid)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .listen(
          (snap) {
        notifications.assignAll(
          snap.docs.map(NotificationModel.fromDoc).toList(),
        );
        isLoading.value = false;
      },
      onError: (_) => isLoading.value = false,
    );
  }

  Future<void> markAsRead(NotificationModel n) async {
    if (n.read) return;
    await _db.collection('notifications').doc(n.id).update({'read': true});
  }

  Future<void> markAllAsRead() async {
    final unread = notifications.where((n) => !n.read).toList();
    if (unread.isEmpty) return;

    final batch = _db.batch();
    for (final n in unread) {
      batch.update(_db.collection('notifications').doc(n.id), {'read': true});
    }
    await batch.commit();
  }

  @override
  void onClose() {
    _authSub?.cancel();
    _notifSub?.cancel();
    super.onClose();
  }
}