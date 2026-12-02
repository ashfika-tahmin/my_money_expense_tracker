import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth_platform_interface/local_auth_platform_interface.dart';

import 'package:expense_tracker/data/services/biometric_service.dart';

/// Platform fake covering the outcomes [BiometricService] must handle.
class _FakeAuthPlatform extends LocalAuthPlatform {
  bool deviceSupported = true;
  bool biometricsEnrolled = true;
  bool authResult = true;
  bool throwOnAuthenticate = false;
  int authenticateCalls = 0;
  String? lastReason;

  @override
  Future<bool> deviceSupportsBiometrics() async => biometricsEnrolled;

  @override
  Future<bool> isDeviceSupported() async => deviceSupported;

  @override
  Future<List<BiometricType>> getEnrolledBiometrics() async =>
      const [BiometricType.face];

  @override
  Future<bool> authenticate({
    required String localizedReason,
    required Iterable<AuthMessages> authMessages,
    AuthenticationOptions options = const AuthenticationOptions(),
  }) {
    authenticateCalls++;
    lastReason = localizedReason;
    if (throwOnAuthenticate) {
      throw PlatformException(code: 'auth_error', message: 'boom');
    }
    return Future<bool>.value(authResult);
  }

  @override
  Future<bool> stopAuthentication() async => true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeAuthPlatform fake;
  final service = BiometricService.instance;

  setUp(() {
    fake = _FakeAuthPlatform();
    LocalAuthPlatform.instance = fake;
  });

  group('isBiometricAvailable', () {
    test('true when biometrics are enrolled', () async {
      expect(await service.isBiometricAvailable(), isTrue);
    });

    test('true when only a device screen lock exists', () async {
      fake.biometricsEnrolled = false;
      expect(await service.isBiometricAvailable(), isTrue);
    });

    test('false when the device can authenticate at all', () async {
      fake.biometricsEnrolled = false;
      fake.deviceSupported = false;
      expect(await service.isBiometricAvailable(), isFalse);
    });
  });

  group('authenticate', () {
    test('returns true on a successful prompt', () async {
      fake.authResult = true;
      expect(await service.authenticate(reason: 'reason'), isTrue);
      expect(fake.authenticateCalls, 1);
    });

    test('returns false when the user cancels or fails', () async {
      fake.authResult = false;
      expect(await service.authenticate(reason: 'reason'), isFalse);
    });

    test('returns false on platform errors instead of throwing', () async {
      fake.throwOnAuthenticate = true;
      expect(await service.authenticate(reason: 'reason'), isFalse);
    });

    test('fails open without prompting when nothing can authenticate',
        () async {
      // Never trap the user out of their data: no prompt, but "success".
      fake.biometricsEnrolled = false;
      fake.deviceSupported = false;
      expect(await service.authenticate(reason: 'reason'), isTrue);
      expect(fake.authenticateCalls, 0);
    });

    test('never sends an empty reason to the platform', () async {
      await service.authenticate(reason: '   ');
      expect(fake.authenticateCalls, 1);
      expect(fake.lastReason, isNotEmpty);
    });
  });

  group('getAvailableBiometrics', () {
    test('returns the enrolled types', () async {
      expect(await service.getAvailableBiometrics(),
          [BiometricType.face]);
    });

    test('returns an empty list on platform errors', () async {
      LocalAuthPlatform.instance = _ThrowingPlatform();
      expect(await service.getAvailableBiometrics(), isEmpty);
    });
  });
}

class _ThrowingPlatform extends LocalAuthPlatform {
  @override
  Future<List<BiometricType>> getEnrolledBiometrics() async {
    throw PlatformException(code: 'unavailable');
  }

  @override
  Future<bool> deviceSupportsBiometrics() async => false;

  @override
  Future<bool> isDeviceSupported() async => false;

  @override
  Future<bool> authenticate({
    required String localizedReason,
    required Iterable<AuthMessages> authMessages,
    AuthenticationOptions options = const AuthenticationOptions(),
  }) async =>
      false;

  @override
  Future<bool> stopAuthentication() async => false;
}
