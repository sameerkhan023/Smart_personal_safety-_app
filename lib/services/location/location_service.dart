import 'dart:async';
import 'package:geolocator/geolocator.dart';
import '../../core/constants/app_constants.dart';

/// Location logic for SOS.
///
/// Strategy: never make the SOS wait for GPS.
///  1. getQuickLocation()    -> instant last known position (alert goes out now)
///  2. getAccurateLocation() -> fresh GPS fix, used for a follow-up SMS
///
/// This service never shows permission dialogs. Permissions are requested
/// on the permission screen (see PermissionHelper).
class LocationService {
  Future<bool> hasPermission() async {
    try {
      final LocationPermission p = await Geolocator.checkPermission();
      return p == LocationPermission.whileInUse ||
          p == LocationPermission.always;
    } catch (_) {
      return false;
    }
  }

  Future<bool> isServiceEnabled() async {
    try {
      return await Geolocator.isLocationServiceEnabled();
    } catch (_) {
      return false;
    }
  }

  /// Instant. Works even if GPS is switched off, as long as the phone has
  /// a cached position.
  Future<Position?> getQuickLocation() async {
    if (!await hasPermission()) return null;
    try {
      final Position? p = await Geolocator.getLastKnownPosition();
      if (p == null) return null;
      if (p.latitude == 0.0 && p.longitude == 0.0) return null;
      return p;
    } catch (_) {
      return null;
    }
  }

  /// Fresh GPS fix. Returns null (never throws) on timeout / error.
  Future<Position?> getAccurateLocation({
    Duration timeout = AppConstants.accurateLocationTimeout,
  }) async {
    if (!await hasPermission()) return null;
    if (!await isServiceEnabled()) return null;

    try {
      final Position p = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: timeout,
        ),
      ).timeout(timeout + const Duration(seconds: 3));

      if (p.latitude == 0.0 && p.longitude == 0.0) return null;
      return p;
    } catch (_) {
      return null;
    }
  }

  /// How old a position is (null if the device did not give a timestamp).
  Duration? ageOf(Position position) {
    final dynamic ts = position.timestamp;
    if (ts is DateTime) {
      final Duration age = DateTime.now().toUtc().difference(ts.toUtc());
      return age.isNegative ? Duration.zero : age;
    }
    return null;
  }

  String buildGoogleMapsLink(Position position) {
    final String lat = position.latitude.toStringAsFixed(6);
    final String lng = position.longitude.toStringAsFixed(6);
    return 'https://maps.google.com/?q=$lat,$lng';
  }
}
