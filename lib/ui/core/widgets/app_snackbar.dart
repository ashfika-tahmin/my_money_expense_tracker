import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Visual tone of a [showAppSnackBar] message.
enum AppSnackBarTone { success, error, info }

/// Shows a polished, floating snack bar with a soft gradient surface, a
/// tone-aware leading icon and a subtle spring-in animation.
///
/// Callers pass an already-localized [message]; the helper only owns the
/// presentation so every screen in the app gets the same look and feel.
void showAppSnackBar(
  BuildContext context,
  String message, {
  AppSnackBarTone tone = AppSnackBarTone.success,
  IconData? icon,
  Duration duration = const Duration(seconds: 3),
  ScaffoldMessengerState? messenger,
}) {
  final target = messenger ?? ScaffoldMessenger.maybeOf(context);
  if (target == null) return;

  final palette = _paletteFor(tone);

  target
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        padding: EdgeInsets.zero,
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        duration: duration,
        dismissDirection: DismissDirection.horizontal,
        content: _SnackBarContent(
          message: message,
          icon: icon ?? palette.icon,
          gradient: palette.gradient,
          glow: palette.glow,
        ),
      ),
    );
}

class _Palette {
  const _Palette({
    required this.icon,
    required this.gradient,
    required this.glow,
  });

  final IconData icon;
  final LinearGradient gradient;
  final Color glow;
}

_Palette _paletteFor(AppSnackBarTone tone) {
  switch (tone) {
    case AppSnackBarTone.error:
      return const _Palette(
        icon: Icons.error_outline_rounded,
        gradient: LinearGradient(
          colors: [Color(0xFFA61E1A), Color(0xFFE53935)],
        ),
        glow: AppTheme.expenseColor,
      );
    case AppSnackBarTone.info:
      return const _Palette(
        icon: Icons.info_outline_rounded,
        gradient: LinearGradient(
          colors: [Color(0xFF37474F), AppTheme.otherColor],
        ),
        glow: AppTheme.otherColor,
      );
    case AppSnackBarTone.success:
      return const _Palette(
        icon: Icons.check_circle_outline_rounded,
        gradient: AppTheme.primaryGradient,
        glow: AppTheme.accent,
      );
  }
}

class _SnackBarContent extends StatelessWidget {
  const _SnackBarContent({
    required this.message,
    required this.icon,
    required this.gradient,
    required this.glow,
  });

  final String message;
  final IconData icon;
  final LinearGradient gradient;
  final Color glow;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: glow.withValues(alpha: 0.3),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0.55, end: 1),
              duration: const Duration(milliseconds: 420),
              curve: const Cubic(0.34, 1.56, 0.64, 1),
              builder: (context, scale, child) =>
                  Transform.scale(scale: scale, child: child),
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.18),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.28),
                  ),
                ),
                child: Icon(icon, color: Colors.white, size: 19),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  color: Colors.white,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  height: 1.25,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
