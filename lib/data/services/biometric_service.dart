import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

/// Manages Face ID / Biometric authentication across the app.
///
/// Behavior on devices without usable credentials is deliberately
/// **fail-open**: [authenticate] returns `true` when the device cannot
/// perform authentication at all (no biometrics enrolled *and* no screen
/// lock). Failing closed there would lock the user out of their own data
/// permanently, since there would be no way to ever satisfy the prompt.
class BiometricService {
  BiometricService._internal();

  static final BiometricService instance = BiometricService._internal();

  final LocalAuthentication _auth = LocalAuthentication();

  /// Whether the device can currently authenticate the user — biometric
  /// hardware with something enrolled, or at least a device screen lock
  /// (PIN / pattern / passcode) that [authenticate] can fall back to.
  ///
  /// Returns `false` on platform errors so callers can treat "unknown"
  /// the same as "unsupported".
  Future<bool> isBiometricAvailable() async {
    try {
      final canAuthenticateWithBiometrics = await _auth.canCheckBiometrics;
      final isDeviceSupported = await _auth.isDeviceSupported();
      return canAuthenticateWithBiometrics || isDeviceSupported;
    } catch (_) {
      return false;
    }
  }

  /// Returns available biometric hardware types (e.g. face, fingerprint).
  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _auth.getAvailableBiometrics();
    } catch (_) {
      return [];
    }
  }

  /// Triggers authentication (Face ID / Fingerprint / device passcode).
  ///
  /// Returns `true` only when the user authenticated successfully — or when
  /// the device is unable to authenticate at all (see class docs). All other
  /// outcomes (user cancelled, lockout, transient platform errors) return
  /// `false` so callers can keep the app locked / leave the setting alone.
  Future<bool> authenticate({
    String reason = 'Authenticate to unlock My Money',
  }) async {
    if (reason.trim().isEmpty) {
      reason = 'Authenticate to unlock My Money';
    }
    try {
      final available = await isBiometricAvailable();
      if (!available) return true; // Nothing to prompt with — fail open.

      return await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false, // Allow PIN/pattern/passcode as a fallback.
          useErrorDialogs: true,
        ),
      );
    } on PlatformException catch (_) {
      return false;
    } catch (_) {
      return false;
    }
  }
}
