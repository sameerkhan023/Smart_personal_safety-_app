import 'package:shared_preferences/shared_preferences.dart';
import '../models/guardian_model.dart';
import '../models/user_profile_model.dart';

class PreferencesService {
  static const String _guardiansKey = 'saved_guardians_list';
  static const String _profileKey = 'user_profile_json';
  static const String _permissionsDoneKey = 'permissions_onboarding_done';
  static const String _profileSetupDoneKey = 'profile_setup_done';
  static const String _isLoggedInKey = 'is_logged_in';

  // ---------------- Guardians ----------------

  Future<void> saveGuardians(List<GuardianModel> guardians) async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> encodedList =
        guardians.map((guardian) => guardian.toJson()).toList();
    await prefs.setStringList(_guardiansKey, encodedList);
  }

  Future<List<GuardianModel>> loadGuardians() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String>? encodedList = prefs.getStringList(_guardiansKey);

    if (encodedList == null || encodedList.isEmpty) {
      return [];
    }

    final List<GuardianModel> result = [];
    for (final item in encodedList) {
      try {
        result.add(GuardianModel.fromJson(item));
      } catch (_) {
        // Skip a corrupted entry instead of crashing the whole app.
      }
    }
    return result;
  }

  // ---------------- Profile ----------------

  Future<void> saveProfile(UserProfileModel profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profileKey, profile.toJson());
  }

  Future<UserProfileModel?> loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final String? raw = prefs.getString(_profileKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return UserProfileModel.fromJson(raw);
    } catch (_) {
      return null;
    }
  }

  // ---------------- First-run flags & Auth ----------------

  Future<void> setPermissionsOnboardingDone(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_permissionsDoneKey, value);
  }

  Future<bool> isPermissionsOnboardingDone() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_permissionsDoneKey) ?? false;
  }

  Future<void> setLoggedIn(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_isLoggedInKey, value);
  }

  Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_isLoggedInKey) ?? false;
  }

  Future<void> setProfileSetupDone(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_profileSetupDoneKey, value);
  }

  Future<bool> isProfileSetupDone() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_profileSetupDoneKey) ?? false;
  }
}
