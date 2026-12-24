import 'dart:async';

import 'package:campus_fix/services/notification_service.dart'
    show departmentSlug;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

class NoticeItem {
  final String id;
  final String title;
  final String body;
  final DateTime? createdAt;
  final bool forEveryone;

  NoticeItem({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.forEveryone,
  });
}

class NoticesController extends GetxController {
  /// Newest first, already filtered for the logged-in student.
  final notices = <NoticeItem>[].obs;
  final isLoading = true.obs;

  NoticeItem? get latest => notices.isEmpty ? null : notices.first;

  StreamSubscription<User?>? _authSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _profileSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _noticesSub;

  String _deptSlug = '';
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _docs = [];

  @override
  void onInit() {
    super.onInit();
    _authSub = FirebaseAuth.instance.authStateChanges().listen(_onAuthChanged);
  }

  void _onAuthChanged(User? user) {
    _profileSub?.cancel();
    _noticesSub?.cancel();
    _profileSub = null;
    _noticesSub = null;
    _deptSlug = '';
    _docs = [];
    notices.clear();

    if (user == null) {
      isLoading.value = false;
      return;
    }

    isLoading.value = true;

    // The student's department decides which department notices they see
    _profileSub = FirebaseFirestore.instance
        .collection('students')
        .doc(user.uid)
        .snapshots()
        .listen(
          (snap) {
        final dept = (snap.data()?['department'] ?? '').toString();
        _deptSlug = departmentSlug(dept);
        _rebuild();
      },
      onError: (e) => debugPrint('NOTICES: profile error: $e'),
    );

    // Latest notices (status/target are filtered on the phone, so no index)
    _noticesSub = FirebaseFirestore.instance
        .collection('notices')
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .listen(
          (snap) {
        _docs = snap.docs;
        _rebuild();
      },
      onError: (e) {
        debugPrint('NOTICES: stream error: $e');
        isLoading.value = false;
      },
    );
  }

  void _rebuild() {
    final list = <NoticeItem>[];

    for (final doc in _docs) {
      final d = doc.data();

      // Only notices the backend has actually sent
      if (d['status'] != 'sent') continue;

      final target = (d['target'] ?? '').toString();
      final ids = (d['departmentIds'] is List)
          ? List<String>.from(d['departmentIds'])
          : <String>[];

      final visible = target == 'all' ||
          (_deptSlug.isNotEmpty && ids.contains(_deptSlug));
      if (!visible) continue;

      list.add(NoticeItem(
        id: doc.id,
        title: (d['title'] ?? '').toString(),
        body: (d['body'] ?? '').toString(),
        createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
        forEveryone: target == 'all',
      ));
    }

    notices.assignAll(list);
    isLoading.value = false;
  }

  @override
  void onClose() {
    _authSub?.cancel();
    _profileSub?.cancel();
    _noticesSub?.cancel();
    super.onClose();
  }
}