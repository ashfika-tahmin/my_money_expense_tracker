import 'package:flutter/material.dart';
import 'package:expense_tracker/l10n/app_localizations.dart';
import '../theme/app_theme.dart';

/// A compact month-selector card styled exactly as the user's reference:
/// ```
///     2026
///    Oct ˅
/// ```
/// Compact, space-saving, and opens an intuitive month-year bottom sheet on tap.
class CompactMonthCard extends StatelessWidget {
  const CompactMonthCard({
    super.key,
    required this.selectedMonth,
    required this.onMonthChanged,
    this.onPrevious,
    this.onNext,
    this.showArrows = false,
    this.backgroundColor,
    this.textColor,
    this.yearColor,
    this.cycleLabel,
  });

  final DateTime selectedMonth;
  final ValueChanged<DateTime> onMonthChanged;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final bool showArrows;
  final Color? backgroundColor;
  final Color? textColor;
  final Color? yearColor;
  final String? cycleLabel;

  static const List<String> _shortMonths = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];

  @override
  Widget build(BuildContext context) {
    final effectiveBg = backgroundColor ?? AppTheme.cardOf(context);
    final effectiveText = textColor ?? AppTheme.textPrimary(context);
    final effectiveYear = yearColor ?? AppTheme.textSecondary(context);

    final card = InkWell(
      onTap: () => _showMonthPickerSheet(context),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: effectiveBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppTheme.borderOf(context),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Year in smaller font at the top (Requirement 1 & Reference)
            Text(
              '${selectedMonth.year}',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: effectiveYear,
                letterSpacing: 0.5,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 1),
            // Month or Cycle with dropdown arrow (Reference: Oct ˅)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  cycleLabel ??
                      _shortMonths[selectedMonth.month - 1].tr(context),
                  style: TextStyle(
                    fontSize: cycleLabel != null ? 13 : 16,
                    fontWeight: FontWeight.bold,
                    color: effectiveText,
                    height: 1.1,
                  ),
                ),
                const SizedBox(width: 2),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 16,
                  color: effectiveText,
                ),
              ],
            ),
          ],
        ),
      ),
    );

    if (!showArrows) {
      return card;
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (onPrevious != null)
          IconButton(
            icon: const Icon(Icons.chevron_left_rounded, size: 22),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            onPressed: onPrevious,
            tooltip: 'Previous Month'.tr(context),
          ),
        card,
        if (onNext != null)
          IconButton(
            icon: const Icon(Icons.chevron_right_rounded, size: 22),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            onPressed: onNext,
            tooltip: 'Next Month'.tr(context),
          ),
      ],
    );
  }

  Future<void> _showMonthPickerSheet(BuildContext context) async {
    int tempYear = selectedMonth.year;

    await showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.cardOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Year navigation row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.chevron_left_rounded, size: 28),
                        onPressed: () =>
                            setModalState(() => tempYear = tempYear - 1),
                      ),
                      Text(
                        '$tempYear',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary(context),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.chevron_right_rounded, size: 28),
                        onPressed: () =>
                            setModalState(() => tempYear = tempYear + 1),
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  // Months Grid (4 columns x 3 rows)
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 1.8,
                    ),
                    itemCount: 12,
                    itemBuilder: (ctx, idx) {
                      final monthNum = idx + 1;
                      final isCurrent = selectedMonth.year == tempYear &&
                          selectedMonth.month == monthNum;
                      return InkWell(
                        onTap: () {
                          onMonthChanged(DateTime(tempYear, monthNum));
                          Navigator.pop(ctx);
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          decoration: BoxDecoration(
                            color: isCurrent
                                ? AppTheme.accentOf(context)
                                : AppTheme.softSurfaceOf(context),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isCurrent
                                  ? AppTheme.accentOf(context)
                                  : AppTheme.borderOf(context),
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            _shortMonths[idx].tr(context),
                            style: TextStyle(
                              color: isCurrent
                                  ? (AppTheme.isDark(context)
                                      ? AppTheme.primaryDark
                                      : Colors.white)
                                  : AppTheme.textPrimary(context),
                              fontWeight: isCurrent
                                  ? FontWeight.bold
                                  : FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
