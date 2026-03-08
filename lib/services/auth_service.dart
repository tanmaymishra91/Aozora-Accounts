import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Auth change user stream
  Stream<User?> get user => _auth.authStateChanges();

  // Sign in with email & password
  Future<UserCredential?> signInWithEmail(String email, String password) async {
    try {
      return await _auth.signInWithEmailAndPassword(email: email, password: password);
    } catch (e) {
      debugPrint(e.toString());
      return null;
    }
  }

  // Register with email & password
  Future<UserCredential?> registerWithEmail(String email, String password) async {
    try {
      return await _auth.createUserWithEmailAndPassword(email: email, password: password);
    } catch (e) {
      debugPrint(e.toString());
      return null;
    }
  }

  // Sign in with Google using specific Client IDs
  Future<UserCredential?> signInWithGoogle() async {
    try {
      if (kIsWeb) {
        // Secure Web popup using explicit OAuth client ID
        final GoogleAuthProvider googleProvider = GoogleAuthProvider();
        googleProvider.addScope('email');
        googleProvider.addScope('profile');
        googleProvider.setCustomParameters({
          'client_id': '274726418465-n4cmla8fdtug0crvrm37ql5blf96c2ic.apps.googleusercontent.com',
        });
        return await _auth.signInWithPopup(googleProvider);
      } else {
        // Native platforms (Android/iOS) using google_sign_in plugin
        final String clientId = defaultTargetPlatform == TargetPlatform.iOS
            ? '274726418465-queslemetpt1u2f07i5v31up02mu9srq.apps.googleusercontent.com'
            : '274726418465-9ep6fidh245omk5aussk5oam7uhra3ca.apps.googleusercontent.com'; // Android client ID provided by user

        // For Firebase auth on Android, we also need the Web Client ID as serverClientId to get the ID Token.
        final GoogleSignIn googleSignIn = GoogleSignIn(
          clientId: clientId,
          serverClientId: '274726418465-n4cmla8fdtug0crvrm37ql5blf96c2ic.apps.googleusercontent.com',
        );

        final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
        if (googleUser == null) return null; // Aborted by user

        final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
        final OAuthCredential credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );
        final userCredential = await _auth.signInWithCredential(credential);
        return userCredential;
      }
    } catch (e) {
      debugPrint('Google Sign-In error: $e');
      return null;
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  // Reset password
  Future<bool> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      return true;
    } catch (e) {
      debugPrint('Reset password error: $e');
      return false;
    }
  }
}
