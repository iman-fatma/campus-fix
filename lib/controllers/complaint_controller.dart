import 'dart:async';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../models/complaint_draft.dart';
import '../services/draft_repository.dart';
import '../services/location_service.dart';
import '../services/sync_service.dart';

class ComplaintController extends GetxController {
  ComplaintController(this.category);

  /// Label the student tapped in the grid (e.g. 'AC & Fans').
  final String category;

  final formKey = GlobalKey<FormState>();
  final titleCtrl = TextEditingController();
  final descCtrl = TextEditingController();
  final detailCtrl = TextEditingController(); // building / room

  final image = Rxn<File>();
  final latitude = RxnDouble();
  final longitude = RxnDouble();
  final accuracy = RxnDouble();
  final address = ''.obs;
  final priority = 'Medium'.obs;
  final isLocating = false.obs;
  final isSubmitting = false.obs;

  final _picker = ImagePicker();

  /// When the problem was photographed (or when location was first fetched).
  DateTime? _capturedAt;

  /// True only when [address] is a real street address, not raw coordinates.
  /// If false, the address is resolved later, at sync time.
  bool _addressReadable = false;

  // ---------- IMAGE ----------
  Future<void> pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1280, // resize before upload = faster + cheaper
        imageQuality: 75,
      );
      if (picked == null) return;
      image.value = File(picked.path);

      // Capture the context AT THE MOMENT of the problem. A gallery photo
      // may have been taken elsewhere, so only the camera triggers this.
      if (source == ImageSource.camera) {
        _capturedAt = DateTime.now();
        unawaited(fetchLocation()); // GPS works offline; do not block the UI
      }
    } catch (e) {
      _error('Could not pick image', e.toString());
    }
  }

  void removeImage() => image.value = null;

  // ---------- LOCATION ----------
  Future<void> fetchLocation() async {
    isLocating.value = true;
    try {
      final pos = await LocationService.currentPosition();
      latitude.value = pos.latitude;
      longitude.value = pos.longitude;
      accuracy.value = pos.accuracy;
      _capturedAt ??= DateTime.now();

      // Show coordinates immediately; improve to a street address if internet
      // allows. Never make the user wait for it.
      address.value = LocationService.coordsText(pos.latitude, pos.longitude);
      _addressReadable = false;
      unawaited(_resolveAddress(pos.latitude, pos.longitude));
    } on LocationFailure catch (e) {
      _error(e.title, e.message);
    } catch (e) {
      _error('Location error', e.toString());
    } finally {
      isLocating.value = false;
    }
  }

  Future<void> _resolveAddress(double lat, double lng) async {
    final readable = await LocationService.reverseGeocode(lat, lng);
    // Ignore the result if the user refreshed the location meanwhile.
    if (readable != null && latitude.value == lat && longitude.value == lng) {
      address.value = readable;
      _addressReadable = true;
    }
  }

  // ---------- SUBMIT ----------
  /// Saves the complaint on the phone first, then lets [SyncService] send it.
  /// So submitting never fails just because there is no internet.
  Future<void> submit() async {
    if (!formKey.currentState!.validate()) return;

    if (isLocating.value) {
      _error('One moment', 'Still getting your location. Try again in a few seconds.');
      return;
    }
    if (latitude.value == null || longitude.value == null) {
      _error('Location required', 'Please tap "Get current location".');
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _error('Not signed in', 'Please log in again.');
      return;
    }

    isSubmitting.value = true;
    try {
      final repo = Get.find<DraftRepository>();
      final sync = Get.find<SyncService>();

      // Created on the phone: needs no internet and makes retries safe.
      final draftId = FirebaseFirestore.instance.collection('complaints').doc().id;

      String? imageFileName;
      if (image.value != null) {
        imageFileName = await repo.saveImage(image.value!, draftId);
      }

      await repo.add(
        ComplaintDraft(
          id: draftId,
          category: category,
          title: titleCtrl.text.trim(),
          description: descCtrl.text.trim(),
          locationDetail: detailCtrl.text.trim(),
          priority: priority.value,
          latitude: latitude.value!,
          longitude: longitude.value!,
          accuracy: accuracy.value,
          address: _addressReadable ? address.value : '',
          capturedAt: _capturedAt ?? DateTime.now(),
          studentId: user.uid,
          studentEmail: user.email ?? '',
          studentDisplayName: user.displayName ?? '',
          imageFileName: imageFileName,
        ),
      );

      final online = sync.isOnline.value;
      unawaited(sync.syncNow()); // runs in the background

      Get.back();
      Get.snackbar(
        online ? 'Complaint submitted' : 'Saved on your phone',
        online
            ? 'We are sending it now. Track it in My Reports.'
            : 'It will be sent automatically when internet is back.',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    } catch (e) {
      _error('Could not save complaint', e.toString());
    } finally {
      isSubmitting.value = false;
    }
  }

  void _error(String title, String msg) {
    Get.snackbar(
      title,
      msg,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
      backgroundColor: Colors.red.shade50,
      colorText: Colors.red.shade900,
    );
  }

  @override
  void onClose() {
    titleCtrl.dispose();
    descCtrl.dispose();
    detailCtrl.dispose();
    super.onClose();
  }
}