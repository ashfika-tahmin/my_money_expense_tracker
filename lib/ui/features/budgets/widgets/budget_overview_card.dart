import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:expense_tracker/l10n/app_localizations.dart';
import '../../../../domain/models/budget.dart';
import '../../../../domain/models/budget_cycle.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/icon_utils.dart';
import '../view_models/budget_view_model.dart';
import 'budget_gauge.dart';

/// Compact, concise budget snapshot shown on the Home screen and Budget Planner screen.
///
/// Supports white theme (for Home page) and gradient theme (for Budget Planner).
class BudgetOverviewCard extends StatelessWidget {
  const BudgetOverviewCard({
    super.key,
    required this.onOpenPlan,
    this.useGradient = false,
  });

  final VoidCallback onOpenPlan;
  final bool useGradient;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: context.read<BudgetViewModel>(),
      builder: (context, _) {
        final vm = context.read<BudgetViewModel>();
        final cycle = vm.selectedCycle;
        final summary = vm.summaryForCycle(cycle);

        if (!vm.hasLoaded) {
          return Container(
            height: 90,
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            decoration: _decoration(context),
            child: Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: useGradient ? Colors.white : AppTheme.primary,
                ),
              ),
            ),
          );
        }

        return Container(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          decoration: _decoration(context),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onOpenPlan,
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: summary.isEmpty
                    ? _buildEmpty(context, cycle)
                    : _buildContent(context, summary, cycle),
              ),
            ),
          ),
        );
      },
    );
  }

  BoxDecoration _decoration(BuildContext context) {
    if (useGradient) {
      return BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryDark, AppTheme.primary, AppTheme.primaryLight],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withValues(alpha: 0.25),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      );
    }
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Colors.grey.shade200),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.03),
          blurRadius: 8,
          offset: const Offset(0, 3),
        ),
      ],
    );
  }

  Widget _header(BuildContext context, String cycleLabel) {
    final titleColor = useGradient ? Colors.white : AppTheme.primaryDark;
    final subColor = useGradient ? Colors.white70 : Colors.grey.shade500;

    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: useGradient
                ? Colors.white.withValues(alpha: 0.2)
                : const Color(0xFFE8F5E9),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(
            Icons.savings,
            color: useGradient ? Colors.white : AppTheme.primary,
            size: 17,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'Monthly Budget'.tr(context),
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14.5,
              color: titleColor,
            ),
          ),
        ),
        Text(
          cycleLabel,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: subColor,
          ),
        ),
        const SizedBox(width: 2),
        Icon(
          Icons.chevron_right_rounded,
          size: 18,
          color: useGradient ? Colors.white70 : Colors.grey.shade400,
        ),
      ],
    );
  }

  Widget _buildEmpty(BuildContext context, CycleDateRange cycle) {
    final textStyle = TextStyle(
      fontWeight: FontWeight.w600,
      fontSize: 13,
      color: useGradient ? Colors.white70 : Colors.grey.shade600,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _header(context, cycle.label),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Text(
                'No budget planned yet'.tr(context),
                style: textStyle,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: useGradient ? Colors.white : AppTheme.primary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Plan'.tr(context),
                style: TextStyle(
                  color: useGradient ? AppTheme.primaryDark : Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12.5,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildContent(
      BuildContext context, BudgetMonthSummary summary, CycleDateRange cycle) {
    final remainingColor = summary.remaining >= 0
        ? (useGradient ? const Color(0xFF80DEEA) : AppTheme.primary)
        : AppTheme.expenseColor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _header(context, cycle.label),
        const SizedBox(height: 12),
        Row(
          children: [
            BudgetGauge(
              ratio: summary.ratio,
              status: summary.status,
              size: 68,
              stroke: 8,
              trackColor: useGradient ? Colors.white24 : const Color(0xFFEDF3ED),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                children: [
                  _statRow(context, 'Planned'.tr(context),
                      formatCurrency(summary.planned)),
                  const SizedBox(height: 4),
                  _statRow(
                      context, 'Spent'.tr(context), formatCurrency(summary.spent)),
                  const SizedBox(height: 4),
                  _statRow(
                    context,
                    'Left'.tr(context),
                    formatCurrency(summary.remaining),
                    valueColor: remainingColor,
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _statRow(BuildContext context, String label, String value,
      {Color? valueColor}) {
    final labelColor = useGradient ? Colors.white70 : Colors.grey.shade600;
    final valColor =
        valueColor ?? (useGradient ? Colors.white : AppTheme.primaryDark);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 12, color: labelColor),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: valColor,
          ),
        ),
      ],
    );
  }
}
