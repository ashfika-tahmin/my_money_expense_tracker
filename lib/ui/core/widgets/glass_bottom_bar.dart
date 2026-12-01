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

/// Floating "liquid glass" bottom bar (iPhone-style) with center black + button positioned slightly down.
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
  /// (capsule + OS inset + guaranteed gap + protrusion room).
  static double totalHeight(double safeBottom) =>
      barHeight + safeBottom + osNavigationGap + 12;

  /// Fully rounded (stadium) ends, like the reference.
  static const double _radius = barHeight / 2;

  static const double _lensInset = 2;
  static const Color _unselectedColor = Color(0xFF6B7280);

  @override
  Widget build(BuildContext context) {
    final viewPadding = MediaQuery.viewPaddingOf(context);
    final padding = MediaQuery.paddingOf(context);
    final safeBottom =
        viewPadding.bottom > 0 ? viewPadding.bottom : padding.bottom;
    final safeLeft = viewPadding.left > 0 ? viewPadding.left : padding.left;
    final safeRight = viewPadding.right > 0 ? viewPadding.right : padding.right;

    // Guaranteed 16dp gap above the Android OS navigation bar / gesture inset.
    final bottomMargin = safeBottom + osNavigationGap;
    final leftMargin = safeLeft > 16.0 ? safeLeft : 16.0;
    final rightMargin = safeRight > 16.0 ? safeRight : 16.0;

    return Padding(
      padding: EdgeInsets.fromLTRB(leftMargin, 0, rightMargin, bottomMargin),
      child: SizedBox(
        height: barHeight + 22,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            // ── Glass Capsule
            Align(
              alignment: Alignment.bottomCenter,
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
                        // Milky white tint over the blurred backdrop.
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.white.withValues(alpha: 0.66),
                            Colors.white.withValues(alpha: 0.46),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(_radius),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.65),
                          width: 1.2,
                        ),
                      ),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          // 5 total slots (2 left items, 1 center button, 2 right items)
                          final slotWidth = constraints.maxWidth / 5;
                          final lensSlotIndex =
                              selectedIndex < 2 ? selectedIndex : selectedIndex + 1;

                          return Stack(
                            clipBehavior: Clip.none,
                            children: [
                              // ── Rectangular curve white selection pill covering the selected item fully
                              AnimatedPositioned(
                                duration: const Duration(milliseconds: 420),
                                curve: const Cubic(0.34, 1.28, 0.64, 1.0),
                                left: lensSlotIndex * slotWidth + _lensInset,
                                width: slotWidth - _lensInset * 2,
                                top: _lensInset,
                                bottom: _lensInset,
                                child: const _GlassLens(),
                              ),

                              // ── Items & Center Gap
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
                                  // Slot 2: Center Gap
                                  SizedBox(width: slotWidth),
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
            ),

            // ── Center Protruding Black Circular + Button positioned slightly down
            Positioned(
              left: 0,
              right: 0,
              top: 15,
              child: Center(
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.mediumImpact().ignore();
                    onAddPressed();
                  },
                  child: Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: Colors.black45,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.add,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The rectangular curve white pill that highlights the selected tab (icon + label).
class _GlassLens extends StatelessWidget {
  const _GlassLens();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.98),
            Colors.white.withValues(alpha: 0.88),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: Colors.white,
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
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
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 1),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isSelected ? item.activeIcon : item.icon,
                  color: isSelected ? _selectedColor : _unselectedColor,
                  size: 20,
                ),
                const SizedBox(height: 2),
                Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.visible,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 10,
                    height: 1.0,
                    fontWeight:
                        isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? _selectedColor : _unselectedColor,
                    letterSpacing: 0.0,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
