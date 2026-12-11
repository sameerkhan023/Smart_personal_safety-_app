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
  final PermissionStatus notification;
  final PermissionStatus microphone;
  final PermissionStatus camera;
  final PermissionStatus battery;

  const PermissionSnapshot({
    required this.smsSupported,
    required this.sms,
    required this.location,
    required this.locationServiceEnabled,
    required this.phoneState,
    required this.notification,
    required this.microphone,
    required this.camera,
    required this.battery,
  });

  bool get smsReady => smsSupported && sms.isGranted;
  bool get locationReady => location.isGranted && locationServiceEnabled;
  bool get phoneStateReady => phoneState.isGranted;
  bool get notificationReady => notification.isGranted;
  bool get microphoneReady => microphone.isGranted;
  bool get cameraReady => camera.isGranted;
  bool get batteryReady => battery.isGranted;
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
    PermissionStatus notification = PermissionStatus.denied;
    PermissionStatus microphone = PermissionStatus.denied;
    PermissionStatus camera = PermissionStatus.denied;
    PermissionStatus battery = PermissionStatus.denied;
    bool serviceEnabled = false;

    try {
      if (isAndroid) {
        sms = await Permission.sms.status;
        phone = await Permission.phone.status;
        battery = await Permission.ignoreBatteryOptimizations.status;
      }
      location = await Permission.location.status;
      notification = await Permission.notification.status;
      microphone = await Permission.microphone.status;
      camera = await Permission.camera.status;
      serviceEnabled = await Geolocator.isLocationServiceEnabled();
    } catch (_) {
      // Keep safe defaults.
    }

    return PermissionSnapshot(
      smsSupported: isAndroid,
      sms: sms,
      location: location,
      locationServiceEnabled: serviceEnabled,
      phoneState: phone,
      notification: notification,
      microphone: microphone,
      camera: camera,
      battery: battery,
    );
  }

  /// Asks for a single permission and returns an updated snapshot.
  static Future<PermissionSnapshot> requestSingle(
      Permission permission) async {
    try {
      await permission.request();
    } catch (_) {}
    return snapshot();
  }

  /// Asks for everything in one go.
  static Future<PermissionSnapshot> requestAll() async {
    try {
      if (isAndroid) {
        await <Permission>[
          Permission.location,
          Permission.sms,
          Permission.notification,
          Permission.microphone,
          Permission.camera,
          Permission.ignoreBatteryOptimizations,
        ].request();
      } else {
        await <Permission>[
          Permission.location,
          Permission.notification,
          Permission.microphone,
          Permission.camera,
        ].request();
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
