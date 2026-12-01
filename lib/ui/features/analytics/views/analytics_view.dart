import 'package:expense_tracker/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../domain/models/category.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/icon_utils.dart';
import '../../../core/widgets/compact_month_card.dart';
import '../../../core/widgets/glass_bottom_bar.dart';
import '../../home/view_models/home_view_model.dart';
import '../widgets/analytics_chart_card.dart';
import '../widgets/analytics_data.dart';
import '../widgets/analytics_summary.dart';
import '../widgets/category_donut_chart.dart';
import '../widgets/category_rank_list.dart';
import '../widgets/cumulative_line_chart.dart';
import '../widgets/daily_bar_chart.dart';
import '../widgets/monthly_comparison_chart.dart';
import '../widgets/weekly_spending_curve_card.dart';

/// Analytics screen with a category donut, daily bars, a cumulative trend line,
/// a six-month income/expense comparison and a ranked category breakdown.
///
/// Every chart shares the same palette and greenish theme as the rest of the
/// app, and reacts to the active type tab and selected month.
class AnalyticsView extends StatefulWidget {
  const AnalyticsView({super.key});

  @override
  State<AnalyticsView> createState() => _AnalyticsViewState();
}

class _AnalyticsViewState extends State<AnalyticsView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  static const List<String> _shortMonths = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HomeViewModel>();
    final selectedMonth = vm.selectedMonth;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.primary,
        elevation: 0,
        title: Row(
          children: [
            const Icon(Icons.bar_chart_rounded, color: Colors.white, size: 24),
            const SizedBox(width: 8),
            Text(
              'Analytics'.tr(context),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: CompactMonthCard(
                selectedMonth: selectedMonth,
                cycleLabel: vm.selectedCycle?.label,
                onMonthChanged: vm.setSelectedMonth,
                showArrows: false,
                backgroundColor: AppTheme.cardOf(context),
                textColor: AppTheme.textPrimary(context),
                yearColor: AppTheme.textSecondary(context),
              ),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          tabs: [
            Tab(text: 'Expense'.tr(context)),
            Tab(text: 'Income'.tr(context)),
            Tab(text: 'Others'.tr(context)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildAnalyticsTab(
            type: TransactionType.expense,
            vm: vm,
            selectedMonth: selectedMonth,
          ),
          _buildAnalyticsTab(
            type: TransactionType.income,
            vm: vm,
            selectedMonth: selectedMonth,
          ),
          _buildAnalyticsTab(
            type: TransactionType.other,
            vm: vm,
            selectedMonth: selectedMonth,
          ),
        ],
      ),
    );
  }

  Widget _buildAnalyticsTab({
    required TransactionType type,
    required HomeViewModel vm,
    required DateTime selectedMonth,
  }) {
    final cycle = vm.selectedCycle;
    final txList = vm.allTransactions.where((t) {
      if (t.type != type) return false;
      if (cycle != null) {
        return cycle.contains(t.date);
      }
      return t.date.year == selectedMonth.year &&
          t.date.month == selectedMonth.month;
    }).toList();

    if (txList.isEmpty) {
      return _buildEmptyState(type, selectedMonth);
    }

    // Category totals, largest first.
    final Map<String, double> catTotals = {};
    for (final t in txList) {
      catTotals[t.categoryId] = (catTotals[t.categoryId] ?? 0) + t.amount;
    }
    final grandTotal = catTotals.values.fold(0.0, (s, v) => s + v);
    final sortedEntries = catTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final slices = sortedEntries.asMap().entries.map((e) {
      return CategorySlice(
        id: e.value.key,
        name: _categoryName(context, vm, e.value.key),
        value: e.value.value,
        color: AnalyticsPalette.at(e.key),
      );
    }).toList();

    // Daily series for the bar + line charts.
    final daily = AnalyticsData.dailyTotals(
      vm.allTransactions,
      selectedMonth,
      type: type,
    );
    final cumulative = AnalyticsData.cumulative(daily);

    final days = AnalyticsData.maxDay(selectedMonth);
    final dailyAverage = days > 0 ? grandTotal / days : 0.0;
    final accent = AnalyticsPalette.forType(type);
    final months = AnalyticsData.monthsEndingAt(selectedMonth, 6);

    return ListView(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        GlassBottomBar.totalHeight(
              MediaQuery.viewPaddingOf(context).bottom,
            ) +
            20,
      ),
      children: [
        AnalyticsSummary(
          total: grandTotal,
          dailyAverage: dailyAverage,
          count: txList.length,
          topCategory: slices.isNotEmpty ? slices.first.name : '-',
          color: accent,
        ),
        const SizedBox(height: 14),

        WeeklySpendingCurveCard(
          transactions: txList,
          selectedMonth: selectedMonth,
        ),
        const SizedBox(height: 14),

        AnalyticsChartCard(
          title: 'Category breakdown'.tr(context),
          subtitle: 'Where your ${type.label.toLowerCase()} went this month'
              .tr(context),
          child: CategoryDonutChart(
            slices: slices,
            grandTotal: grandTotal,
          ),
        ),
        const SizedBox(height: 14),

        AnalyticsChartCard(
          title: 'Daily activity'.tr(context),
          subtitle:
              'Amount per day — ${_shortMonths[selectedMonth.month - 1]} ${selectedMonth.year}'
                  .tr(context),
          trailing: _LegendDot(color: accent, label: type.label.tr(context)),
          child: DailyBarChart(totals: daily, color: accent),
        ),
        const SizedBox(height: 14),

        AnalyticsChartCard(
          title: 'Cumulative trend'.tr(context),
          subtitle: 'How the total built up over the month'.tr(context),
          trailing: _LegendDot(color: accent, label: 'Running total'.tr(context)),
          child: CumulativeLineChart(cumulative: cumulative, color: accent),
        ),
        const SizedBox(height: 14),

        AnalyticsChartCard(
          title: '6-month comparison'.tr(context),
          subtitle: 'Income vs expense (last 6 months)'.tr(context),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _LegendDot(
                  color: AnalyticsPalette.income, label: 'Income'.tr(context)),
              const SizedBox(width: 8),
              _LegendDot(
                  color: AnalyticsPalette.expense, label: 'Expense'.tr(context)),
            ],
          ),
          child: MonthlyComparisonChart(
            months: months,
            transactions: vm.allTransactions,
          ),
        ),
        const SizedBox(height: 14),

        AnalyticsChartCard(
          title: 'Category ranking'.tr(context),
          subtitle: 'Top contributors this month'.tr(context),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: CategoryRankList(
            slices: slices,
            grandTotal: grandTotal,
            iconFor: (id) => _categoryIcon(vm, id),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildEmptyState(TransactionType type, DateTime selectedMonth) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.bar_chart_rounded,
                size: 32,
                color: Colors.grey.shade400,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'No ${type.label.toLowerCase()} data for this period'.tr(context),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary(context),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Transactions for this cycle will appear here as you log them'
                  .tr(context),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _categoryName(BuildContext context, HomeViewModel vm, String id) {
    final cat = vm.categoryById(id);
    return cat?.name ?? 'Unassigned'.tr(context);
  }

  IconData _categoryIcon(HomeViewModel vm, String id) {
    final cat = vm.categoryById(id);
    if (cat?.iconCodePoint != null) {
      return iconDataFromCodePoint(cat!.iconCodePoint!);
    }
    return Icons.label;
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: AppTheme.textSecondary(context),
          ),
        ),
      ],
    );
  }
}
