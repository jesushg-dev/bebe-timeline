import 'package:cloud_firestore/cloud_firestore.dart';

class Memory {
  final String id;
  final String babyId;
  final String driveFileId;
  final String fileName;
  final DateTime date;
  final String? type; // 'photo' or 'video'
  final String? notes;
  final String? milestone; // e.g. "First Smile"

  Memory({
    required this.id,
    required this.babyId,
    required this.driveFileId,
    required this.fileName,
    required this.date,
    this.type,
    this.notes,
    this.milestone,
  });

  Map<String, dynamic> toMap() {
    return {
      'babyId': babyId,
      'driveFileId': driveFileId,
      'fileName': fileName,
      'date': Timestamp.fromDate(date),
      'type': type,
      'notes': notes,
      'milestone': milestone,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  factory Memory.fromMap(Map<String, dynamic> map, String documentId) {
    return Memory(
      id: documentId,
      babyId: map['babyId'] ?? '',
      driveFileId: map['driveFileId'] ?? '',
      fileName: map['fileName'] ?? '',
      date: (map['date'] as Timestamp).toDate(),
      type: map['type'],
      notes: map['notes'],
      milestone: map['milestone'],
    );
  }
}
