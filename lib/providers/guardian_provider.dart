import 'package:flutter/material.dart';
import '../core/constants/app_constants.dart';
import '../core/utils/phone_helper.dart';
import '../data/local/preferences_service.dart';
import '../data/models/guardian_model.dart';
import '../services/firebase/guardian_db_service.dart';

class GuardianProvider extends ChangeNotifier {
  final PreferencesService _preferencesService = PreferencesService();
  final GuardianDbService _guardianDb = GuardianDbService();

  List<GuardianModel> _guardians = [];
  bool _isLoading = false;
  bool _hasLoaded = false;

  List<GuardianModel> get guardians => List.unmodifiable(_guardians);
  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  bool get canAddMore => _guardians.length < AppConstants.maxGuardians;

  Future<void> loadGuardians() async {
    // Only show the loading spinner the first time (no flicker later).
    if (!_hasLoaded) {
      _isLoading = true;
      notifyListeners();
    }

    _guardians = await _preferencesService.loadGuardians();

    _isLoading = false;
    _hasLoaded = true;
    notifyListeners();
  }

  bool _isDuplicate(String phone, {String? exceptId}) {
    return _guardians.any(
          (g) => g.id != exceptId && PhoneHelper.isSameNumber(g.phoneNumber, phone),
    );
  }

  /// Returns null on success, or a user-friendly error message.
  Future<String?> addGuardian({
    required String name,
    required String phoneNumber,
    String relation = 'Guardian',
  }) async {
    final String normalized = PhoneHelper.normalize(phoneNumber);

    if (name.trim().isEmpty) return 'Please enter the guardian name.';
    if (!PhoneHelper.isValid(normalized)) {
      return 'Enter a valid number, e.g. 03001234567 or +923001234567.';
    }
    if (!canAddMore) {
      return 'You can save up to ${AppConstants.maxGuardians} guardians.';
    }
    if (_isDuplicate(normalized)) {
      return 'This number is already saved as a guardian.';
    }

    _guardians.add(
      GuardianModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: name.trim(),
        phoneNumber: normalized,
        relation: relation.trim().isEmpty ? 'Guardian' : relation.trim(),
      ),
    );
    await _preferencesService.saveGuardians(_guardians);
    await _guardianDb.syncGuardians(_guardians);
    notifyListeners();
    return null;
  }

  /// Returns null on success, or a user-friendly error message.
  Future<String?> updateGuardian({
    required String id,
    required String name,
    required String phoneNumber,
    String relation = 'Guardian',
  }) async {
    final int index = _guardians.indexWhere((g) => g.id == id);
    if (index == -1) return 'This guardian no longer exists.';

    final String normalized = PhoneHelper.normalize(phoneNumber);

    if (name.trim().isEmpty) return 'Please enter the guardian name.';
    if (!PhoneHelper.isValid(normalized)) {
      return 'Enter a valid number, e.g. 03001234567 or +923001234567.';
    }
    if (_isDuplicate(normalized, exceptId: id)) {
      return 'This number is already saved as a guardian.';
    }

    _guardians[index] = _guardians[index].copyWith(
      name: name.trim(),
      phoneNumber: normalized,
      relation: relation.trim().isEmpty ? 'Guardian' : relation.trim(),
    );
    await _preferencesService.saveGuardians(_guardians);
    await _guardianDb.syncGuardians(_guardians);
    notifyListeners();
    return null;
  }

  Future<void> removeGuardian(String id) async {
    _guardians.removeWhere((guardian) => guardian.id == id);
    await _preferencesService.saveGuardians(_guardians);
    await _guardianDb.syncGuardians(_guardians);
    notifyListeners();
  }
}