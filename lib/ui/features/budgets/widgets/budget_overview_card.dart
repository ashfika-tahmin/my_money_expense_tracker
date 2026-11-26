import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:expense_tracker/l10n/app_localizations.dart';
import '../../../../domain/models/budget.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/icon_utils.dart';
import '../view_models/budget_view_model.dart';
import 'budget_gauge.dart';

/// Compact budget snapshot shown on the Home screen.
///
/// Shows the current month's plan vs. spent with a small gauge, or a
/// "Plan budget" prompt when nothing is planned yet. Tapping opens the
/// Budget Planning page.
class BudgetOverviewCard extends StatelessWidget {
  const BudgetOverviewCard({super.key, required this.onOpenPlan});

  final VoidCallback onOpenPlan;

  static const _monthShort = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: context.read<BudgetViewModel>(),
      builder: (context, _) {
        final vm = context.read<BudgetViewModel>();
        final now = DateTime.now();
        final month = DateTime(now.year, now.month);
        final summary = vm.summaryFor(month);

        // First load placeholder (keeps layout height stable).
        if (!vm.hasLoaded) {
          return Container(
            height: 96,
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            decoration: _decoration(context),
            child: Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppTheme.accentOf(context),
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
                    ? _buildEmpty(context, month)
                    : _buildContent(context, summary),
              ),
            ),
          ),
        );
      },
    );
  }

  BoxDecoration _decoration(BuildContext context) {
    return BoxDecoration(
      color: AppTheme.cardOf(context),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppTheme.borderOf(context)),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
          blurRadius: 8,
          offset: const Offset(0, 3),
        ),
      ],
    );
  }

  // ── Header shared by both states
  Widget _header(BuildContext context, String monthLabel) {
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: AppTheme.primary,
            borderRadius: BorderRadius.circular(9),
          ),
          child: const Icon(Icons.savings, color: Colors.white, size: 17),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'Monthly Budget'.tr(context),
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14.5,
              color: AppTheme.textPrimary(context),
            ),
          ),
        ),
        Text(
          monthLabel,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: AppTheme.textSecondary(context),
          ),
        ),
        const SizedBox(width: 2),
        Icon(Icons.chevron_right_rounded, size: 18, color: Colors.grey.shade400),
      ],
    );
  }

  // ── Empty state
  Widget _buildEmpty(BuildContext context, DateTime month) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _header(context, '${_monthShort[month.month - 1]} ${month.year}'),
        const SizedBox(height: 12),
        Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppTheme.softSurfaceOf(context),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.savings_outlined,
                  color: AppTheme.accentOf(context), size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'No budget planned yet'.tr(context),
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Set category limits and track them here'.tr(context),
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: AppTheme.primary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Plan'.tr(context),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ── Populated state
  Widget _buildContent(BuildContext context, BudgetMonthSummary summary) {
    final remainingColor = summary.remaining >= 0
        ? AppTheme.accentOf(context)
        : AppTheme.expenseColor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _header(
            context, '${_monthShort[summary.month.month - 1]} ${summary.month.year}'),
        const SizedBox(height: 12),
        Row(
          children: [
            BudgetGauge(
              ratio: summary.ratio,
              status: summary.status,
              size: 74,
              stroke: 9,
              trackColor: const Color(0xFFEDF3ED),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                children: [
                  _statRow(context, 'Planned'.tr(context),
                      formatCurrency(summary.planned)),
                  const SizedBox(height: 5),
                  _statRow(context, 'Spent'.tr(context), formatCurrency(summary.spent)),
                  const SizedBox(height: 5),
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
        const SizedBox(height: 11),
        Row(
          children: [
            BudgetStatusChip(status: summary.status),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                summary.isOver
                    ? '৳${formatAmount(summary.spent - summary.planned)} '
                        '${'over plan'.tr(context)}'
                    : '৳${formatAmount(summary.remaining)} '
                        '${'still safe to spend'.tr(context)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  color: AppTheme.textSecondary(context),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _statRow(BuildContext context, String label, String value,
      {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary(context)),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: valueColor ?? AppTheme.textPrimary(context),
          ),
        ),
      ],
    );
  }
}
