import 'guardian_model.dart';

/// Where the SOS currently is in its life cycle.
enum SosPhase { idle, countdown, sending, finished }

/// What started the SOS. Shake / voice / wearable will use this later.
enum SosTriggerSource { button, shake, voice, wearable }

/// How good the location in the alert is.
enum LocationQuality { exact, lastKnown, unavailable }

/// One active SIM card on the phone (needed for dual-SIM fallback).
class SimInfo {
  final int subscriptionId;
  final int slotIndex;
  final String carrierName;
  final bool isDefault;

  const SimInfo({
    required this.subscriptionId,
    required this.slotIndex,
    required this.carrierName,
    required this.isDefault,
  });

  factory SimInfo.fromMap(Map<dynamic, dynamic> map) {
    return SimInfo(
      subscriptionId: (map['subscriptionId'] as num?)?.toInt() ?? -1,
      slotIndex: (map['slotIndex'] as num?)?.toInt() ?? 0,
      carrierName: (map['carrierName'] ?? '').toString(),
      isDefault: map['isDefault'] == true,
    );
  }
}

/// Result of sending the SMS to ONE guardian.
class GuardianSendResult {
  final GuardianModel guardian;
  final bool success;
  final String errorCode;

  /// SIM slot (1 or 2) that finally sent the message, if known.
  final int? simSlot;

  const GuardianSendResult({
    required this.guardian,
    required this.success,
    this.errorCode = 'OK',
    this.simSlot,
  });

  String get errorText => describeError(errorCode);

  static String describeError(String code) {
    switch (code) {
      case 'NO_SERVICE':
        return 'No network signal';
      case 'RADIO_OFF':
        return 'Airplane mode is on';
      case 'GENERIC_FAILURE':
        return 'SMS failed (check SIM balance)';
      case 'TIMEOUT':
        return 'Not confirmed (weak network)';
      case 'INVALID_NUMBER':
        return 'Invalid phone number';
      case 'NO_PERMISSION':
        return 'SMS permission needed';
      case 'UNSUPPORTED':
        return 'SMS not supported on this device';
      default:
        return 'SMS failed';
    }
  }
}

/// Complete result of one SOS run, shown on the emergency screen.
class SosOutcome {
  final List<GuardianSendResult> results;
  final LocationQuality locationQuality;
  final String? mapsLink;
  final double? accuracyMeters;

  /// True once a second "location update" SMS went out.
  final bool followUpSent;

  /// True while we are still waiting for a better GPS fix.
  final bool refiningLocation;

  final DateTime time;

  const SosOutcome({
    required this.results,
    required this.locationQuality,
    required this.time,
    this.mapsLink,
    this.accuracyMeters,
    this.followUpSent = false,
    this.refiningLocation = false,
  });

  int get sentCount => results.where((r) => r.success).length;
  int get failedCount => results.length - sentCount;
  bool get allSent => results.isNotEmpty && failedCount == 0;
  bool get anySent => sentCount > 0;
  bool get hasFailures => failedCount > 0;

  bool get needsSmsPermission => results
      .any((r) => !r.success && r.errorCode == 'NO_PERMISSION');

  SosOutcome copyWith({
    List<GuardianSendResult>? results,
    LocationQuality? locationQuality,
    String? mapsLink,
    double? accuracyMeters,
    bool? followUpSent,
    bool? refiningLocation,
  }) {
    return SosOutcome(
      results: results ?? this.results,
      locationQuality: locationQuality ?? this.locationQuality,
      time: time,
      mapsLink: mapsLink ?? this.mapsLink,
      accuracyMeters: accuracyMeters ?? this.accuracyMeters,
      followUpSent: followUpSent ?? this.followUpSent,
      refiningLocation: refiningLocation ?? this.refiningLocation,
    );
  }
}
