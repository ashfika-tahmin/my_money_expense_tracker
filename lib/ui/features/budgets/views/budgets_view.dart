import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../domain/models/budget.dart';
import '../../../../domain/models/budget_cycle.dart';
import '../../../../domain/models/category.dart';
import '../../../../data/services/budget_cycle_service.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/icon_utils.dart';
import '../../../core/widgets/compact_month_card.dart';
import '../view_models/budget_view_model.dart';
import '../widgets/add_budget_sheet.dart';
import '../widgets/budget_overview_card.dart';
import '../widgets/budget_progress_tile.dart';

/// Budget Planning screen: plan limits for budget cycles and watch spending against them.
class BudgetsView extends StatefulWidget {
  const BudgetsView({super.key});

  @override
  State<BudgetsView> createState() => _BudgetsViewState();
}

class _BudgetsViewState extends State<BudgetsView> {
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
        initialCycle: context.read<BudgetViewModel>().selectedCycle,
      ),
    );
  }

  Future<void> _confirmDelete(Budget budget) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete Budget'.tr(ctx)),
        content: Text(
          'Remove this category limit from the plan? Your transactions will not be affected.'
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
      backgroundColor: AppTheme.scaffoldBg,
      appBar: AppBar(
        backgroundColor: AppTheme.primary,
        elevation: 0,
        title: Text(
          'Budget Planner'.tr(context),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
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
                    selectedMonth: vm.selectedCycle.start,
                    cycleLabel: vm.selectedCycle.label,
                    onMonthChanged: (dt) {
                      final match = vm.persistedCycles
                          .where((c) => c.contains(dt))
                          .toList();
                      if (match.isNotEmpty) {
                        vm.setSelectedCycle(
                            BudgetCycleService.fromPersistedCycle(match.first));
                      } else {
                        vm.setSelectedMonth(dt);
                      }
                    },
                    showArrows: false,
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

          final cycle = vm.selectedCycle;
          final summary = vm.summaryForCycle(cycle);
          final unbudgeted = vm.unbudgetedSpendingCategories(cycle.start);

          return ListView(
            padding: EdgeInsets.only(
              bottom: 120 + MediaQuery.viewPaddingOf(context).bottom,
            ),
            children: [
              // ── Selected Period / Cycle selector chips (replaces This Month / Next Month)
              _PlanCycleSelector(
                selectedCycle: cycle,
                cycles: vm.persistedCycles.isNotEmpty
                    ? vm.persistedCycles
                        .map((c) => BudgetCycleService.fromPersistedCycle(c))
                        .toList()
                    : [cycle],
                onSelected: vm.setSelectedCycle,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(
                  children: [
                    Icon(Icons.event_note,
                        size: 14, color: AppTheme.accentOf(context)),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${'Planning for period:'.tr(context)} '
                        '${cycle.label} · ${summary.daysInCycle} '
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
              const SizedBox(height: 12),

              // ── Main budget progress snapshot card
              BudgetOverviewCard(
                onOpenPlan: () => _openAddSheet(),
                useGradient: true,
              ),

              const SizedBox(height: 16),

              // ── Category budgets card (header + progress list)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: AppTheme.cardOf(context),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppTheme.borderOf(context)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ── Header: title + count …… add action
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 6, 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            'Category Budgets'.tr(context),
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary(context),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2.5),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryLighter,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${summary.items.length}',
                              style: const TextStyle(
                                color: AppTheme.primary,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const Spacer(),
                          TextButton.icon(
                            onPressed: () => _openAddSheet(),
                            icon: const Icon(Icons.add, size: 16),
                            label: Text('Add'.tr(context)),
                            style: TextButton.styleFrom(
                              foregroundColor: AppTheme.primary,
                              backgroundColor:
                                  AppTheme.primary.withValues(alpha: 0.08),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              textStyle: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Divider(
                      height: 1,
                      thickness: 1,
                      color: AppTheme.borderOf(context),
                    ),

                    // ── Category progress list
                    if (summary.isEmpty)
                      _EmptyBudgetList(onAdd: () => _openAddSheet())
                    else
                      ...[
                        for (var i = 0; i < summary.items.length; i++) ...[
                          Padding(
                            padding: const EdgeInsets.only(left: 4.0, right: 4.0, top: 4.0, bottom: 4.0),
                            child: BudgetProgressTile(
                              progress: summary.items[i],
                              embedded: true,
                              onEdit: () => _openAddSheet(
                                  existing: summary.items[i].budget),
                              onDelete: () =>
                                  _confirmDelete(summary.items[i].budget),
                            ),
                          ),
                        ],
                      ],
                  ],
                ),
              ),

              // ── Unbudgeted spending categories section
              if (unbudgeted.isNotEmpty) ...[
                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    'Spent without budget'.tr(context),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                ...unbudgeted.map(
                  (cat) => _UnbudgetedCategoryTile(
                    category: cat,
                    spent: vm.spentInCycle(cat.id, cycle),
                    onPlan: () => _openAddSheet(categoryId: cat.id),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Selected Period / Cycle selector chips (replaces This Month / Next Month)
// ─────────────────────────────────────────────────────────────────────────────

class _PlanCycleSelector extends StatelessWidget {
  const _PlanCycleSelector({
    required this.selectedCycle,
    required this.cycles,
    required this.onSelected,
  });

  final CycleDateRange selectedCycle;
  final List<CycleDateRange> cycles;
  final ValueChanged<CycleDateRange> onSelected;

  @override
  Widget build(BuildContext context) {
    if (cycles.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: cycles.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final c = cycles[index];
          final isSelected = c.start == selectedCycle.start;
          return InkWell(
            onTap: () => onSelected(c),
            borderRadius: BorderRadius.circular(14),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? AppTheme.primary : AppTheme.cardOf(context),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isSelected ? AppTheme.primary : AppTheme.borderOf(context),
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: AppTheme.primary.withValues(alpha: 0.3),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : [],
              ),
              alignment: Alignment.center,
              child: Text(
                c.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                  color: isSelected ? Colors.white : AppTheme.textPrimary(context),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Empty state & unbudgeted category tile
// ─────────────────────────────────────────────────────────────────────────────

class _EmptyBudgetList extends StatelessWidget {
  const _EmptyBudgetList({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    // Sits inside the shared Category Budgets card — no own surface.
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
      child: Column(
        children: [
          Icon(Icons.savings_outlined,
              size: 48, color: AppTheme.accentOf(context)),
          const SizedBox(height: 12),
          Text(
            'No budgets planned for this period'.tr(context),
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary(context),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Set limits for your expense categories to keep spending on track.'
                .tr(context),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: AppTheme.textSecondary(context),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add),
            label: Text('Plan Budget'.tr(context)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _UnbudgetedCategoryTile extends StatelessWidget {
  const _UnbudgetedCategoryTile({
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

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.cardOf(context),
        borderRadius: BorderRadius.circular(1),
        border: Border.all(color: AppTheme.borderOf(context)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category.name,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
                Text(
                  'Spent: ৳${formatAmount(spent)}'.tr(context),
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary(context),
                  ),
                ),
              ],
            ),
          ),
          OutlinedButton(
            onPressed: onPlan,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.primary,
              side: const BorderSide(color: AppTheme.primary),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text('Plan'.tr(context), style: const TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }
}
