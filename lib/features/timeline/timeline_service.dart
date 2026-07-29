import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'memory_model.dart';
import '../profile/baby_model.dart';

class TimelineService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<Memory> _memories = [];
  bool _isLoading = false;

  List<Memory> get memories => _memories;
  bool get isLoading => _isLoading;

  Future<void> fetchMemories(String babyId) async {
    _isLoading = true;
    notifyListeners();

    try {
      // Attempt migration of legacy memories first
      await _migrateLegacyMemories(babyId);

      final snapshot = await _firestore
          .collection('babies')
          .doc(babyId)
          .collection('memories')
          .orderBy('date', descending: true)
          .get();

      _memories = snapshot.docs
          .map((doc) => Memory.fromMap(doc.data(), doc.id))
          .toList();
      
      if (kDebugMode) {
        print('Fetched ${_memories.length} memories for baby $babyId');
        if (_memories.isNotEmpty) {
          print('Most recent memory date: ${_memories.first.date}');
          print('Oldest memory date: ${_memories.last.date}');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error fetching memories: $e');
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Migrates memories from the root 'memories' collection to 'babies/{babyId}/memories'
  Future<void> _migrateLegacyMemories(String babyId) async {
    try {
      final legacyQuery = await _firestore
          .collection('memories')
          .where('babyId', isEqualTo: babyId)
          .get();

      if (legacyQuery.docs.isNotEmpty) {
        final batch = _firestore.batch();
        
        for (final doc in legacyQuery.docs) {
          final newRef = _firestore
              .collection('babies')
              .doc(babyId)
              .collection('memories')
              .doc(doc.id);
          
          batch.set(newRef, doc.data());
          batch.delete(doc.reference);
        }

        await batch.commit();
        if (kDebugMode) {
          print('Migrated ${legacyQuery.docs.length} legacy memories for baby $babyId');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error migrating legacy memories: $e');
      }
    }
  }

  Future<void> addMemory(Memory memory) async {
    try {
      final docRef = await _firestore
          .collection('babies')
          .doc(memory.babyId)
          .collection('memories')
          .add(memory.toMap());
      
      // Update local list
      final newMemory = Memory(
          id: docRef.id,
          babyId: memory.babyId,
          driveFileId: memory.driveFileId,
          fileName: memory.fileName,
          date: memory.date,
          type: memory.type,
          notes: memory.notes,
          milestone: memory.milestone); // Ensure milestone is passed if present
      
      // Insert at beginning as we sort descending
      _memories.insert(0, newMemory);
      notifyListeners();
    } catch (e) {
      if (kDebugMode) {
        print('Error adding memory: $e');
      }
      rethrow;
    }
  }
  Future<void> addReaction(String babyId, String memoryId, String userId, String reactionType) async {
    try {
      final memoryIndex = _memories.indexWhere((m) => m.id == memoryId);
      if (memoryIndex == -1) return;

      final memory = _memories[memoryIndex];
      final Map<String, String> newReactions = Map.from(memory.reactions);
      
      // Toggle logic: if clicking same reaction, remove it. Else update it.
      if (newReactions[userId] == reactionType) {
        newReactions.remove(userId);
      } else {
        newReactions[userId] = reactionType;
      }

      // Optimistic update
      _memories[memoryIndex] = Memory(
        id: memory.id,
        babyId: memory.babyId,
        driveFileId: memory.driveFileId,
        fileName: memory.fileName,
        date: memory.date,
        type: memory.type,
        notes: memory.notes,
        milestone: memory.milestone,
        reactions: newReactions,
        comments: memory.comments,
      );
      notifyListeners();

      // Firestore update
      await _firestore
          .collection('babies')
          .doc(babyId)
          .collection('memories')
          .doc(memoryId)
          .update({'reactions': newReactions});

    } catch (e) {
      if (kDebugMode) {
        print('Error adding reaction: $e');
      }
      // Revert optimization if needed (omitted for brevity)
    }
  }

  Future<void> addComment(String babyId, String memoryId, Comment comment) async {
    try {
      final memoryIndex = _memories.indexWhere((m) => m.id == memoryId);
      if (memoryIndex == -1) return;

      final memory = _memories[memoryIndex];
      final List<Comment> newComments = List.from(memory.comments)..add(comment);

      // Optimistic update
      _memories[memoryIndex] = Memory(
        id: memory.id,
        babyId: memory.babyId,
        driveFileId: memory.driveFileId,
        fileName: memory.fileName,
        date: memory.date,
        type: memory.type,
        notes: memory.notes,
        milestone: memory.milestone,
        reactions: memory.reactions,
        comments: newComments,
      );
      notifyListeners();

      // Firestore update
      await _firestore
          .collection('babies')
          .doc(babyId)
          .collection('memories')
          .doc(memoryId)
          .update({
        'comments': FieldValue.arrayUnion([comment.toMap()])
      });

    } catch (e) {
      if (kDebugMode) {
        print('Error adding comment: $e');
      }
    }
  }
}
