import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import '../core/constants/app_constants.dart';
import '../core/utils/permission_helper.dart';
import '../data/models/emergency_alert_model.dart';
import '../data/models/guardian_model.dart';
import '../services/communication/sms_service.dart';
import '../services/location/location_service.dart';

/// The ONE place where an SOS is started, cancelled and sent.
/// Button, shake, voice code word and wearable all call startCountdown().
///
/// Flow:
///   startCountdown -> (user can cancel) -> dispatch:
///     1. read last known location instantly
///     2. start a fresh GPS fix in the background
///     3. send SMS to ALL guardians immediately (per-guardian result)
///     4. when the accurate fix arrives, send ONE follow-up SMS (if useful)
class SosProvider extends ChangeNotifier {
  final LocationService _locationService = LocationService();
  final SmsService _smsService = SmsService();

  SosPhase _phase = SosPhase.idle;
  int _remainingSeconds = 0;
  int _totalSeconds = AppConstants.sosCountdownSeconds;
  Timer? _countdownTimer;

  String _stepMessage = '';
  SosOutcome? _outcome;
  SosTriggerSource _source = SosTriggerSource.button;
  bool _isRetrying = false;

  List<GuardianModel> _guardians = const [];
  String _userName = 'User';
  Position? _bestPosition;

  /// Bumped on every new SOS / cancel / reset so late async work from an
  /// old run never changes the UI of a new run.
  int _runId = 0;

  SosPhase get phase => _phase;
  int get remainingSeconds => _remainingSeconds;
  int get totalSeconds => _totalSeconds;
  String get stepMessage => _stepMessage;
  SosOutcome? get outcome => _outcome;
  SosTriggerSource get source => _source;
  bool get isRetrying => _isRetrying;
  bool get isActive =>
      _phase == SosPhase.countdown || _phase == SosPhase.sending;

  // ---------------- Start / cancel ----------------

  /// Returns false if there is no guardian or an SOS is already running.
  /// Pass seconds: 0 for an immediate send (no countdown).
  bool startCountdown({
    required List<GuardianModel> guardians,
    required String userName,
    SosTriggerSource source = SosTriggerSource.button,
    int? seconds,
  }) {
    if (guardians.isEmpty) return false;
    if (isActive) return false;

    _runId++;
    _guardians = List<GuardianModel>.from(guardians);
    _userName = userName.trim().isEmpty ? 'User' : userName.trim();
    _source = source;
    _outcome = null;
    _bestPosition = null;
    _isRetrying = false;
    _stepMessage = '';
    _totalSeconds = seconds ?? AppConstants.sosCountdownSeconds;
    _remainingSeconds = _totalSeconds;

    if (_totalSeconds <= 0) {
      unawaited(_dispatch(_runId));
      return true;
    }

    _phase = SosPhase.countdown;
    HapticFeedback.mediumImpact();

    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_phase != SosPhase.countdown) {
        timer.cancel();
        return;
      }
      _remainingSeconds--;
      if (_remainingSeconds <= 0) {
        timer.cancel();
        _countdownTimer = null;
        unawaited(_dispatch(_runId));
      } else {
        HapticFeedback.selectionClick();
        notifyListeners();
      }
    });

    notifyListeners();
    return true;
  }

  /// User pressed Cancel during the countdown. Nothing is sent.
  void cancel() {
    if (_phase != SosPhase.countdown) return;
    _countdownTimer?.cancel();
    _countdownTimer = null;
    _runId++;
    _phase = SosPhase.idle;
    _remainingSeconds = 0;
    HapticFeedback.lightImpact();
    notifyListeners();
  }

  /// User pressed "Send now" during the countdown.
  Future<void> sendNow() async {
    if (_phase != SosPhase.countdown) return;
    _countdownTimer?.cancel();
    _countdownTimer = null;
    await _dispatch(_runId);
  }

  /// Called when the user leaves the result screen.
  void reset() {
    if (_phase == SosPhase.sending) return;
    _countdownTimer?.cancel();
    _countdownTimer = null;
    _runId++;
    _phase = SosPhase.idle;
    _outcome = null;
    _isRetrying = false;
    _stepMessage = '';
    notifyListeners();
  }

  // ---------------- Dispatch ----------------

  Future<void> _dispatch(int run) async {
    _countdownTimer?.cancel();
    _countdownTimer = null;

    _phase = SosPhase.sending;
    _stepMessage = 'Preparing your alert...';
    HapticFeedback.heavyImpact();
    notifyListeners();

    final List<GuardianModel> guardians = _guardians;

    final bool supported = await _smsService.hasTelephony();
    final bool permitted = supported && await _smsService.isPermissionGranted();

    // 1 + 2: instant last-known location, GPS fix starts in the background.
    final Position? quick = await _locationService.getQuickLocation();
    final Future<Position?> accurateFuture =
        _locationService.getAccurateLocation();
    _bestPosition = quick;

    final LocationQuality quality =
        quick == null ? LocationQuality.unavailable : LocationQuality.lastKnown;

    // SMS not possible (no permission / unsupported device).
    if (!permitted) {
      final String code = supported ? 'NO_PERMISSION' : 'UNSUPPORTED';
      if (run == _runId) {
        _outcome = SosOutcome(
          results: guardians
              .map((g) => GuardianSendResult(
                    guardian: g,
                    success: false,
                    errorCode: code,
                  ))
              .toList(),
          locationQuality: quality,
          mapsLink: _linkFor(quick),
          accuracyMeters: quick?.accuracy,
          time: DateTime.now(),
        );
        _phase = SosPhase.finished;
        _stepMessage = '';
        notifyListeners();
      }
      // Keep the GPS fix for the manual SMS fallback / retry.
      final Position? lateFix = await accurateFuture;
      if (lateFix != null) _bestPosition = lateFix;
      return;
    }

    // 3: send to everyone right now.
    _stepMessage = 'Sending SMS to ${guardians.length} guardian(s)...';
    notifyListeners();

    final List<SimInfo> sims = await _smsService.getActiveSims();
    final String firstMessage = _buildMessage(quick, isUpdate: false);
    final List<GuardianSendResult> results = await _smsService.sendToAll(
      guardians: guardians,
      message: firstMessage,
      sims: sims,
    );
    final bool anySent = results.any((r) => r.success);

    if (run == _runId) {
      _outcome = SosOutcome(
        results: results,
        locationQuality: quality,
        mapsLink: _linkFor(quick),
        accuracyMeters: quick?.accuracy,
        refiningLocation: true,
        time: DateTime.now(),
      );
      _phase = SosPhase.finished;
      _stepMessage = '';
      HapticFeedback.heavyImpact();
      notifyListeners();
    }

    // 4: follow-up with the accurate GPS fix.
    final Position? accurate = await accurateFuture;

    bool followUpSent = false;
    LocationQuality finalQuality = quality;
    String? finalLink = _linkFor(quick);
    double? finalAccuracy = quick?.accuracy;

    if (accurate != null) {
      _bestPosition = accurate;
      finalQuality = LocationQuality.exact;
      finalLink = _linkFor(accurate);
      finalAccuracy = accurate.accuracy;

      if (anySent && _shouldSendUpdate(quick, accurate)) {
        final List<GuardianModel> reached =
            results.where((r) => r.success).map((r) => r.guardian).toList();
        final List<GuardianSendResult> updateResults =
            await _smsService.sendToAll(
          guardians: reached,
          message: _buildMessage(accurate, isUpdate: true),
          sims: sims,
        );
        followUpSent = updateResults.any((r) => r.success);
      }
    }

    final SosOutcome? current = _outcome;
    if (run == _runId && current != null) {
      _outcome = current.copyWith(
        locationQuality: finalQuality,
        mapsLink: finalLink,
        accuracyMeters: finalAccuracy,
        followUpSent: followUpSent,
        refiningLocation: false,
      );
      notifyListeners();
    }
  }

  // ---------------- Retry / permission ----------------

  /// Re-sends only to guardians whose SMS failed.
  Future<void> retryFailed() async {
    final SosOutcome? current = _outcome;
    if (current == null || _isRetrying || _phase != SosPhase.finished) return;

    final List<GuardianModel> failed =
        current.results.where((r) => !r.success).map((r) => r.guardian).toList();
    if (failed.isEmpty) return;

    _isRetrying = true;
    notifyListeners();
    final int run = _runId;

    final bool supported = await _smsService.hasTelephony();
    final bool permitted = supported && await _smsService.isPermissionGranted();

    _bestPosition ??= await _locationService.getQuickLocation();

    List<GuardianSendResult> newResults;
    if (!permitted) {
      final String code = supported ? 'NO_PERMISSION' : 'UNSUPPORTED';
      newResults = failed
          .map((g) =>
              GuardianSendResult(guardian: g, success: false, errorCode: code))
          .toList();
    } else {
      final List<SimInfo> sims = await _smsService.getActiveSims();
      newResults = await _smsService.sendToAll(
        guardians: failed,
        message: _buildMessage(_bestPosition, isUpdate: false),
        sims: sims,
      );
    }

    _isRetrying = false;

    final SosOutcome? latest = _outcome;
    if (run == _runId && latest != null) {
      final List<GuardianSendResult> merged = latest.results.map((old) {
        for (final GuardianSendResult fresh in newResults) {
          if (fresh.guardian.id == old.guardian.id) return fresh;
        }
        return old;
      }).toList();
      _outcome = latest.copyWith(results: merged);
    }
    notifyListeners();
  }

  /// Asks for SMS permission (user tapped a button), then retries.
  Future<void> requestSmsAndRetry() async {
    final PermissionStatus status = await PermissionHelper.requestSms();
    if (status.isPermanentlyDenied) {
      await PermissionHelper.openSettings();
      notifyListeners();
      return;
    }
    if (status.isGranted) {
      await retryFailed();
    } else {
      notifyListeners();
    }
  }

  /// Message text for the manual "send via SMS app" fallback.
  String buildFallbackMessage() => _buildMessage(_bestPosition, isUpdate: false);

  // ---------------- Helpers ----------------

  String? _linkFor(Position? p) =>
      p == null ? null : _locationService.buildGoogleMapsLink(p);

  String _buildMessage(Position? p, {required bool isUpdate}) {
    final Duration? age = p == null ? null : _locationService.ageOf(p);
    return _smsService.buildEmergencyMessage(
      userName: _userName,
      mapsLink: _linkFor(p),
      accuracyMeters: p?.accuracy,
      ageMinutes: age?.inMinutes,
      isUpdate: isUpdate,
    );
  }

  bool _shouldSendUpdate(Position? quick, Position accurate) {
    if (quick == null) return true;

    final Duration? age = _locationService.ageOf(quick);
    if (age != null && age.inMinutes >= AppConstants.staleLocationMinutes) {
      return true;
    }

    final double distance = Geolocator.distanceBetween(
      quick.latitude,
      quick.longitude,
      accurate.latitude,
      accurate.longitude,
    );
    return distance > AppConstants.followUpDistanceMeters;
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }
}
