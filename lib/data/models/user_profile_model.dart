import 'dart:convert';

class UserProfileModel {
  final String name;
  final String? phone;
  final String? city;
  final String? medicalNote;

  const UserProfileModel({
    required this.name,
    this.phone,
    this.city,
    this.medicalNote,
  });

  Map<String, dynamic> toMap() => {
        'name': name,
        if (phone != null) 'phone': phone,
        if (city != null) 'city': city,
        if (medicalNote != null) 'medicalNote': medicalNote,
      };

  factory UserProfileModel.fromMap(Map<String, dynamic> map) {
    return UserProfileModel(
      name: (map['name'] ?? '').toString(),
      phone: map['phone']?.toString(),
      city: map['city']?.toString(),
      medicalNote: map['medicalNote']?.toString(),
    );
  }

  String toJson() => json.encode(toMap());

  factory UserProfileModel.fromJson(String source) =>
      UserProfileModel.fromMap(json.decode(source) as Map<String, dynamic>);
}
