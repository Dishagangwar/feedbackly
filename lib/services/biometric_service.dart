import 'package:local_auth/local_auth.dart';

sealed class VerificationResult {
  const VerificationResult();
}

class Verified extends VerificationResult {
  const Verified();
}

class NotVerified extends VerificationResult {
  const NotVerified(this.message);
  final String message;
}

abstract interface class BiometricService {
  Future<VerificationResult> verifyOwner(String reason);
}

/// Biometric with PIN/pattern/password fallback. Anything other than an explicit
/// success is treated as a refusal (fail closed).
class LocalBiometricService implements BiometricService {
  LocalBiometricService([LocalAuthentication? auth])
    : _auth = auth ?? LocalAuthentication();

  static const String _noLock =
      'Set up a screen lock or fingerprint in device settings to continue.';

  final LocalAuthentication _auth;

  @override
  Future<VerificationResult> verifyOwner(String reason) async {
    try {
      if (!await _auth.isDeviceSupported()) return const NotVerified(_noLock);
      final ok = await _auth.authenticate(
        localizedReason: reason,
        persistAcrossBackgrounding: true,
      );
      return ok ? const Verified() : const NotVerified('Verification failed.');
    } on LocalAuthException catch (e) {
      return NotVerified(switch (e.code) {
        LocalAuthExceptionCode.userCanceled ||
        LocalAuthExceptionCode.systemCanceled => 'Verification cancelled.',
        LocalAuthExceptionCode.noCredentialsSet => _noLock,
        LocalAuthExceptionCode.temporaryLockout ||
        LocalAuthExceptionCode.biometricLockout =>
          'Too many attempts. Unlock your device and try again.',
        _ => 'Could not verify identity (${e.code.name}).',
      });
    }
  }
}
