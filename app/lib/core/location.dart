import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../models/geo_pt.dart';

/// Karachi default — used when a user denies location permission so
/// signup still completes with a sensible address.
const _kFallbackKarachi = GeoPt(24.8607, 67.0011);

/// Best-effort current location. Returns the Karachi fallback rather than
/// throwing if the user has denied permission, the OS won't grant, or the
/// device can't get a fix in 8 seconds.
Future<GeoPt> getCurrentLocationOrDefault() async {
  try {
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.denied ||
        perm == LocationPermission.deniedForever) {
      return _kFallbackKarachi;
    }
    final servicesEnabled = await Geolocator.isLocationServiceEnabled();
    if (!servicesEnabled) return _kFallbackKarachi;

    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 8),
      ),
    );
    return GeoPt(pos.latitude, pos.longitude);
  } catch (e, st) {
    debugPrint('getCurrentLocation fallback to Karachi: $e\n$st');
    return _kFallbackKarachi;
  }
}
