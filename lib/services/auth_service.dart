import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';

import 'storage_service.dart';

class AuthService {
  static const Duration _authTimeout = Duration(seconds: 20);
  static const Duration _syncTimeout = Duration(seconds: 10);

  final FirebaseAuth _auth = FirebaseAuth.instance;

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authChanges => _auth.authStateChanges();

  Future<User> ensureUser() async =>
      _auth.currentUser ??
      (await _auth.signInAnonymously().timeout(_authTimeout)).user!;

  Future<void> registerOrLink({
    required String email,
    required String password,
  }) async {
    final credential = EmailAuthProvider.credential(
      email: email.trim(),
      password: password,
    );
    final User? user = _auth.currentUser;
    if (user == null) {
      await _auth
          .createUserWithEmailAndPassword(
            email: email.trim(),
            password: password,
          )
          .timeout(_authTimeout);
    } else if (user.isAnonymous) {
      await user.linkWithCredential(credential).timeout(_authTimeout);
    } else {
      throw FirebaseAuthException(
        code: 'already-registered',
        message: 'This device is already linked to an account.',
      );
    }
    await _synchronizeBestEffort();
  }

  Future<void> signIn({required String email, required String password}) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    ).timeout(_authTimeout);
    await _synchronizeBestEffort();
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  Future<void> _synchronizeBestEffort() async {
    try {
      await StorageService().synchronizeCurrentUser().timeout(_syncTimeout);
    } on TimeoutException {
      // Authentication succeeded. Local data remains available and can sync later.
    } on FirebaseException {
      // Do not block entry when Firestore is temporarily unavailable.
    }
  }
}
