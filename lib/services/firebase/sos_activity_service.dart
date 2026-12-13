
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';

import '../../data/models/sos_activity_model.dart';

class SOSActivityService {
  final FirebaseDatabase _database;
  final FirebaseAuth _auth;

  SOSActivityService({
    FirebaseDatabase? database,
    FirebaseAuth? auth,
  })  : _database = database ?? FirebaseDatabase.instance,
        _auth = auth ?? FirebaseAuth.instance;

  String? get currentUid => _auth.currentUser?.uid;

  String? _validUid(String requestedUid) {
    final actualUid = currentUid;

    if (actualUid == null || actualUid.isEmpty) {
      return null;
    }

    if (requestedUid.isNotEmpty && requestedUid != actualUid) {
      return null;
    }

    return actualUid;
  }

  DatabaseReference _activitiesRef(String uid) =>
      _database.ref('users/$uid/sos_activities');

  Future<String?> saveSOSActivity(
      SOSActivityModel activity,
      ) async {
    final uid = _validUid(activity.userId);

    if (uid == null) {
      if (kDebugMode) {
        debugPrint(
          'SOS activity not saved: no matching signed-in UID.',
        );
      }
      return null;
    }

    try {
      final activityId = activity.activityId.isNotEmpty
          ? activity.activityId
          : (_activitiesRef(uid).push().key ??
          DateTime.now().microsecondsSinceEpoch.toString());

      final record = activity.copyWith(
        activityId: activityId,
        userId: uid,
      ).toMap();

      // Realtime Database does not store null child values.
      record.removeWhere((key, value) => value == null);

      await _activitiesRef(uid)
          .child(activityId)
          .set(record);

      return activityId;
    } catch (e, stack) {
      if (kDebugMode) {
        debugPrint('SOS activity save failed: $e\n$stack');
      }
      return null;
    }
  }

  Future<void> updateSmsDeliveryStatus(
      String userId,
      String activityId,
      String status, {
        List<SOSGuardianSnapshot>? updatedGuardians,
      }) async {
    final uid = _validUid(userId);

    if (uid == null || activityId.isEmpty) return;

    final updates = <String, dynamic>{
      'smsDeliveryStatus': status,
    };

    if (updatedGuardians != null) {
      updates['guardians'] =
          updatedGuardians.map((g) => g.toMap()).toList();
    }

    try {
      await _activitiesRef(uid)
          .child(activityId)
          .update(updates);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('SMS status update failed: $e');
      }
    }
  }

  Future<void> updateSosStatus(
      String userId,
      String activityId,
      String status,
      ) async {
    final uid = _validUid(userId);

    if (uid == null || activityId.isEmpty) return;

    try {
      await _activitiesRef(uid)
          .child(activityId)
          .update({'sosStatus': status});
    } catch (e) {
      if (kDebugMode) {
        debugPrint('SOS status update failed: $e');
      }
    }
  }

  Future<List<SOSActivityModel>> fetchUserSOSHistory(
      String userId,
      ) async {
    final uid = _validUid(userId);

    if (uid == null) return [];

    try {
      final snapshot = await _activitiesRef(uid).get();
      final raw = snapshot.value;

      if (raw is! Map) return [];

      final list = <SOSActivityModel>[];

      raw.forEach((key, value) {
        if (value is Map) {
          final map = Map<dynamic, dynamic>.from(value);
          map['activityId'] ??= key.toString();

          try {
            list.add(SOSActivityModel.fromMap(map));
          } catch (_) {}
        }
      });

      list.sort(
            (a, b) => b.timestamp.compareTo(a.timestamp),
      );

      return list;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('SOS history fetch failed: $e');
      }
      return [];
    }
  }

  Future<SOSActivityModel?> fetchSOSActivity(
      String userId,
      String activityId,
      ) async {
    final uid = _validUid(userId);

    if (uid == null || activityId.isEmpty) return null;

    try {
      final snapshot =
      await _activitiesRef(uid).child(activityId).get();

      if (snapshot.value is Map) {
        return SOSActivityModel.fromMap(
          Map<dynamic, dynamic>.from(
            snapshot.value as Map,
          ),
        );
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('SOS record fetch failed: $e');
      }
    }

    return null;
  }

  Stream<List<SOSActivityModel>> listenToSOSActivities(
      String userId,
      ) {
    final uid = _validUid(userId);

    if (uid == null) {
      return const Stream.empty();
    }

    return _activitiesRef(uid).onValue.map((event) {
      final raw = event.snapshot.value;

      if (raw is! Map) return <SOSActivityModel>[];

      final list = <SOSActivityModel>[];

      raw.forEach((key, value) {
        if (value is Map) {
          final map = Map<dynamic, dynamic>.from(value);
          map['activityId'] ??= key.toString();

          try {
            list.add(SOSActivityModel.fromMap(map));
          } catch (_) {}
        }
      });

      list.sort(
            (a, b) => b.timestamp.compareTo(a.timestamp),
      );

      return list;
    });
  }
}
