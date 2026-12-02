import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';

import '../../../data/services/biometric_service.dart';
import '../../../data/services/profile_settings_service.dart';
import '../../../l10n/app_localizations.dart';

/// Root lock overlay that guards the whole app — every route, dialog and
/// bottom sheet — behind Face ID / biometrics (or the device passcode).
///
/// Wire it above the [Navigator] via `MaterialApp.builder` so pushed routes
/// such as Profile cannot outlive the lock. The real app content stays
/// mounted underneath (in an [Offstage]) while locked, so navigation state,
/// scroll positions and open tabs survive an unlock — it is simply not
/// painted or hit-testable, which also keeps it out of the app-switcher
/// screenshot.
class AppLock extends StatefulWidget {
  const AppLock({super.key, required this.child});

  /// The app content (navigator) to protect.
  final Widget child;

  @override
  State<AppLock> createState() => _AppLockState();
}

class _AppLockState extends State<AppLock> with WidgetsBindingObserver {
  /// Whether the lock overlay is currently shown.
  bool _locked = false;

  /// Guards against a second prompt while one is already in flight (double
  /// taps on the unlock button, or a lifecycle event racing the prompt).
  bool _authenticating = false;

  /// Set when the lock was applied by a brief [AppLifecycleState.inactive]
  /// (notification shade, control centre, system dialog) and the app never
  /// actually left the foreground. Such peeks unlock silently on resume —
  /// the content was hidden the whole time, so no prompt is warranted.
  bool _peekLock = false;

  /// Face ID / fingerprint / padlock icon; refined after the first prompt.
  IconData? _lockIcon;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // `main()` awaits the settings load before `runApp`, so on a real launch
    // this is the persisted preference. Tests set it explicitly.
    _locked = ProfileSettingsService.instance.biometricsEnabled;
    if (_locked) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _refreshLockIcon();
        _unlock();
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.inactive:
        // Lock as soon as the app loses focus — frames are still enabled
        // here, so the lock screen gets painted *before* the OS takes the
        // app-switcher snapshot. Waiting for `paused` would be too late:
        // the engine stops rendering frames once the app is backgrounded.
        if (ProfileSettingsService.instance.biometricsEnabled && !_locked) {
          _peekLock = true;
          setState(() => _locked = true);
        }
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        // Backup for transitions that skip `inactive`. Frames are disabled
        // from here on, so this mainly guarantees the *state* is locked —
        // the paint happened (or will happen on the next frame).
        if (ProfileSettingsService.instance.biometricsEnabled) {
          _peekLock = false; // Really left the foreground.
          if (!_locked) setState(() => _locked = true);
        }
      case AppLifecycleState.resumed:
        if (!_locked) break;
        if (_peekLock) {
          // A foreground peek (notification shade etc.): unlock silently —
          // requiring a prompt here would be pure friction.
          _peekLock = false;
          setState(() => _locked = false);
        } else {
          _unlock();
        }
      default:
        break;
    }
  }

  /// Prompts for authentication and unlocks on success.
  ///
  /// Set [passcode] when the user explicitly asked for the device passcode:
  /// only the prompt's reason text changes — [BiometricService.authenticate]
  /// already allows credential fallback, and the OS dialog is what offers
  /// the actual passcode entry.
  ///
  /// The app stays locked when the user cancels, fails or the platform
  /// errors out; it fails open only when the device cannot authenticate at
  /// all, so the user is never permanently locked out of their own data.
  Future<void> _unlock({bool passcode = false}) async {
    if (!_locked || _authenticating || !mounted) return;
    _authenticating = true;
    try {
      // Captured before the first await: the context must not be used later.
      final reason = (passcode
              ? 'Enter your passcode to unlock My Money'
              : 'Unlock My Money to access your financial data')
          .tr(context);
      final available = await BiometricService.instance.isBiometricAvailable();
      if (!mounted || !_locked) return;
      if (!available) {
        // e.g. the screen lock was removed while the app was closed.
        setState(() => _locked = false);
        return;
      }
      final authenticated = await BiometricService.instance.authenticate(
        reason: reason,
      );
      if (!mounted) return;
      if (authenticated) setState(() => _locked = false);
    } finally {
      _authenticating = false;
    }
  }

  /// Picks the most honest icon for what the device can actually do.
  Future<void> _refreshLockIcon() async {
    final types = await BiometricService.instance.getAvailableBiometrics();
    if (!mounted) return;
    final icon = types.contains(BiometricType.face)
        ? Icons.face_retouching_natural
        : types.isNotEmpty
            ? Icons.fingerprint_rounded
            : Icons.lock_rounded; // Device credential only (PIN/pattern).
    if (_lockIcon != icon) setState(() => _lockIcon = icon);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // The app stays alive (and keeps its route stack) underneath the
        // lock, but is not painted or hit-testable while locked.
        Offstage(offstage: _locked, child: widget.child),
        if (_locked)
          // The lock sits above the Navigator (MaterialApp.builder), i.e.
          // above the Material/Scaffold that normally supplies a proper
          // DefaultTextStyle. Without this, text inherits MaterialApp's
          // "error" fallback style (monospace, yellow underline).
          Material(
            type: MaterialType.transparency,
            child: _lockScreen(context),
          ),
      ],
    );
  }

  /// Rounded-square app icon used in the lock screen header.
  Widget _brandIcon() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(11),
      child: Image.asset(
        'assets/images/app_icon.png',
        width: 40,
        height: 40,
        fit: BoxFit.cover,
        // Never let a missing/undecodable asset break the lock screen.
        errorBuilder: (context, error, stackTrace) => Container(
          width: 40,
          height: 40,
          color: const Color(0xFF6FBF9A),
          alignment: Alignment.center,
          child: const Text(
            'm',
            style: TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.bold,
              height: 1,
            ),
          ),
        ),
      ),
    );
  }

  /// The glowing concentric-ring badge holding the biometric icon.
  Widget _lockBadge() {
    final mint = const Color(0xFF9BE9CD);
    return Container(
      width: 132,
      height: 132,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        boxShadow: [
          // Soft mint halo bleeding into the background, as in the design.
          BoxShadow(
            color: mint.withValues(alpha: 0.16),
            blurRadius: 44,
            spreadRadius: 8,
          ),
        ],
      ),
      child: Center(
        child: Container(
          width: 84,
          height: 84,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.06),
            border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
          ),
          child: Icon(
            _lockIcon ?? Icons.fingerprint_rounded,
            size: 46,
            color: mint,
          ),
        ),
      ),
    );
  }

  Widget _lockScreen(BuildContext context) {
    return DecoratedBox(
      // Fully opaque so nothing underneath can be seen or screenshotted.
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          // Lightest where the badge sits, falling off to near-black green
          // at the corners.
          center: Alignment(0, -0.32),
          radius: 1.25,
          colors: [
            Color(0xFF13543F),
            Color(0xFF0B4030),
            Color(0xFF072E22),
          ],
          stops: [0, 0.55, 1],
        ),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Brand header
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 14, 28, 0),
              child: Row(
                children: [
                  _brandIcon(),
                  const SizedBox(width: 13),
                  Text(
                    'My Money'.tr(context),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),

            // ── Centered lock block
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  // Shrink-wraps, and scrolls as a last resort so longer
                  // captions (Bangla) or small screens can never overflow.
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _lockBadge(),
                        const SizedBox(height: 40),
                        Text(
                          'My Money Locked'.tr(context),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: -0.4,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 13),
                        ConstrainedBox(
                          // Keeps the caption at the reference's line length.
                          constraints: const BoxConstraints(maxWidth: 290),
                          child: Text(
                            'Biometric protection is enabled for your financial privacy'
                                .tr(context),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 15.5,
                              color: Colors.white.withValues(alpha: 0.72),
                              height: 1.45,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // ── Actions
            Padding(
              padding: const EdgeInsets.fromLTRB(56, 0, 56, 0),
              child: ElevatedButton.icon(
                // Disabled while a prompt is in flight so it cannot be
                // double-triggered.
                onPressed: _authenticating ? null : () => _unlock(),
                icon: const Icon(Icons.lock_rounded, size: 19),
                label: Text('Unlock App'.tr(context)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF0B4030),
                  disabledBackgroundColor: Colors.white70,
                  disabledForegroundColor: const Color(0xFF0B4030),
                  minimumSize: const Size.fromHeight(54),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  // A styleFrom textStyle *replaces* the button's default
                  // text style, so the theme's font family has to be carried
                  // over explicitly or the label falls back to the system font.
                  textStyle: TextStyle(
                    fontFamily:
                        Theme.of(context).textTheme.bodyMedium?.fontFamily,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            TextButton(
              onPressed: _authenticating ? null : () => _unlock(passcode: true),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF9FE7C9),
                disabledForegroundColor:
                    const Color(0xFF9FE7C9).withValues(alpha: 0.5),
                textStyle: TextStyle(
                  fontFamily:
                      Theme.of(context).textTheme.bodyMedium?.fontFamily,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: Text('Use Passcode'.tr(context)),
            ),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }
}
