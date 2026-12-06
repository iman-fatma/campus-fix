import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../models/broadcast_model.dart';
import 'auth_controller.dart';

class BroadcastController extends GetxController {
  final _db = FirebaseFirestore.instance;

  final broadcasts = <BroadcastModel>[].obs;

  StreamSubscription<User?>? _authSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;

  String _norm(String s) => s.trim().toLowerCase();

  /// Newest broadcast that is meant for this student.
  /// Reading `broadcasts` and `rxUser` here means any Obx using this getter
  /// rebuilds when either one changes.
  BroadcastModel? get latest {
    final dept =
    _norm(Get.find<AuthController>().rxUser.value?.department ?? '');
    for (final b in broadcasts) {
      if (b.isForAll || _norm(b.target) == dept) return b;
    }
    return null;
  }

  @override
  void onInit() {
    super.onInit();
    // Same pattern as NotificationsController: re-listen on login/logout,
    // because Firestore rules need a signed-in user.
    _authSub = FirebaseAuth.instance.authStateChanges().listen(_listenTo);
  }

  void _listenTo(User? user) {
    _sub?.cancel();
    broadcasts.clear();
    if (user == null) return;

    // One orderBy only, so no composite index is needed.
    // We take the newest 20 and filter by department in Dart (see `latest`).
    _sub = _db
        .collection('broadcasts')
        .orderBy('createdAt', descending: true)
        .limit(20)
        .snapshots()
        .listen(
          (snap) {
        broadcasts.assignAll(snap.docs.map(BroadcastModel.fromDoc).toList());
      },
      onError: (e) => debugPrint('Broadcast listen error: $e'),
    );
  }

  @override
  void onClose() {
    _authSub?.cancel();
    _sub?.cancel();
    super.onClose();
  }
}