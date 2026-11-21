import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

/// A snapshot of every permission the SOS flow depends on.
class PermissionSnapshot {
  final bool smsSupported;
  final PermissionStatus sms;
  final PermissionStatus location;
  final bool locationServiceEnabled;
  final PermissionStatus phoneState;

  const PermissionSnapshot({
    required this.smsSupported,
    required this.sms,
    required this.location,
    required this.locationServiceEnabled,
    required this.phoneState,
  });

  bool get smsReady => smsSupported && sms.isGranted;
  bool get locationReady => location.isGranted && locationServiceEnabled;
  bool get phoneStateReady => phoneState.isGranted;
}

/// All permission asking happens here (first launch / permission screen),
/// NOT in the middle of an emergency.
class PermissionHelper {
  PermissionHelper._();

  static bool get isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<PermissionSnapshot> snapshot() async {
    PermissionStatus sms = PermissionStatus.denied;
    PermissionStatus phone = PermissionStatus.denied;
    PermissionStatus location = PermissionStatus.denied;
    bool serviceEnabled = false;

    try {
      if (isAndroid) {
        sms = await Permission.sms.status;
        phone = await Permission.phone.status;
      }
      location = await Permission.location.status;
      serviceEnabled = await Geolocator.isLocationServiceEnabled();
    } catch (_) {
      // Keep the safe defaults (denied / disabled).
    }

    return PermissionSnapshot(
      smsSupported: isAndroid,
      sms: sms,
      location: location,
      locationServiceEnabled: serviceEnabled,
      phoneState: phone,
    );
  }

  /// Asks for everything in one go (Android shows the dialogs one by one).
  static Future<PermissionSnapshot> requestAll() async {
    try {
      if (isAndroid) {
        await <Permission>[
          Permission.sms,
          Permission.location,
          Permission.phone,
        ].request();
      } else {
        await Permission.location.request();
      }
    } catch (_) {}
    return snapshot();
  }

  static Future<PermissionStatus> requestSms() async {
    if (!isAndroid) return PermissionStatus.denied;
    try {
      return await Permission.sms.request();
    } catch (_) {
      return PermissionStatus.denied;
    }
  }

  static Future<void> openSettings() async {
    try {
      await openAppSettings();
    } catch (_) {}
  }
}
