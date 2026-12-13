import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';

import '../../data/models/guardian_model.dart';

/// Guardians ko users/{uid}/guardians/{guardianId} mein save karta hai.
class GuardianDbService {
  final FirebaseDatabase _database;
  final FirebaseAuth _auth;

  GuardianDbService({FirebaseDatabase? database, FirebaseAuth? auth})
      : _database = database ?? FirebaseDatabase.instance,
        _auth = auth ?? FirebaseAuth.instance;

  /// Poori list ek saath overwrite karta hai (add / edit / delete teeno ke liye).
  Future<void> syncGuardians(List<GuardianModel> guardians) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      debugPrint('Guardians not synced: user signed in nahi hai.');
      return;
    }
    try {
      final map = {for (final g in guardians) g.id: g.toMap()};
      await _database.ref('users/$uid/guardians').set(map.isEmpty ? null : map);
    } catch (e) {
      debugPrint('Guardian sync failed: $e');
    }
  }
}