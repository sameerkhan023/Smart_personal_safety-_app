import 'dart:convert';

class UserProfileModel {
  final String name;

  const UserProfileModel({required this.name});

  Map<String, dynamic> toMap() => {'name': name};

  factory UserProfileModel.fromMap(Map<String, dynamic> map) {
    return UserProfileModel(name: (map['name'] ?? '').toString());
  }

  String toJson() => json.encode(toMap());

  factory UserProfileModel.fromJson(String source) =>
      UserProfileModel.fromMap(json.decode(source) as Map<String, dynamic>);
}
