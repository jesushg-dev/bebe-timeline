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
      final snapshot = await _firestore
          .collection('memories')
          .where('babyId', isEqualTo: babyId)
          .orderBy('date', descending: true)
          .get();

      _memories = snapshot.docs
          .map((doc) => Memory.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      if (kDebugMode) {
        print('Error fetching memories: $e');
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addMemory(Memory memory) async {
    try {
      final docRef = await _firestore.collection('memories').add(memory.toMap());
      // Optionally insert into local list immediately for UI responsiveness
      // but fetchMemories is safer for consistency
      final newMemory = Memory(
          id: docRef.id,
          babyId: memory.babyId,
          driveFileId: memory.driveFileId,
          fileName: memory.fileName,
          date: memory.date,
          type: memory.type,
          notes: memory.notes);
      _memories.insert(0, newMemory);
      notifyListeners();
    } catch (e) {
      if (kDebugMode) {
        print('Error adding memory: $e');
      }
      rethrow;
    }
  }
}
