import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';

/// A single destination shown in a [GlassBottomBar].
class GlassNavItem {
  const GlassNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });

  /// Outlined icon used when the tab is not selected.
  final IconData icon;

  /// Filled icon used when the tab is selected.
  final IconData activeIcon;

  final String label;
}

/// Floating "liquid glass" bottom bar (iPhone-style) with center black + button inside.
class GlassBottomBar extends StatelessWidget {
  const GlassBottomBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onItemSelected,
    required this.onAddPressed,
  });

  final List<GlassNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onItemSelected;
  final VoidCallback onAddPressed;

  /// Height of the glass capsule (excluding safe-area insets).
  static const double barHeight = 64;

  /// Extra gap maintained above the Android OS navigation bar / gesture inset (16dp).
  static const double osNavigationGap = 16;

  /// How much vertical space the bar occupies from the screen bottom
  /// (capsule + OS inset + guaranteed gap).
  static double totalHeight(double safeBottom) =>
      barHeight + safeBottom + osNavigationGap;

  /// Fully rounded (stadium) ends, like the reference.
  static const double _radius = barHeight / 2;

  static const double _lensInset = 2;
  static const Color _unselectedColor = Color(0xFF6B7280);

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    final viewPadding = MediaQuery.viewPaddingOf(context);
    final padding = MediaQuery.paddingOf(context);
    final safeBottom = viewPadding.bottom > 0
        ? viewPadding.bottom
        : padding.bottom;
    final safeLeft = viewPadding.left > 0 ? viewPadding.left : padding.left;
    final safeRight = viewPadding.right > 0 ? viewPadding.right : padding.right;

    // Guaranteed 16dp gap above the Android OS navigation bar / gesture inset.
    final bottomMargin = safeBottom + osNavigationGap;
    final leftMargin = safeLeft > 16.0 ? safeLeft : 16.0;
    final rightMargin = safeRight > 16.0 ? safeRight : 16.0;

    return Padding(
      padding: EdgeInsets.fromLTRB(leftMargin, 0, rightMargin, bottomMargin),
      child: DecoratedBox(
        // Soft drop shadow around the floating capsule.
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(_radius),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.14),
              blurRadius: 28,
              offset: const Offset(0, 12),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(_radius),
          child: BackdropFilter(
            // Heavy blur — the list behind smudges through the glass.
            filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
            child: Container(
              height: barHeight,
              decoration: BoxDecoration(
                // Milky tint over the blurred backdrop, adapted to brightness.
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: isDark
                      ? [
                          AppTheme.cardOf(context).withValues(alpha: 0.72),
                          AppTheme.cardOf(context).withValues(alpha: 0.52),
                        ]
                      : [
                          Colors.white.withValues(alpha: 0.66),
                          Colors.white.withValues(alpha: 0.46),
                        ],
                ),
                borderRadius: BorderRadius.circular(_radius),
                border: Border.all(
                  color: isDark
                      ? AppTheme.borderOf(context)
                      : Colors.white.withValues(alpha: 0.65),
                  width: 1.2,
                ),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // 5 total slots (2 left items, 1 center button, 2 right items)
                  final slotWidth = constraints.maxWidth / 5;
                  final lensSlotIndex = selectedIndex < 2
                      ? selectedIndex
                      : selectedIndex + 1;

                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // ── Slightly increased curve rectangular white selection pill covering the selected item fully
                      AnimatedPositioned(
                        duration: const Duration(milliseconds: 480),
                        curve: const Cubic(0.34, 1.28, 0.64, 1.0),
                        left: lensSlotIndex * slotWidth + _lensInset,
                        width: slotWidth - _lensInset * 2,
                        top: _lensInset,
                        bottom: _lensInset,
                        child: const _GlassLens(),
                      ),

                      // ── Items & Center Button
                      Row(
                        children: [
                          // Item 0 (Home)
                          SizedBox(
                            width: slotWidth,
                            child: _BarItem(
                              item: items[0],
                              isSelected: selectedIndex == 0,
                              onTap: () => onItemSelected(0),
                            ),
                          ),
                          // Item 1 (Ledger)
                          SizedBox(
                            width: slotWidth,
                            child: _BarItem(
                              item: items[1],
                              isSelected: selectedIndex == 1,
                              onTap: () => onItemSelected(1),
                            ),
                          ),
                          // Slot 2: Center Black Circular + Button
                          SizedBox(
                            width: slotWidth,
                            child: Center(
                              child: GestureDetector(
                                onTap: () {
                                  HapticFeedback.mediumImpact().ignore();
                                  onAddPressed();
                                },
                                child: Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: Colors.black,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.2,
                                        ),
                                        blurRadius: 6,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.add,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          // Item 2 -> Index 3 (Budgets)
                          SizedBox(
                            width: slotWidth,
                            child: _BarItem(
                              item: items[2],
                              isSelected: selectedIndex == 2,
                              onTap: () => onItemSelected(2),
                            ),
                          ),
                          // Item 3 -> Index 4 (Insights)
                          SizedBox(
                            width: slotWidth,
                            child: _BarItem(
                              item: items[3],
                              isSelected: selectedIndex == 3,
                              onTap: () => onItemSelected(3),
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The slightly increased curve rectangular white pill that highlights the selected tab.
class _GlassLens extends StatelessWidget {
  const _GlassLens();

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? [
                  AppTheme.softSurfaceOf(context).withValues(alpha: 0.98),
                  AppTheme.softSurfaceOf(context).withValues(alpha: 0.88),
                ]
              : [
                  Colors.white.withValues(alpha: 0.98),
                  Colors.white.withValues(alpha: 0.88),
                ],
        ),
        borderRadius: BorderRadius.circular(22), // Slightly increased curve
        border: Border.all(
          color: isDark ? AppTheme.borderOf(context) : Colors.white,
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
          if (!isDark)
            BoxShadow(
              color: Colors.white.withValues(alpha: 0.7),
              blurRadius: 6,
              offset: const Offset(0, -2),
            ),
        ],
      ),
    );
  }
}

/// A single icon + label tab with animated colour, weight and scale.
class _BarItem extends StatelessWidget {
  const _BarItem({
    required this.item,
    required this.isSelected,
    required this.onTap,
  });

  final GlassNavItem item;
  final bool isSelected;
  final VoidCallback onTap;

  static const _unselectedColor = GlassBottomBar._unselectedColor;
  static const _selectedColor = AppTheme.primaryDark;

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    final unselectedColor = isDark
        ? AppTheme.textSecondary(context)
        : _unselectedColor;
    final selectedColor = isDark ? AppTheme.accentOf(context) : _selectedColor;
    final color = isSelected ? selectedColor : unselectedColor;

    return Semantics(
      selected: isSelected,
      button: true,
      label: item.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          // Best-effort: swallows MissingPluginException in tests/platforms
          // without haptics (the future is never awaited).
          HapticFeedback.selectionClick().ignore();
          onTap();
        },
        child: Center(
          child: AnimatedScale(
            scale: isSelected ? 1.05 : 1.0,
            duration: const Duration(milliseconds: 320),
            curve: const Cubic(0.34, 1.28, 0.64, 1.0),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Cross-fade the outlined icon into its filled counterpart.
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 240),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: ScaleTransition(
                        scale: Tween<double>(
                          begin: 0.7,
                          end: 1,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: Icon(
                      isSelected ? item.activeIcon : item.icon,
                      key: ValueKey(isSelected),
                      color: color,
                      size: 20,
                    ),
                  ),
                  const SizedBox(height: 2),
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 10,
                      height: 1.0,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: color,
                      letterSpacing: 0.0,
                    ),
                    child: Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.visible,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
