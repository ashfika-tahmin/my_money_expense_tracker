import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'glass_bottom_bar.dart';

/// Frosted-glass pill for the primary "Add" action of a screen.
///
/// Matches the [GlassBottomBar] aesthetic: milky white blur, bright border
/// and a soft drop shadow, with the app-green icon + label on top. Pair with
/// [GlassAddButtonLocation] to float it just above the glass bar.
class GlassAddButton extends StatelessWidget {
  const GlassAddButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon = Icons.add,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  /// Generous breathing room kept between the button and the glass bar.
  static const double barGap = 52;

  static const double _height = 50;
  static const double _radius = 25;

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    return Semantics(
      button: true,
      label: label,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(_radius),
          // Shadow lives outside the clip so it isn't cut off.
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(_radius),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.16),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 5,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(_radius),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
                child: Container(
                  height: _height,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: isDark
                          ? [
                              AppTheme.cardOf(context).withValues(alpha: 0.88),
                              AppTheme.cardOf(context).withValues(alpha: 0.66),
                            ]
                          : [
                              Colors.white.withValues(alpha: 0.88),
                              Colors.white.withValues(alpha: 0.66),
                            ],
                    ),
                    borderRadius: BorderRadius.circular(_radius),
                    border: Border.all(
                      color: isDark
                          ? AppTheme.borderOf(context)
                          : Colors.white.withValues(alpha: 0.8),
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 21, color: AppTheme.accentOf(context)),
                      const SizedBox(width: 7),
                      // Explicit family: keep Poppins regardless of context.
                      Text(
                        label,
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.accentOf(context),
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Positions a [GlassAddButton] in the Scaffold's floating slot, floating
/// just above the [GlassBottomBar] with a generous gap.
class GlassAddButtonLocation extends FloatingActionButtonLocation {
  const GlassAddButtonLocation();

  @override
  Offset getOffset(ScaffoldPrelayoutGeometry geometry) {
    final double barTop = GlassBottomBar.totalHeight(
      geometry.minViewPadding.bottom,
    );
    final double bottom = barTop + GlassAddButton.barGap;

    return Offset(
      // Right-aligned with the standard 16dp margin.
      geometry.scaffoldSize.width -
          kFloatingActionButtonMargin -
          geometry.minInsets.right -
          geometry.floatingActionButtonSize.width,
      geometry.scaffoldSize.height -
          geometry.floatingActionButtonSize.height -
          bottom,
    );
  }

  @override
  String toString() => 'GlassAddButtonLocation';
}
