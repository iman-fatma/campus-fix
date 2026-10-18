import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../models/ticket_model.dart';
import '../utils/ticket_ui.dart';

/// Owns the signed-in student's complaints. Home and My Reports both read
/// from here, so there is exactly one Firestore listener for them.
class ReportsController extends GetxController {
  final tickets = <TicketModel>[].obs; // newest first
  final isLoading = true.obs;
  final errorMessage = RxnString();

  StreamSubscription<User?>? _authSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _ticketsSub;

  @override
  void onInit() {
    super.onInit();
    // Emits the current user immediately, and again on every login/logout,
    // so another student on the same phone never sees old data.
    _authSub = FirebaseAuth.instance.authStateChanges().listen(_bind);
  }

  void _bind(User? user) {
    _ticketsSub?.cancel();
    _ticketsSub = null;
    tickets.clear();
    errorMessage.value = null;

    if (user == null) {
      isLoading.value = false;
      return;
    }

    isLoading.value = true;
    // No orderBy: filter + orderBy on different fields needs a composite
    // index. A student has few reports, so we sort on the device instead.
    _ticketsSub = FirebaseFirestore.instance
        .collection('complaints')
        .where('studentId', isEqualTo: user.uid)
        .snapshots()
        .listen(
          (snapshot) {
        final list = snapshot.docs
            .map((d) => TicketModel.fromMap(d.data(), d.id))
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        tickets.assignAll(list);
        isLoading.value = false;
      },
      onError: (Object e) {
        debugPrint('ReportsController error: $e');
        errorMessage.value = 'Could not load your reports.';
        isLoading.value = false;
      },
    );
  }

  // ---------- derived values for the Home overview ----------

  int _countWhere(Set<String> statuses) => tickets
      .where((t) => statuses.contains(TicketStatusStyle.normalize(t.status)))
      .length;

  /// Waiting for the admin team.
  int get openCount => _countWhere({'open', 'pending'});

  /// A technician is assigned or work has started.
  int get inProgressCount => _countWhere({'assigned', 'in progress'});

  int get resolvedCount => _countWhere({'resolved'});

  /// Latest three, for Home -> Recent Activity.
  List<TicketModel> get recent => tickets.take(3).toList();

  @override
  void onClose() {
    _authSub?.cancel();
    _ticketsSub?.cancel();
    super.onClose();
  }
}