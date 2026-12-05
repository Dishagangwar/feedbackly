import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../data/models.dart';

class AuthFailure implements Exception {
  const AuthFailure(this.message, {this.cancelled = false});

  final String message;
  final bool cancelled;

  @override
  String toString() => 'AuthFailure($message)';
}

abstract interface class AuthService {
  /// False when the build has no Firebase configuration.
  bool get isConfigured;

  DeviceOwner? get currentUser;

  Future<DeviceOwner> signInWithGoogle();

  Future<void> signOut();
}

class FirebaseAuthService implements AuthService {
  FirebaseAuthService({required this.isConfigured});

  @override
  final bool isConfigured;

  Future<void>? _googleReady;

  Future<void> _initGoogle() =>
      _googleReady ??= GoogleSignIn.instance.initialize();

  @override
  DeviceOwner? get currentUser {
    if (!isConfigured) return null;
    final user = FirebaseAuth.instance.currentUser;
    return user == null ? null : _toOwner(user);
  }

  @override
  Future<DeviceOwner> signInWithGoogle() async {
    if (!isConfigured) {
      throw const AuthFailure('Firebase is not configured for this build.');
    }
    try {
      await _initGoogle();
      final account = await GoogleSignIn.instance.authenticate();
      final credential = GoogleAuthProvider.credential(
        idToken: account.authentication.idToken,
      );
      final result = await FirebaseAuth.instance.signInWithCredential(
        credential,
      );
      return _toOwner(result.user!);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        // Android also reports "canceled" for a missing SHA-1 registration.
        throw const AuthFailure('Sign-in was cancelled.', cancelled: true);
      }
      _googleReady = null;
      throw AuthFailure('Google Sign-In failed (${e.code.name}).');
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(
        e.code == 'network-request-failed'
            ? 'No internet connection. Please try again.'
            : 'Sign-in failed (${e.code}).',
      );
    }
  }

  @override
  Future<void> signOut() async {
    if (!isConfigured) return;
    await FirebaseAuth.instance.signOut();
    await _initGoogle();
    await GoogleSignIn.instance.signOut();
  }

  DeviceOwner _toOwner(User user) => DeviceOwner(
    uid: user.uid,
    name: user.displayName ?? 'Device owner',
    email: user.email ?? '',
    photoUrl: user.photoURL,
  );
}
