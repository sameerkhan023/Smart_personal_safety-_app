import 'dart:convert';

/// Snapshot of guardian info stored inside an SOS activity record.
class SOSGuardianSnapshot {
  final String id;
  final String name;
  final String phoneNumber;
  final String relation;
  final String deliveryStatus;
  final String errorCode;

  const SOSGuardianSnapshot({
    required this.id,
    required this.name,
    required this.phoneNumber,
    this.relation = 'Guardian',
    this.deliveryStatus = 'pending',
    this.errorCode = 'OK',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phoneNumber': phoneNumber,
      'relation': relation,
      'deliveryStatus': deliveryStatus,
      'errorCode': errorCode,
    };
  }

  factory SOSGuardianSnapshot.fromMap(Map<dynamic, dynamic> map) {
    return SOSGuardianSnapshot(
      id: (map['id'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      phoneNumber: (map['phoneNumber'] ?? '').toString(),
      relation: (map['relation'] ?? 'Guardian').toString(),
      deliveryStatus: (map['deliveryStatus'] ?? 'pending').toString(),
      errorCode: (map['errorCode'] ?? 'OK').toString(),
    );
  }

  SOSGuardianSnapshot copyWith({
    String? deliveryStatus,
    String? errorCode,
  }) {
    return SOSGuardianSnapshot(
      id: id,
      name: name,
      phoneNumber: phoneNumber,
      relation: relation,
      deliveryStatus: deliveryStatus ?? this.deliveryStatus,
      errorCode: errorCode ?? this.errorCode,
    );
  }
}

/// Represents an SOS Activity record saved in Firebase Realtime Database
/// under `/users/{uid}/sos_activities/{activityId}`.
class SOSActivityModel {
  final String activityId;
  final String userId;
  final String userName;
  final String activityType;
  final DateTime timestamp;
  final double? latitude;
  final double? longitude;
  final String? googleMapsLink;
  final String? emergencyMessage;
  final List<SOSGuardianSnapshot> guardians;
  final String smsDeliveryStatus; // 'pending', 'sent', 'failed', 'partially_sent', 'unknown'
  final String sosStatus; // 'active', 'resolved', 'cancelled'

  const SOSActivityModel({
    required this.activityId,
    required this.userId,
    required this.userName,
    this.activityType = 'SOS_TRIGGERED',
    required this.timestamp,
    this.latitude,
    this.longitude,
    this.googleMapsLink,
    this.emergencyMessage,
    this.guardians = const [],
    this.smsDeliveryStatus = 'pending',
    this.sosStatus = 'active',
  });

  Map<String, dynamic> toMap() {
    return {
      'activityId': activityId,
      'userId': userId,
      'userName': userName,
      'activityType': activityType,
      'timestamp': timestamp.toIso8601String(),
      'timestampMillis': timestamp.millisecondsSinceEpoch,
      'latitude': latitude,
      'longitude': longitude,
      'googleMapsLink': googleMapsLink,
      'emergencyMessage': emergencyMessage,
      'guardians': guardians.map((g) => g.toMap()).toList(),
      'smsDeliveryStatus': smsDeliveryStatus,
      'sosStatus': sosStatus,
    };
  }

  factory SOSActivityModel.fromMap(Map<dynamic, dynamic> map) {
    DateTime parsedTime = DateTime.now();
    if (map['timestampMillis'] is num) {
      parsedTime = DateTime.fromMillisecondsSinceEpoch(
        (map['timestampMillis'] as num).toInt(),
      );
    } else if (map['timestamp'] != null) {
      try {
        parsedTime = DateTime.parse(map['timestamp'].toString());
      } catch (_) {}
    }

    final List<SOSGuardianSnapshot> guardianList = [];
    if (map['guardians'] != null && map['guardians'] is List) {
      for (final item in (map['guardians'] as List)) {
        if (item is Map) {
          guardianList.add(SOSGuardianSnapshot.fromMap(item));
        }
      }
    }

    return SOSActivityModel(
      activityId: (map['activityId'] ?? '').toString(),
      userId: (map['userId'] ?? '').toString(),
      userName: (map['userName'] ?? 'User').toString(),
      activityType: (map['activityType'] ?? 'SOS_TRIGGERED').toString(),
      timestamp: parsedTime,
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      googleMapsLink: map['googleMapsLink']?.toString(),
      emergencyMessage: map['emergencyMessage']?.toString(),
      guardians: guardianList,
      smsDeliveryStatus: (map['smsDeliveryStatus'] ?? 'pending').toString(),
      sosStatus: (map['sosStatus'] ?? 'active').toString(),
    );
  }

  String toJson() => json.encode(toMap());

  factory SOSActivityModel.fromJson(String source) =>
      SOSActivityModel.fromMap(json.decode(source) as Map<String, dynamic>);

  SOSActivityModel copyWith({
    String? activityId,
    String? userId,
    String? userName,
    String? activityType,
    DateTime? timestamp,
    double? latitude,
    double? longitude,
    String? googleMapsLink,
    String? emergencyMessage,
    List<SOSGuardianSnapshot>? guardians,
    String? smsDeliveryStatus,
    String? sosStatus,
  }) {
    return SOSActivityModel(
      activityId: activityId ?? this.activityId,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      activityType: activityType ?? this.activityType,
      timestamp: timestamp ?? this.timestamp,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      googleMapsLink: googleMapsLink ?? this.googleMapsLink,
      emergencyMessage: emergencyMessage ?? this.emergencyMessage,
      guardians: guardians ?? this.guardians,
      smsDeliveryStatus: smsDeliveryStatus ?? this.smsDeliveryStatus,
      sosStatus: sosStatus ?? this.sosStatus,
    );
  }
}
