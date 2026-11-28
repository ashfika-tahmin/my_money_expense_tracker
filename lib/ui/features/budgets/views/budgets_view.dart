import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:expense_tracker/l10n/app_localizations.dart';
import '../../../../domain/models/budget.dart';
import '../../../../domain/models/category.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/icon_utils.dart';
import '../../../core/widgets/compact_month_card.dart';
import '../../../core/widgets/glass_add_button.dart';
import '../view_models/budget_view_model.dart';
import '../widgets/add_budget_sheet.dart';
import '../widgets/budget_gauge.dart';
import '../widgets/budget_progress_tile.dart';

/// Budget Planning screen: plan limits for the current or next month and
/// watch spending against them.
class BudgetsView extends StatefulWidget {
  const BudgetsView({super.key});

  @override
  State<BudgetsView> createState() => _BudgetsViewState();
}

class _BudgetsViewState extends State<BudgetsView> {
  static const _monthShort = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  static const _monthLong = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<BudgetViewModel>().refresh();
    });
  }

  void _openAddSheet({Budget? existing, String? categoryId}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddBudgetSheet(
        existing: existing,
        initialCategoryId: categoryId,
      ),
    );
  }

  Future<void> _confirmDelete(Budget budget) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete Budget'.tr(ctx)),
        content: Text(
          ('Remove this category limit from the plan? '
                  'Your transactions will not be affected.')
              .tr(ctx),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel'.tr(ctx)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text('Delete'.tr(ctx)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      if (!mounted) return;
      context.read<BudgetViewModel>().deleteBudget(budget.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.primary,
        elevation: 0,
        title: Row(
          children: [
            const Icon(Icons.savings_outlined, color: Colors.white, size: 24),
            const SizedBox(width: 8),
            Text(
              'Budget Planner'.tr(context),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: ListenableBuilder(
                listenable: context.read<BudgetViewModel>(),
                builder: (context, _) {
                  final vm = context.read<BudgetViewModel>();
                  return CompactMonthCard(
                    selectedMonth: vm.selectedMonth,
                    cycleLabel: vm.selectedCycle.label,
                    onMonthChanged: vm.setSelectedMonth,
                    showArrows: false,
                    backgroundColor: AppTheme.cardOf(context),
                    textColor: AppTheme.textPrimary(context),
                    yearColor: AppTheme.textSecondary(context),
                  );
                },
              ),
            ),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: context.read<BudgetViewModel>(),
        builder: (context, _) {
          final vm = context.read<BudgetViewModel>();

          if (vm.isLoading && !vm.hasLoaded) {
            return Center(
              child: CircularProgressIndicator(color: AppTheme.accentOf(context)),
            );
          }

          if (vm.error != null && !vm.hasLoaded) {
            return Center(
              child: Text(
                '${'Error:'.tr(context)} ${vm.error}',
                style: const TextStyle(color: Colors.red),
              ),
            );
          }

          final summary = vm.summaryFor(vm.selectedMonth);
          final unbudgeted = vm.unbudgetedSpendingCategories(vm.selectedMonth);

          return ListView(
            padding: EdgeInsets.only(
              bottom: 120 + MediaQuery.viewPaddingOf(context).bottom,
            ),
            children: [
              // ── This month / Next month selector
              _PlanMonthSelector(
                selectedMonth: vm.selectedMonth,
                onSelected: vm.setSelectedMonth,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Row(
                  children: [
                    Icon(Icons.event_note,
                        size: 14, color: AppTheme.accentOf(context)),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${'Planning for'.tr(context)} '
                        '${_monthLong[vm.selectedMonth.month - 1]} '
                        '${vm.selectedMonth.year} · ${summary.daysInMonth} '
                        '${'days'.tr(context)}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.textSecondary(context),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ── Hero summary
              _BudgetHeroCard(summary: summary),

              // ── Category budgets
              if (summary.items.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
                  child: Row(
                    children: [
                      Text(
                        'Category Budgets'.tr(context),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: AppTheme.textPrimary(context),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppTheme.softSurfaceOf(context),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${summary.items.length}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.accentOf(context),
                          ),
                        ),
                      ),
                      const Spacer(),
                      InkWell(
                        onTap: () => _openAddSheet(),
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 4),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.add,
                                  size: 16, color: AppTheme.accentOf(context)),
                              const SizedBox(width: 3),
                              Text(
                                'Add'.tr(context),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.accentOf(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: [
                      for (final item in summary.items)
                        BudgetProgressTile(
                          progress: item,
                          onTap: () => _openAddSheet(existing: item.budget),
                          onEdit: () => _openAddSheet(existing: item.budget),
                          onDelete: () => _confirmDelete(item.budget),
                        ),
                    ],
                  ),
                ),
              ] else
                _EmptyPlanState(
                  monthLabel:
                      '${_monthShort[vm.selectedMonth.month - 1]} ${vm.selectedMonth.year}',
                  onAdd: () => _openAddSheet(),
                ),

              // ── Spending without a plan
              if (unbudgeted.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Spending without a budget'.tr(context),
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: AppTheme.textPrimary(context),
                          ),
                        ),
                      ),
                      Text(
                        '${unbudgeted.length} ${'categories'.tr(context)}',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppTheme.textSecondary(context),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _UnbudgetedSection(
                    categories: unbudgeted,
                    month: vm.selectedMonth,
                    spentOf: vm.spentInMonth,
                    onPlan: (cat) =>
                        _openAddSheet(categoryId: cat.id),
                  ),
                ),
              ],
            ],
          );
        },
      ),
      // Floats just above the bottom of the screen at the same height as
      // the glass add buttons on the tabbed screens.
      floatingActionButtonLocation: const GlassAddButtonLocation(),
      floatingActionButton: GlassAddButton(
        label: 'Add Budget'.tr(context),
        onPressed: _openAddSheet,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// This month / Next month selector
// ─────────────────────────────────────────────────────────────────────────────

class _PlanMonthSelector extends StatelessWidget {
  const _PlanMonthSelector({
    required this.selectedMonth,
    required this.onSelected,
  });

  final DateTime selectedMonth;
  final ValueChanged<DateTime> onSelected;

  static const _monthShort = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final current = DateTime(now.year, now.month);
    final next = DateTime(now.year, now.month + 1);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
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
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentCard(
              title: 'This Month'.tr(context),
              subtitle: '${_monthShort[current.month - 1]} ${current.year}',
              isSelected: _same(selectedMonth, current),
              onTap: () => onSelected(current),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _SegmentCard(
              title: 'Next Month'.tr(context),
              subtitle: '${_monthShort[next.month - 1]} ${next.year}',
              isSelected: _same(selectedMonth, next),
              onTap: () => onSelected(next),
            ),
          ),
        ],
      ),
    );
  }

  bool _same(DateTime a, DateTime b) => a.year == b.year && a.month == b.month;
}

class _SegmentCard extends StatelessWidget {
  const _SegmentCard({
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppTheme.primary.withValues(alpha: 0.3),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Column(
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: isSelected ? Colors.white : AppTheme.textPrimary(context),
              ),
            ),
            const SizedBox(height: 1),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: isSelected ? Colors.white70 : AppTheme.textSecondary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Hero summary card
// ─────────────────────────────────────────────────────────────────────────────

class _BudgetHeroCard extends StatelessWidget {
  const _BudgetHeroCard({required this.summary});

  final BudgetMonthSummary summary;

  static const _monthLong = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  @override
  Widget build(BuildContext context) {
    final remainingColor = summary.isEmpty
        ? Colors.white
        : summary.remaining >= 0
            ? Colors.white
            : const Color(0xFFFFCDD2);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryDark, AppTheme.primary, AppTheme.primaryLight],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Month + status
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_monthLong[summary.month.month - 1]} ${summary.month.year}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
              BudgetStatusChip(status: summary.status, onDark: true),
            ],
          ),
          const SizedBox(height: 14),

          // ── Gauge + stats
          Row(
            children: [
              BudgetGauge(
                ratio: summary.ratio,
                status: summary.status,
                size: 96,
                stroke: 11,
                trackColor: Colors.white.withValues(alpha: 0.25),
                textColor: Colors.white,
                subTextColor: Colors.white70,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  children: [
                    _statRow(
                        'Total Planned'.tr(context), formatCurrency(summary.planned)),
                    const SizedBox(height: 7),
                    _statRow('Spent'.tr(context), formatCurrency(summary.spent)),
                    const SizedBox(height: 7),
                    Divider(color: Colors.white.withValues(alpha: 0.25), height: 1),
                    const SizedBox(height: 7),
                    _statRow(
                      'Left'.tr(context),
                      formatCurrency(summary.remaining),
                      valueColor: remainingColor,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // ── Daily allowance strip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_today_outlined,
                    size: 15, color: Colors.white70),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _bottomLine(context),
                    maxLines: 2,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statRow(String label, String value, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12.5),
        ),
        Text(
          value,
          style: TextStyle(
            color: valueColor ?? Colors.white,
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  String _bottomLine(BuildContext context) {
    if (summary.isEmpty) {
      return '${'No limits set yet — add categories to start planning'.tr(context)} '
          '${_monthLong[summary.month.month - 1]}.';
    }

    final now = DateTime.now();
    final monthStart = DateTime(summary.month.year, summary.month.month);
    final currentStart = DateTime(now.year, now.month);
    final left = summary.remaining;

    if (monthStart.year == currentStart.year &&
        monthStart.month == currentStart.month) {
      final daysLeft = summary.daysInMonth - now.day + 1;
      if (left < 0) {
        return '${'Over by'.tr(context)} ৳${formatAmount(left.abs())} · '
            '$daysLeft ${'days left this month'.tr(context)}';
      }
      final perDay = daysLeft > 0 ? (left / daysLeft).roundToDouble() : left;
      return '৳${formatAmount(perDay)} ${'safe to spend per day'.tr(context)} · '
          '$daysLeft ${'days left'.tr(context)}';
    }

    if (monthStart.isAfter(currentStart)) {
      return '${'Planning ahead'.tr(context)} · ${summary.daysInMonth} '
          '${'days to spend'.tr(context)} ৳${formatAmount(summary.planned)}';
    }

    if (left < 0) {
      return '${'Month ended'.tr(context)} · ${'over by'.tr(context)} '
          '৳${formatAmount(left.abs())}';
    }
    return '${'Month ended'.tr(context)} · ৳${formatAmount(left)} '
        '${'unspent'.tr(context)}';
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Empty state
// ─────────────────────────────────────────────────────────────────────────────

class _EmptyPlanState extends StatelessWidget {
  const _EmptyPlanState({required this.monthLabel, required this.onAdd});

  final String monthLabel;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      decoration: BoxDecoration(
        color: AppTheme.cardOf(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderOf(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: AppTheme.softSurfaceOf(context),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.savings_outlined,
              size: 32,
              color: AppTheme.accentOf(context),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '${'No budgets planned for'.tr(context)} $monthLabel',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary(context),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            ('Set a limit for each category and this page will track '
                    'how much is left as the month goes on.')
                .tr(context),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: AppTheme.textSecondary(context),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 20),
          GlassAddButton(
            label: 'Add First Budget'.tr(context),
            onPressed: onAdd,
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Unbudgeted spending section
// ─────────────────────────────────────────────────────────────────────────────

class _UnbudgetedSection extends StatelessWidget {
  const _UnbudgetedSection({
    required this.categories,
    required this.month,
    required this.spentOf,
    required this.onPlan,
  });

  final List<Category> categories;
  final DateTime month;
  final double Function(String categoryId, DateTime month) spentOf;
  final ValueChanged<Category> onPlan;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardOf(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderOf(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          for (var i = 0; i < categories.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            _UnbudgetedRow(
              category: categories[i],
              spent: spentOf(categories[i].id, month),
              onPlan: () => onPlan(categories[i]),
            ),
          ],
        ],
      ),
    );
  }
}

class _UnbudgetedRow extends StatelessWidget {
  const _UnbudgetedRow({
    required this.category,
    required this.spent,
    required this.onPlan,
  });

  final Category category;
  final double spent;
  final VoidCallback onPlan;

  @override
  Widget build(BuildContext context) {
    final color = category.colorValue != null
        ? Color(category.colorValue!)
        : AppTheme.accentOf(context);
    final icon = category.iconCodePoint != null
        ? iconDataFromCodePoint(category.iconCodePoint!)
        : Icons.label;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '৳${formatAmount(spent)} ${'spent, no limit'.tr(context)}',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppTheme.expenseColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: onPlan,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.accentOf(context),
              side: BorderSide(color: AppTheme.accentOf(context)),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              visualDensity: VisualDensity.compact,
              textStyle: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            child: Text('Plan'.tr(context)),
          ),
        ],
      ),
    );
  }
}
