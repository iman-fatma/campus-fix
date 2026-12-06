import 'dart:async';
import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

class LocationFailure implements Exception {
  LocationFailure(this.title, this.message);
  final String title;
  final String message;
}

class LocationService {
  /// GPS talks to satellites, so this works without internet.
  static Future<Position> currentPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw LocationFailure('Location is off', 'Please turn on GPS and try again.');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw LocationFailure(
        'Permission needed',
        'Allow location access in your phone settings to attach location.',
      );
    }

    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
    } on TimeoutException {
      // Slow fix (indoors): a recent known position is better than nothing.
      final last = await Geolocator.getLastKnownPosition();
      if (last != null) return last;
      throw LocationFailure(
        'No GPS signal',
        'Could not get your location. Move near a window or outside and try again.',
      );
    }
  }

  static String coordsText(double lat, double lng) =>
      '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}';

  /// Turns coordinates into a readable address (needs internet).
  /// Returns null on any failure so the caller can fall back to coordinates.
  static Future<String?> reverseGeocode(double lat, double lng) async {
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
}