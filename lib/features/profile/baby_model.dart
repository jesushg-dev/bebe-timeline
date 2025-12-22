import 'package:cloud_firestore/cloud_firestore.dart';

class Baby {
  final String id;
  final String name;
  final DateTime birthDate;
  final String? profileImageUrl;
  final String parentId;

  Baby({
    required this.id,
    required this.name,
    required this.birthDate,
    required this.parentId,
    this.profileImageUrl,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'birthDate': Timestamp.fromDate(birthDate),
      'parentId': parentId,
      'profileImageUrl': profileImageUrl,
    };
  }

  factory Baby.fromMap(Map<String, dynamic> map, String documentId) {
    return Baby(
      id: documentId,
      name: map['name'] ?? '',
      birthDate: (map['birthDate'] as Timestamp).toDate(),
      parentId: map['parentId'] ?? '',
      profileImageUrl: map['profileImageUrl'],
    );
  }
}
