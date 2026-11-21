import 'package:flutter/foundation.dart';
import '../data/local/preferences_service.dart';
import '../data/models/user_profile_model.dart';

/// Holds the user's profile (name used in the SOS SMS) and first-run flags.
class AuthProfileProvider extends ChangeNotifier {
  final PreferencesService _preferencesService = PreferencesService();

  UserProfileModel? _profile;
  bool _permissionsOnboardingDone = false;
  bool _isLoaded = false;

  UserProfileModel? get profile => _profile;
  bool get isLoaded => _isLoaded;
  bool get permissionsOnboardingDone => _permissionsOnboardingDone;

  bool get hasProfile {
    final UserProfileModel? p = _profile;
    return p != null && p.name.trim().isNotEmpty;
  }

  /// Name written in the alert SMS.
  String get displayName {
    final UserProfileModel? p = _profile;
    if (p == null || p.name.trim().isEmpty) return 'User';
    return p.name.trim();
  }

  Future<void> load() async {
    _profile = await _preferencesService.loadProfile();
    _permissionsOnboardingDone =
        await _preferencesService.isPermissionsOnboardingDone();
    _isLoaded = true;
    notifyListeners();
  }

  Future<void> saveName(String name) async {
    final UserProfileModel updated = UserProfileModel(name: name.trim());
    _profile = updated;
    await _preferencesService.saveProfile(updated);
    notifyListeners();
  }

  Future<void> markPermissionsOnboardingDone() async {
    _permissionsOnboardingDone = true;
    await _preferencesService.setPermissionsOnboardingDone(true);
    notifyListeners();
  }
}
