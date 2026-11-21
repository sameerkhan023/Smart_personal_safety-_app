import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/phone_helper.dart';
import '../../data/models/emergency_alert_model.dart';
import '../../data/models/guardian_model.dart';

class _SendAttempt {
  final bool success;
  final String code;
  const _SendAttempt(this.success, this.code);
}

/// Direct SMS sending (Android only) with:
///  - real sent/failed confirmation per guardian
///  - automatic dual-SIM fallback
///  - clean phone number handling
class SmsService {
  static const MethodChannel _channel = MethodChannel(AppConstants.smsChannel);

  bool get isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// False on Windows / web / phones without telephony hardware.
  Future<bool> hasTelephony() async {
    if (!isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('isTelephonySupported') ??
          false;
    } catch (_) {
      return false;
    }
  }

  /// Checks only. Never shows a dialog.
  Future<bool> isPermissionGranted() async {
    if (!isAndroid) return false;
    try {
      return (await Permission.sms.status).isGranted;
    } catch (_) {
      return false;
    }
  }

  /// Active SIM cards. Empty if READ_PHONE_STATE is not granted.
  Future<List<SimInfo>> getActiveSims() async {
    if (!isAndroid) return const [];
    try {
      final List<dynamic>? raw =
          await _channel.invokeMethod<List<dynamic>>('getSimInfo');
      if (raw == null) return const [];
      final List<SimInfo> sims = [];
      for (final item in raw) {
        if (item is Map) sims.add(SimInfo.fromMap(item));
      }
      return sims;
    } catch (_) {
      return const [];
    }
  }

  // ---------------- Message ----------------

  /// Plain ASCII keeps the SMS in 1-2 segments (cheaper and faster).
  String buildEmergencyMessage({
    required String userName,
    String? mapsLink,
    double? accuracyMeters,
    int? ageMinutes,
    bool isUpdate = false,
  }) {
    final List<String> parts = [];
    final bool hasLink = mapsLink != null && mapsLink.isNotEmpty;

    if (isUpdate) {
      parts.add('SOS UPDATE from $userName: latest location.');
    } else {
      parts.add('SOS! $userName is in danger and needs help NOW.');
    }

    if (hasLink) {
      if (!isUpdate &&
          ageMinutes != null &&
          ageMinutes >= AppConstants.staleLocationMinutes) {
        parts.add('Last known location ($ageMinutes min ago), update follows.');
      }
      if (accuracyMeters != null && accuracyMeters > 0) {
        parts.add('Accuracy ~${accuracyMeters.round()}m.');
      }
      parts.add('Map: $mapsLink');
    } else {
      parts.add('Location not available yet. Please call immediately.');
    }

    return parts.join(' ');
  }

  // ---------------- Sending ----------------

  Future<GuardianSendResult> sendToGuardian({
    required GuardianModel guardian,
    required String message,
    List<SimInfo> sims = const [],
  }) async {
    final String phone = PhoneHelper.normalize(guardian.phoneNumber);
    if (!PhoneHelper.isValid(phone)) {
      return GuardianSendResult(
        guardian: guardian,
        success: false,
        errorCode: 'INVALID_NUMBER',
      );
    }

    // 1) Default SIM first.
    final _SendAttempt first = await _sendOnce(phone, message, null);
    if (first.success) {
      return GuardianSendResult(guardian: guardian, success: true);
    }

    // 2) Dual-SIM fallback: try every other active SIM.
    for (final SimInfo sim in sims.where((s) => !s.isDefault)) {
      final _SendAttempt retry =
          await _sendOnce(phone, message, sim.subscriptionId);
      if (retry.success) {
        return GuardianSendResult(
          guardian: guardian,
          success: true,
          simSlot: sim.slotIndex + 1,
        );
      }
    }

    return GuardianSendResult(
      guardian: guardian,
      success: false,
      errorCode: first.code,
    );
  }

  /// Sends to all guardians in parallel. One failure never blocks the rest.
  Future<List<GuardianSendResult>> sendToAll({
    required List<GuardianModel> guardians,
    required String message,
    List<SimInfo> sims = const [],
  }) {
    return Future.wait(
      guardians.map(
        (g) => sendToGuardian(guardian: g, message: message, sims: sims),
      ),
    );
  }

  Future<_SendAttempt> _sendOnce(
    String phone,
    String message,
    int? subscriptionId,
  ) async {
    try {
      final Map<dynamic, dynamic>? raw =
          await _channel.invokeMethod<Map<dynamic, dynamic>>('sendDirectSms', {
        'phone': phone,
        'message': message,
        if (subscriptionId != null) 'subscriptionId': subscriptionId,
      });

      if (raw == null) return const _SendAttempt(false, 'GENERIC_FAILURE');
      final bool ok = raw['success'] == true;
      final String code =
          (raw['code'] ?? (ok ? 'OK' : 'GENERIC_FAILURE')).toString();
      return _SendAttempt(ok, code);
    } on MissingPluginException {
      return const _SendAttempt(false, 'UNSUPPORTED');
    } on PlatformException catch (e) {
      return _SendAttempt(false, e.code);
    } catch (_) {
      return const _SendAttempt(false, 'GENERIC_FAILURE');
    }
  }

  // ---------------- Manual fallback ----------------

  /// Opens the phone's own SMS app with the alert already typed in.
  /// Used when direct sending is not possible (no permission, etc).
  Future<bool> openSmsComposer({
    required List<String> phones,
    required String message,
  }) async {
    if (phones.isEmpty) return false;
    final Uri uri = Uri.parse(
      'sms:${phones.join(',')}?body=${Uri.encodeComponent(message)}',
    );
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
