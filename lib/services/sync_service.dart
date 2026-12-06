import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import '../models/complaint_draft.dart';
import '../models/ticket_model.dart';
import 'cloudinary_service.dart';
import 'draft_repository.dart';
import 'location_service.dart';

/// Moves drafts from the phone to Cloudinary + Firestore.
/// Every step is skippable on retry, so nothing is uploaded twice.
class SyncService extends GetxService {
  SyncService(this._repo);

  final DraftRepository _repo;

  static const _maxAttempts = 5;

  final isOnline = true.obs;
  final isSyncing = false.obs;

  StreamSubscription<List<ConnectivityResult>>? _connSub;
  StreamSubscription<User?>? _authSub;
  Timer? _retryTimer;
  int _retryDelaySec = 15;

  @override
  void onInit() {
    super.onInit();
    final connectivity = Connectivity();
    connectivity.checkConnectivity().then(_onConnectivity);
    _connSub = connectivity.onConnectivityChanged.listen(_onConnectivity);

    // Fires at app start (once the saved login is restored) and on login.
    _authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user != null) unawaited(syncNow());
    });
  }

  /// "Connected" is only a hint (campus Wi-Fi may need a login page).
  /// The real proof is a successful upload.
  void _onConnectivity(List<ConnectivityResult> results) {
    final online = results.any((r) => r != ConnectivityResult.none);
    isOnline.value = online;
    if (online) unawaited(syncNow());
  }

  Future<void> syncNow() async {
    if (isSyncing.value) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    isSyncing.value = true;
    _retryTimer?.cancel();
    var anyFailed = false;
    final tried = <String>{};

    try {
      // Loop so drafts added while we are syncing are picked up too.
      while (true) {
        final draft = _repo.forUser(user.uid).firstWhereOrNull(
              (d) =>
          !tried.contains(d.id) &&
              d.status != DraftStatus.uploading &&
              d.attempts < _maxAttempts,
        );
        if (draft == null) break;
        tried.add(draft.id);
        if (!await _syncOne(draft)) anyFailed = true;
      }
    } finally {
      isSyncing.value = false;
    }

    if (anyFailed) {
      _scheduleRetry();
    } else {
      _retryDelaySec = 15;
    }
  }

  /// Called by the "Failed - tap to retry" card.
  Future<void> retry(ComplaintDraft d) async {
    d.attempts = 0;
    d.status = DraftStatus.pending;
    await _repo.save(d);
    unawaited(syncNow());
  }

  void _scheduleRetry() {
    if (!isOnline.value) return; // the connectivity listener will wake us up
    _retryTimer?.cancel();
    _retryTimer = Timer(Duration(seconds: _retryDelaySec), () => unawaited(syncNow()));
    _retryDelaySec = min(_retryDelaySec * 2, 300); // 15s, 30s, 60s ... max 5 min
  }

  Future<bool> _syncOne(ComplaintDraft d) async {
    d.status = DraftStatus.uploading;
    d.lastError = null;
    await _repo.save(d);

    try {
      // 1) Photo. Skipped if an earlier attempt already uploaded it.
      if (d.imageUrl == null && d.imageFileName != null) {
        final file = _repo.imageFile(d)!;
        if (await file.exists()) {
          d.imageUrl = await CloudinaryService.uploadImage(file);
          await _repo.save(d); // remember it so a retry never re-uploads
        } else {
          d.imageFileName = null; // file was lost, send the report without it
        }
      }

      // 2) Address, from the STORED coordinates (not where the phone is now).
      if (d.address.isEmpty) {
        d.address = await LocationService.reverseGeocode(d.latitude, d.longitude) ??
            LocationService.coordsText(d.latitude, d.longitude);
        await _repo.save(d);
      }

      // 3) Student name + registration number.
      final student = await _studentInfo(d);

      // 4) Write the complaint with the id created on the phone.
      final data = TicketModel.newComplaintMap(
        tileLabel: d.category,
        title: d.title,
        description: d.description,
        locationDetail: d.locationDetail,
        priority: d.priority,
        imageUrl: d.imageUrl,
        latitude: d.latitude,
        longitude: d.longitude,
        address: d.address,
        studentId: d.studentId,
        studentName: student.name,
        studentEmail: d.studentEmail,
        regNo: student.regNo,
      )
        ..['capturedAt'] = Timestamp.fromDate(d.capturedAt)
        ..['locationAccuracy'] = d.accuracy;

      await FirebaseFirestore.instance
          .collection('complaints')
          .doc(d.id)
          .set(data)
          .timeout(const Duration(seconds: 30));

      await _repo.remove(d); // synced: delete the local copy
      return true;
    } on FirebaseException catch (e) {
      // A previous attempt may have reached the server after we gave up.
      // Our retry is then an "update", which the rules forbid.
      if (e.code == 'permission-denied' && await _isAlreadyOnServer(d.id)) {
        await _repo.remove(d);
        return true;
      }
      return _fail(d, e);
    } catch (e) {
      return _fail(d, e);
    }
  }

  Future<bool> _fail(ComplaintDraft d, Object e) async {
    d.lastError = e.toString();
    if (_isNetworkError(e)) {
      d.status = DraftStatus.pending; // not the draft's fault, try again later
    } else {
      d.status = DraftStatus.failed;
      d.attempts++;
    }
    await _repo.save(d);
    debugPrint('Sync failed for ${d.id}: $e');
    return false;
  }

  bool _isNetworkError(Object e) =>
      e is SocketException ||
          e is TimeoutException ||
          e is http.ClientException ||
          (e is FirebaseException &&
              (e.code == 'unavailable' || e.code == 'network-request-failed'));

  Future<bool> _isAlreadyOnServer(String id) async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('complaints')
          .doc(id)
          .get(const GetOptions(source: Source.server));
      return snap.exists;
    } catch (_) {
      return false;
    }
  }

  // ---------- student info (moved here from ComplaintController) ----------

  static final RegExp _regPattern = RegExp(r'[A-Za-z]{3,5}\d{8,10}');

  String _firstText(Map<String, dynamic> data, List<String> keys) {
    for (final k in keys) {
      final v = data[k]?.toString().trim() ?? '';
      if (v.isNotEmpty) return v;
    }
    return '';
  }

  Future<({String name, String regNo})> _studentInfo(ComplaintDraft d) async {
    Map<String, dynamic>? doc;
    try {
      final snap = await FirebaseFirestore.instance
          .collection('students')
          .doc(d.studentId)
          .get()
          .timeout(const Duration(seconds: 10));
      doc = snap.exists ? snap.data() : null;
    } catch (_) {
      doc = null; // fall back to what was saved on the phone
    }

    var name = d.studentDisplayName;
    if (doc != null) {
      final n = _firstText(doc, ['name', 'fullName', 'displayName']);
      if (n.isNotEmpty) name = n;
    }
    return (name: name, regNo: _findRegNo(doc, d));
  }

  String _findRegNo(Map<String, dynamic>? doc, ComplaintDraft d) {
    if (doc != null) {
      final fromDoc = _firstText(doc, [
        'regNo',
        'registrationNo',
        'registrationNumber',
        'regNumber',
        'reg_no',
        'registration_no',
        'rollNo',
      ]);
      if (fromDoc.isNotEmpty) return fromDoc;
    }

    for (final text in [d.studentDisplayName, doc?['name']?.toString()]) {
      if (text == null) continue;
      final m = _regPattern.firstMatch(text);
      if (m != null) return m.group(0)!.toUpperCase();
    }

    return TicketModel.regNoFromEmail(d.studentEmail);
  }

  @override
  void onClose() {
    _connSub?.cancel();
    _authSub?.cancel();
    _retryTimer?.cancel();
    super.onClose();
  }
}