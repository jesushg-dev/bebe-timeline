import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart';

class AuthService extends ChangeNotifier {
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: [
      'email',
      'https://www.googleapis.com/auth/drive.file', // Scope for Drive access
    ],
  );
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;

  GoogleSignInAccount? _currentUser;
  User? _firebaseUser;

  GoogleSignInAccount? get currentUser => _currentUser;
  User? get firebaseUser => _firebaseUser;
  GoogleSignIn get googleSignIn => _googleSignIn;

  Future<Map<String, String>> get authHeaders async {
    return await _currentUser?.authHeaders ?? {};
  }

  AuthService() {
    _googleSignIn.onCurrentUserChanged.listen((GoogleSignInAccount? account) {
      _currentUser = account;
      notifyListeners();
      if (account != null) {
        _authenticateWithFirebase(account);
      }
    });
    _googleSignIn.signInSilently();
    
    _firebaseAuth.authStateChanges().listen((User? user) {
      _firebaseUser = user;
      notifyListeners();
    });
  }

  Future<void> signIn() async {
    try {
      await _googleSignIn.signIn();
    } catch (error) {
      if (kDebugMode) {
        print('Google Sign-In failed: $error');
      }
    }
  }

  Future<void> signOut() async {
    await _googleSignIn.disconnect();
    await _firebaseAuth.signOut();
  }

  Future<void> _authenticateWithFirebase(GoogleSignInAccount googleUser) async {
    try {
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      await _firebaseAuth.signInWithCredential(credential);
    } catch (e) {
      if (kDebugMode) {
        print('Firebase Auth failed: $e');
      }
    }
  }
}
