import 'dart:convert';

class GuardianModel {
  final String id;
  final String name;
  final String phoneNumber;
  final String relation;

  const GuardianModel({
    required this.id,
    required this.name,
    required this.phoneNumber,
    this.relation = 'Guardian',
  });

  GuardianModel copyWith({
    String? name,
    String? phoneNumber,
    String? relation,
  }) {
    return GuardianModel(
      id: id,
      name: name ?? this.name,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      relation: relation ?? this.relation,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phoneNumber': phoneNumber,
      'relation': relation,
    };
  }

  factory GuardianModel.fromMap(Map<String, dynamic> map) {
    return GuardianModel(
      id: (map['id'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      phoneNumber: (map['phoneNumber'] ?? '').toString(),
      relation: (map['relation'] ?? 'Guardian').toString(),
    );
  }

  String toJson() => json.encode(toMap());

  factory GuardianModel.fromJson(String source) =>
      GuardianModel.fromMap(json.decode(source) as Map<String, dynamic>);
}
