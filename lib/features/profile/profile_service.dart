import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'baby_model.dart';
import '../auth/auth_service.dart';

class ProfileService extends ChangeNotifier {
  AuthService _authService;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  Baby? _currentBaby;

  ProfileService(this._authService);

  void update(AuthService auth) {
    _authService = auth;
    notifyListeners();
  }

  Baby? get currentBaby => _currentBaby;

  Future<void> fetchBabyProfile() async {
    final user = _authService.firebaseUser;
    if (user == null) return;

    try {
      final snapshot = await _firestore
          .collection('babies')
          .where('parentId', isEqualTo: user.uid)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        _currentBaby = Baby.fromMap(snapshot.docs.first.data(), snapshot.docs.first.id);
        notifyListeners();
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error fetching baby profile: $e');
      }
    }
  }

  Future<void> createBabyProfile(String name, DateTime birthDate) async {
    final user = _authService.firebaseUser;
    if (user == null) return;

    try {
      final docRef = await _firestore.collection('babies').add({
        'name': name,
        'birthDate': Timestamp.fromDate(birthDate),
        'parentId': user.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });

      _currentBaby = Baby(
        id: docRef.id,
        name: name,
        birthDate: birthDate,
        parentId: user.uid,
      );
      notifyListeners();
    } catch (e) {
      if (kDebugMode) {
        print('Error creating baby profile: $e');
      }
      rethrow;
    }
  }
}
