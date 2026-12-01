import 'package:flutter/material.dart';
import 'package:expense_tracker/l10n/app_localizations.dart';
import '../../../data/repositories/budget_cycle_repository.dart';
import '../../../data/services/budget_cycle_service.dart';
import '../../../data/services/profile_settings_service.dart';
import '../../../domain/models/budget_cycle.dart';
import '../theme/app_theme.dart';

/// A compact pill-shaped cycle/month selector card styled exactly as the user's reference image:
/// ```
///     ( Nov 2026  v )
/// ```
/// Translucent dark green stadium capsule with light mint chevron and white text.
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

  @override
  Widget build(BuildContext context) {
    final displayText = cycleLabel ?? '${selectedMonth.month} ${selectedMonth.year}';

    final card = InkWell(
      onTap: () => _showMonthPickerSheet(context),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: backgroundColor ?? const Color(0xFF236143).withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color(0xFF6DAF89).withValues(alpha: 0.6),
            width: 1.1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              displayText,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.bold,
                color: textColor ?? Colors.white,
                letterSpacing: 0.1,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 17,
              color: textColor ?? const Color(0xFF80E8B8),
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
            icon: const Icon(Icons.chevron_left_rounded, size: 20, color: Colors.white),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
            onPressed: onPrevious,
            tooltip: 'Previous Period'.tr(context),
          ),
        card,
        if (onNext != null)
          IconButton(
            icon: const Icon(Icons.chevron_right_rounded, size: 20, color: Colors.white),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
            onPressed: onNext,
            tooltip: 'Next Period'.tr(context),
          ),
      ],
    );
  }

  Future<void> _showMonthPickerSheet(BuildContext context) async {
    final cycleRepo = BudgetCycleRepository();
    final cycles = await cycleRepo.getAllCycles();
    final settings = ProfileSettingsService.instance;
    List<CycleDateRange> displayCycles = [];

    if (cycles.isNotEmpty) {
      displayCycles = cycles
          .map((c) => BudgetCycleService.fromPersistedCycle(c))
          .toList();
    } else {
      // Generate last 6 months of fixed day or monthly cycles if none persisted
      final now = DateTime.now();
      for (int i = 0; i < 6; i++) {
        final dt = DateTime(now.year, now.month - i, 1);
        if (settings.cycleMode == CycleMode.fixedDay) {
          displayCycles.add(
              BudgetCycleService.fixedDayCycleFor(dt, settings.fixedCycleStartDay));
        } else {
          final start = DateTime(dt.year, dt.month, 1);
          final end = DateTime(dt.year, dt.month + 1, 0);
          displayCycles.add(
            CycleDateRange(
              start: start,
              end: end,
              label: BudgetCycleService.formatCycleLabel(start, end),
            ),
          );
        }
      }
    }

    if (!context.mounted) return;

    await showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.cardOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Select Budget Period Cycle'.tr(ctx),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary(ctx),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Choose a cycle period to view budgets and transactions'.tr(ctx),
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppTheme.textSecondary(ctx),
                ),
              ),
              const SizedBox(height: 16),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(ctx).size.height * 0.5,
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: displayCycles.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final c = displayCycles[index];
                    final isSelected = cycleLabel == c.label;
                    return InkWell(
                      onTap: () {
                        onMonthChanged(c.start);
                        Navigator.pop(ctx);
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppTheme.primary.withValues(alpha: 0.12)
                              : AppTheme.softSurfaceOf(ctx),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSelected
                                ? AppTheme.primary
                                : AppTheme.borderOf(ctx),
                            width: isSelected ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isSelected
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_off,
                              color: isSelected ? AppTheme.primary : Colors.grey,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                c.label,
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.w600,
                                  color: isSelected
                                      ? AppTheme.primary
                                      : AppTheme.textPrimary(ctx),
                                ),
                              ),
                            ),
                            if (c.end == null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: Colors.green.shade100,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'Active',
                                  style: TextStyle(
                                    color: Colors.green,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
