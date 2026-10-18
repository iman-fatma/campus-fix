import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../models/ticket_model.dart';
import '../services/cloudinary_service.dart';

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
  final address = ''.obs;
  final priority = 'Medium'.obs;
  final isLocating = false.obs;
  final isSubmitting = false.obs;

  final _picker = ImagePicker();

  // ---------- IMAGE ----------
  Future<void> pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1280, // resize before upload = faster + cheaper
        imageQuality: 75,
      );
      if (picked != null) image.value = File(picked.path);
    } catch (e) {
      _error('Could not pick image', e.toString());
    }
  }

  void removeImage() => image.value = null;

  // ---------- LOCATION ----------
  Future<void> fetchLocation() async {
    isLocating.value = true;
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _error('Location is off', 'Please turn on GPS and try again.');
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _error(
          'Permission needed',
          'Allow location access in your phone settings to attach location.',
        );
        return;
      }

      final pos = await Geolocator.getCurrentPosition();
      latitude.value = pos.latitude;
      longitude.value = pos.longitude;

      // Address lookup is a nice-to-have; fall back to raw coordinates.
      final readable = await _reverseGeocode(pos.latitude, pos.longitude);
      address.value = readable ??
          '${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)}';
    } catch (e) {
      _error('Location error', e.toString());
    } finally {
      isLocating.value = false;
    }
  }

  /// Turns coordinates into a readable address using OpenStreetMap Nominatim.
  /// Returns null on any failure so the caller can fall back to coordinates.
  Future<String?> _reverseGeocode(double lat, double lng) async {
    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse'
            '?format=jsonv2&lat=$lat&lon=$lng&zoom=18',
      );
      final res = await http.get(
        uri,
        headers: {
          'User-Agent': 'CampusFix/1.0 (student project)',
          'Accept-Language': 'en',
        },
      ).timeout(const Duration(seconds: 8));

      if (res.statusCode != 200) return null;

      final json = jsonDecode(res.body) as Map<String, dynamic>;
      final name = json['display_name'];
      if (name is String && name.isNotEmpty) {
        // keep it within the 300-character limit in the Firestore rules
        return name.length > 290 ? name.substring(0, 290) : name;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // ---------- STUDENT INFO ----------

  /// First non-empty string among the given keys of a Firestore map.
  String _firstText(Map<String, dynamic> data, List<String> keys) {
    for (final k in keys) {
      final v = data[k]?.toString().trim() ?? '';
      if (v.isNotEmpty) return v;
    }
    return '';
  }

  /// Registration number looks like COSC231101093 (letters + digits).
  static final RegExp _regPattern = RegExp(r'[A-Za-z]{3,5}\d{8,10}');

  /// Finds the registration number, trying in order:
  /// 1) the students document, under the usual field names,
  /// 2) the Google display name (e.g. "COSC231101093 iman fatima"),
  /// 3) the university email ("cosc231101093@kfueit.edu.pk").
  String _findRegNo(Map<String, dynamic>? studentDoc, User user) {
    if (studentDoc != null) {
      final fromDoc = _firstText(studentDoc, [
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

    final candidates = <String?>[
      user.displayName,
      studentDoc?['name']?.toString(),
    ];
    for (final c in candidates) {
      if (c == null) continue;
      final m = _regPattern.firstMatch(c);
      if (m != null) return m.group(0)!.toUpperCase();
    }

    return TicketModel.regNoFromEmail(user.email ?? '');
  }

  // ---------- SUBMIT ----------
  Future<void> submit() async {
    if (!formKey.currentState!.validate()) return;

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
      // 1) upload image (optional)
      String? imageUrl;
      if (image.value != null) {
        imageUrl = await CloudinaryService.uploadImage(image.value!);
      }

      // 2) get student info from the students collection
      final snap = await FirebaseFirestore.instance
          .collection('students')
          .doc(user.uid)
          .get();
      final studentDoc = snap.exists ? snap.data() : null;

      String studentName = user.displayName ?? '';
      if (studentDoc != null) {
        final n = _firstText(studentDoc, ['name', 'fullName', 'displayName']);
        if (n.isNotEmpty) studentName = n;
      }
      final regNo = _findRegNo(studentDoc, user);

      // 3) save complaint, built by the shared model so it always matches
      //    the Firestore rules. The email comes from the signed-in account
      //    (verified), never from a text field.
      await FirebaseFirestore.instance.collection('complaints').add(
        TicketModel.newComplaintMap(
          tileLabel: category,
          title: titleCtrl.text.trim(),
          description: descCtrl.text.trim(),
          locationDetail: detailCtrl.text.trim(),
          priority: priority.value,
          imageUrl: imageUrl,
          latitude: latitude.value!,
          longitude: longitude.value!,
          address: address.value,
          studentId: user.uid,
          studentName: studentName,
          studentEmail: user.email ?? '',
          regNo: regNo,
        ),
      );

      Get.back();
      Get.snackbar(
        'Complaint submitted',
        'The admin team will review it shortly.',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    } catch (e) {
      _error('Submission failed', e.toString());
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