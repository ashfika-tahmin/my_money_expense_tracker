import 'package:flutter/material.dart';
import 'package:expense_tracker/l10n/app_localizations.dart';
import '../theme/app_theme.dart';

/// A month-wise filter bar with the year displayed in a smaller font at the top.
class MonthFilterBar extends StatelessWidget {
  const MonthFilterBar({
    super.key,
    required this.selectedMonth,
    required this.onMonthChanged,
    this.filterByMonth = true,
    this.onToggleFilter,
    this.isDarkBackground = false,
    this.cycleLabel,
    this.onPrevious,
    this.onNext,
  });

  final DateTime selectedMonth;
  final ValueChanged<DateTime> onMonthChanged;
  final bool filterByMonth;
  final ValueChanged<bool>? onToggleFilter;
  final bool isDarkBackground;
  final String? cycleLabel;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  static const _monthNames = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December'
  ];

  static const _shortMonths = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];

  @override
  Widget build(BuildContext context) {
    final yearColor = isDarkBackground
        ? Colors.white.withValues(alpha: 0.75)
        : AppTheme.textSecondary(context);
    final primaryTextColor =
        isDarkBackground ? Colors.white : AppTheme.textPrimary(context);
    final arrowColor =
        isDarkBackground ? Colors.white : AppTheme.accentOf(context);
    final isDark = AppTheme.isDark(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Year displayed in a smaller font at the top (Requirement 1)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${selectedMonth.year}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.2,
                  color: yearColor,
                ),
              ),
              if (onToggleFilter != null) ...[
                const SizedBox(width: 8),
                InkWell(
                  onTap: () => onToggleFilter!(!filterByMonth),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: filterByMonth
                          ? (isDarkBackground
                              ? AppTheme.primary.withValues(alpha: 0.15)
                              : AppTheme.accentOf(context)
                                  .withValues(alpha: 0.15))
                          : (isDarkBackground
                              ? Colors.grey.shade200
                              : AppTheme.softSurfaceOf(context)),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      filterByMonth
                          ? 'Month Filter ON'.tr(context)
                          : 'All Time'.tr(context),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: filterByMonth
                            ? (isDarkBackground
                                ? Colors.white
                                : AppTheme.accentOf(context))
                            : (isDarkBackground
                                ? Colors.grey.shade700
                                : AppTheme.textSecondary(context)),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 4),

          // ── Month / Cycle Navigation & Selector
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: Icon(Icons.chevron_left_rounded, color: arrowColor),
                onPressed: onPrevious ??
                    () {
                      onMonthChanged(
                        DateTime(selectedMonth.year, selectedMonth.month - 1),
                      );
                    },
                tooltip: 'Previous'.tr(context),
                visualDensity: VisualDensity.compact,
              ),

              InkWell(
                onTap: () => _pickMonth(context),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        cycleLabel ??
                            _monthNames[selectedMonth.month - 1].tr(context),
                        style: TextStyle(
                          fontSize: cycleLabel != null ? 15 : 17,
                          fontWeight: FontWeight.bold,
                          color: primaryTextColor,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.arrow_drop_down,
                        color: arrowColor,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),

              IconButton(
                icon: Icon(Icons.chevron_right_rounded, color: arrowColor),
                onPressed: onNext ??
                    () {
                      onMonthChanged(
                        DateTime(selectedMonth.year, selectedMonth.month + 1),
                      );
                    },
                tooltip: 'Next'.tr(context),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),

          // ── Quick Month Strip (Horizontally Scrollable)
          SizedBox(
            height: 34,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: 12,
              separatorBuilder: (context, index) => const SizedBox(width: 6),
              itemBuilder: (context, index) {
                final monthNum = index + 1;
                final isSelected =
                    filterByMonth && selectedMonth.month == monthNum;
                return GestureDetector(
                  onTap: () {
                    if (!filterByMonth && onToggleFilter != null) {
                      onToggleFilter!(true);
                    }
                    onMonthChanged(
                      DateTime(selectedMonth.year, monthNum),
                    );
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? (isDarkBackground
                              ? Colors.white
                              : AppTheme.accentOf(context))
                          : (isDarkBackground
                              ? Colors.white.withValues(alpha: 0.15)
                              : AppTheme.cardOf(context)),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSelected
                            ? (isDarkBackground
                                ? Colors.white
                                : AppTheme.accentOf(context))
                            : (isDarkBackground
                                ? Colors.white30
                                : AppTheme.borderOf(context)),
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: AppTheme.primary.withValues(alpha: 0.2),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              )
                            ]
                          : null,
                    ),
                    child: Center(
                      child: Text(
                        _shortMonths[index].tr(context),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.w500,
                          color: isSelected
                              ? (isDarkBackground
                                  ? AppTheme.primary
                                  : (isDark
                                      ? AppTheme.primaryDark
                                      : Colors.white))
                              : (isDarkBackground
                                  ? Colors.white
                                  : AppTheme.textSecondary(context)),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickMonth(BuildContext context) async {
    int tempYear = selectedMonth.year;
    final isDark = AppTheme.isDark(context);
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
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Year selector row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.chevron_left),
                        onPressed: () =>
                            setModalState(() => tempYear = tempYear - 1),
                      ),
                      Text(
                        '$tempYear',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary(context),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.chevron_right),
                        onPressed: () =>
                            setModalState(() => tempYear = tempYear + 1),
                      ),
                    ],
                  ),
                  const Divider(),
                  const SizedBox(height: 8),
                  // Months Grid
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
                        child: Container(
                          decoration: BoxDecoration(
                            color: isCurrent
                                ? AppTheme.accentOf(context)
                                : AppTheme.softSurfaceOf(context),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            _shortMonths[idx].tr(context),
                            style: TextStyle(
                              color: isCurrent
                                  ? (isDark
                                      ? AppTheme.primaryDark
                                      : Colors.white)
                                  : AppTheme.textPrimary(context),
                              fontWeight: isCurrent
                                  ? FontWeight.bold
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
