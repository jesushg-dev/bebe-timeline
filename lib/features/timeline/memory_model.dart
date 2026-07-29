import 'package:cloud_firestore/cloud_firestore.dart';

class Comment {
  final String id;
  final String userId;
  final String userName;
  final String text;
  final DateTime timestamp;

  Comment({
    required this.id,
    required this.userId,
    required this.userName,
    required this.text,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'userName': userName,
      'text': text,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }

  factory Comment.fromMap(Map<String, dynamic> map) {
    return Comment(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      userName: map['userName'] ?? 'Unknown',
      text: map['text'] ?? '',
      timestamp: (map['timestamp'] as Timestamp).toDate(),
    );
  }
}

class Memory {
  final String id;
  final String babyId;
  final String driveFileId;
  final String fileName;
  final DateTime date;
  final String? type; // 'photo' or 'video'
  final String? notes;
  final String? milestone; // e.g. "First Smile"
  final Map<String, String> reactions; // userId: reactionType
  final List<Comment> comments;

  Memory({
    required this.id,
    required this.babyId,
    required this.driveFileId,
    required this.fileName,
    required this.date,
    this.type,
    this.notes,
    this.milestone,
    this.reactions = const {},
    this.comments = const [],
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
      'reactions': reactions,
      'comments': comments.map((c) => c.toMap()).toList(),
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
      reactions: Map<String, String>.from(map['reactions'] ?? {}),
      comments: (map['comments'] as List<dynamic>?)
              ?.map((c) => Comment.fromMap(c))
              .toList() ??
          [],
    );
  }
}
