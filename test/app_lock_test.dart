import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth_platform_interface/local_auth_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:expense_tracker/data/services/profile_settings_service.dart';
import 'package:expense_tracker/l10n/app_localizations.dart';
import 'package:expense_tracker/ui/core/shell/app_lock.dart';

// ── Fakes ────────────────────────────────────────────────────────────────────

/// Deterministic stand-in for the local_auth platform layer.
class _FakeAuthPlatform extends LocalAuthPlatform {
  bool deviceSupported = true;
  bool biometricsEnrolled = true;
  List<BiometricType> enrolled = const [BiometricType.fingerprint];
  bool authResult = false;
  int authenticateCalls = 0;

  /// When set, [authenticate] stays pending until the test completes it —
  /// used to model a prompt that is still on screen.
  Completer<bool>? pendingAuth;

  @override
  Future<bool> deviceSupportsBiometrics() async => biometricsEnrolled;

  @override
  Future<bool> isDeviceSupported() async => deviceSupported;

  @override
  Future<List<BiometricType>> getEnrolledBiometrics() async => enrolled;

  @override
  Future<bool> authenticate({
    required String localizedReason,
    required Iterable<AuthMessages> authMessages,
    AuthenticationOptions options = const AuthenticationOptions(),
  }) {
    authenticateCalls++;
    return pendingAuth?.future ?? Future<bool>.value(authResult);
  }

  @override
  Future<bool> stopAuthentication() async => true;
}

const String _secret = 'SECRET BALANCE ৳9,999';

class _SecretHome extends StatelessWidget {
  const _SecretHome();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(_secret),
            TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const _PushedPage()),
              ),
              child: const Text('Open pushed route'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PushedPage extends StatelessWidget {
  const _PushedPage();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: Text('PUSHED SECRET')));
  }
}

// ── Helpers ──────────────────────────────────────────────────────────────────

Widget _buildApp({Locale locale = const Locale('en')}) {
  // Mirrors the wiring in main.dart: the lock wraps the navigator so it
  // covers every route.
  return MaterialApp(
    locale: locale,
    localizationsDelegates: AppLocalizations.delegates,
    supportedLocales: AppLocalizations.supportedLocales,
    builder: (context, child) =>
        AppLock(child: child ?? const SizedBox.shrink()),
    home: const _SecretHome(),
  );
}

Future<void> _pumpApp(WidgetTester tester, {Locale? locale}) async {
  await tester.pumpWidget(_buildApp(locale: locale ?? const Locale('en')));
  // Let the post-frame unlock flow (availability check + prompt) settle.
  await tester.pump();
  await tester.pump();
}

Finder get _lockScreen => find.text('My Money Locked');
Finder get _unlockButton => find.widgetWithText(ElevatedButton, 'Unlock App');

// ── Tests ────────────────────────────────────────────────────────────────────

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeAuthPlatform fake;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await ProfileSettingsService.instance.init();
  });

  setUp(() {
    fake = _FakeAuthPlatform();
    LocalAuthPlatform.instance = fake;
    ProfileSettingsService.instance.biometricsEnabled = true;
  });

  group('AppLock cold start', () {
    testWidgets('locks and prompts when biometric lock is enabled',
        (tester) async {
      fake.authResult = false; // User cancels / fails the prompt.
      await _pumpApp(tester);

      expect(_lockScreen, findsOneWidget);
      expect(_unlockButton, findsOneWidget);
      // Content is offstage: not painted, not findable, not screenshot-able.
      expect(find.text(_secret), findsNothing);
      expect(fake.authenticateCalls, 1);
    });

    testWidgets('does not lock when the setting is disabled', (tester) async {
      ProfileSettingsService.instance.biometricsEnabled = false;
      await _pumpApp(tester);

      expect(find.text(_secret), findsOneWidget);
      expect(_lockScreen, findsNothing);
      expect(fake.authenticateCalls, 0);
    });

    testWidgets('fails open when the device cannot authenticate at all',
        (tester) async {
      // Screen lock removed while the app was closed: nothing to prompt
      // with, so the user must not be trapped out of their own data.
      fake.deviceSupported = false;
      fake.biometricsEnrolled = false;
      await _pumpApp(tester);

      expect(find.text(_secret), findsOneWidget);
      expect(_lockScreen, findsNothing);
      expect(fake.authenticateCalls, 0);
    });
  });

  group('AppLock unlock', () {
    testWidgets('stays locked after a failed attempt and unlocks on retry',
        (tester) async {
      fake.authResult = false;
      await _pumpApp(tester);
      expect(_lockScreen, findsOneWidget);
      expect(fake.authenticateCalls, 1);

      await tester.tap(_unlockButton);
      await tester.pump();
      await tester.pump();
      expect(_lockScreen, findsOneWidget); // Cancelled/failed → still locked.
      expect(fake.authenticateCalls, 2);

      fake.authResult = true;
      await tester.tap(_unlockButton);
      await tester.pumpAndSettle();

      expect(find.text(_secret), findsOneWidget);
      expect(_lockScreen, findsNothing);
      expect(fake.authenticateCalls, 3);
    });

    testWidgets('does not start a second prompt while one is in flight',
        (tester) async {
      final pending = Completer<bool>();
      fake.pendingAuth = pending;
      await _pumpApp(tester);
      expect(fake.authenticateCalls, 1);

      // Background + foreground while the native prompt is still showing —
      // must not stack a second prompt on top of the first.
      tester.binding
          .handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      tester.binding
          .handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();

      expect(fake.authenticateCalls, 1);

      pending.complete(true);
      await tester.pumpAndSettle();

      expect(find.text(_secret), findsOneWidget);
      expect(_lockScreen, findsNothing);
      expect(fake.authenticateCalls, 1);
    });
  });

  group('AppLock lifecycle', () {
    testWidgets('locks on backgrounding and re-prompts on resume',
        (tester) async {
      ProfileSettingsService.instance.biometricsEnabled = false;
      await _pumpApp(tester);
      expect(find.text(_secret), findsOneWidget);

      // The user turns the lock on in Profile, then leaves the app.
      ProfileSettingsService.instance.biometricsEnabled = true;
      // Real OS transition: inactive (still painting) → hidden → paused.
      tester.binding
          .handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump(); // Lock paints while frames are still enabled.
      expect(_lockScreen, findsOneWidget);
      expect(find.text(_secret), findsNothing);
      // No prompt while backgrounded — only on return.
      expect(fake.authenticateCalls, 0);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump();
      tester.binding
          .handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();

      expect(_lockScreen, findsOneWidget);
      expect(find.text(_secret), findsNothing);
      expect(fake.authenticateCalls, 0);

      fake.authResult = true;
      tester.binding
          .handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(find.text(_secret), findsOneWidget);
      expect(_lockScreen, findsNothing);
      expect(fake.authenticateCalls, 1);
    });

    testWidgets('unlocks silently after a foreground peek (notification shade)',
        (tester) async {
      fake.authResult = true;
      await _pumpApp(tester);
      expect(find.text(_secret), findsOneWidget);
      final promptsBefore = fake.authenticateCalls;

      // Pulling down the shade fires `inactive` but never backgrounds the
      // app — the content was hidden the whole time, so no prompt is due.
      tester.binding
          .handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(_lockScreen, findsOneWidget);

      tester.binding
          .handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(find.text(_secret), findsOneWidget);
      expect(_lockScreen, findsNothing);
      expect(fake.authenticateCalls, promptsBefore);
    });

    testWidgets('covers pushed routes and preserves them across an unlock',
        (tester) async {
      ProfileSettingsService.instance.biometricsEnabled = false;
      await _pumpApp(tester);
      await tester.tap(find.text('Open pushed route'));
      await tester.pumpAndSettle();
      expect(find.text('PUSHED SECRET'), findsOneWidget);

      // Background from the pushed route: the lock must sit on top of it.
      ProfileSettingsService.instance.biometricsEnabled = true;
      tester.binding
          .handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      tester.binding
          .handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();

      expect(_lockScreen, findsOneWidget);
      expect(find.text('PUSHED SECRET'), findsNothing);
      expect(find.text(_secret), findsNothing);

      fake.authResult = true;
      tester.binding
          .handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      // The route stack survived: the pushed page is still on top.
      expect(find.text('PUSHED SECRET'), findsOneWidget);
      expect(_lockScreen, findsNothing);
    });
  });

  group('AppLock localizations', () {
    testWidgets('renders the lock screen in Bangla', (tester) async {
      fake.authResult = false;
      await _pumpApp(tester, locale: const Locale('bn'));

      expect(find.text('আমার টাকা লক করা'), findsOneWidget);
      expect(find.text('অ্যাপ আনলক করুন'), findsOneWidget);
      // Not the English fallback.
      expect(_lockScreen, findsNothing);
    });
  });
}
