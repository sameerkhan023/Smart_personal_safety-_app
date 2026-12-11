import 'package:flutter/foundation.dart';
import '../data/local/preferences_service.dart';
import '../data/models/user_profile_model.dart';

/// Holds the user's profile (name used in the SOS SMS) and first-run flags.
class AuthProfileProvider extends ChangeNotifier {
  final PreferencesService _preferencesService = PreferencesService();

  UserProfileModel? _profile;
  bool _permissionsOnboardingDone = false;
  bool _profileSetupDone = false;
  bool _isLoggedIn = false;
  bool _isLoaded = false;

  UserProfileModel? get profile => _profile;
  bool get isLoaded => _isLoaded;
  bool get permissionsOnboardingDone => _permissionsOnboardingDone;
  bool get profileSetupDone => _profileSetupDone;
  bool get isLoggedIn => _isLoggedIn;

  bool get hasProfile {
    final UserProfileModel? p = _profile;
    return _profileSetupDone && p != null && p.name.trim().isNotEmpty;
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
    _profileSetupDone = await _preferencesService.isProfileSetupDone();
    _isLoggedIn = await _preferencesService.isLoggedIn();
    _isLoaded = true;
    notifyListeners();
  }

  Future<void> setLoggedIn(bool value) async {
    _isLoggedIn = value;
    await _preferencesService.setLoggedIn(value);
    notifyListeners();
  }

  Future<void> signOut() async {
    await setLoggedIn(false);
  }

  Future<void> prefillFromSignup(String name, String phone) async {
    final UserProfileModel updated = UserProfileModel(
      name: name.trim(),
      phone: phone.trim(),
      city: _profile?.city,
      medicalNote: _profile?.medicalNote,
    );
    _profile = updated;
    await _preferencesService.saveProfile(updated);
    notifyListeners();
  }

  Future<void> saveProfile({
    required String name,
    String? phone,
    String? city,
    String? medicalNote,
  }) async {
    final UserProfileModel updated = UserProfileModel(
      name: name.trim(),
      phone: phone?.trim(),
      city: city?.trim(),
      medicalNote: medicalNote?.trim(),
    );
    _profile = updated;
    _profileSetupDone = true;
    await _preferencesService.saveProfile(updated);
    await _preferencesService.setProfileSetupDone(true);
    notifyListeners();
  }

  Future<void> saveName(String name) async {
    await saveProfile(
      name: name,
      phone: _profile?.phone,
      city: _profile?.city,
      medicalNote: _profile?.medicalNote,
    );
  }

  Future<void> markPermissionsOnboardingDone() async {
    _permissionsOnboardingDone = true;
    await _preferencesService.setPermissionsOnboardingDone(true);
    notifyListeners();
  }
}
