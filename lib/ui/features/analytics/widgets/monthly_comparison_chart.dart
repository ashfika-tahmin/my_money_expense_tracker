import 'dart:math' as math;

import 'package:expense_tracker/l10n/app_localizations.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/icon_utils.dart';
import '../../../../domain/models/category.dart';
import '../../../../domain/models/transaction.dart';
import 'analytics_chart_card.dart';
import 'analytics_data.dart';

/// Grouped bars comparing income vs expense over the last six months.
class MonthlyComparisonChart extends StatelessWidget {
  const MonthlyComparisonChart({
    super.key,
    required this.months,
    required this.transactions,
  });

  final List<DateTime> months;
  final List<Transaction> transactions;

  @override
  Widget build(BuildContext context) {
    final income = months
        .map((m) => AnalyticsData.monthTotal(transactions, m,
            type: TransactionType.income))
        .toList();
    final expense = months
        .map((m) => AnalyticsData.monthTotal(transactions, m,
            type: TransactionType.expense))
        .toList();
    final peak = math.max(
      income.fold(0.0, (max, v) => v > max ? v : max),
      expense.fold(0.0, (max, v) => v > max ? v : max),
    );
    final maxY = peak <= 0 ? 100.0 : peak * 1.1;

    return SizedBox(
      height: 200,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: maxY,
          minY: 0,
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => AppTheme.primaryDark,
              tooltipRoundedRadius: 8,
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                final m = months[group.x];
                final type =
                    rodIndex == 0 ? TransactionType.income : TransactionType.expense;
                return BarTooltipItem(
                  '${_monthName(m.month)}\n'
                  '${(type == TransactionType.income ? 'Income' : 'Expense').tr(context)}: '
                  '৳${formatCurrency(rod.toY)}',
                  const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                );
              },
            ),
          ),
          titlesData: FlTitlesData(
            show: true,
            topTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 26,
                getTitlesWidget: (value, meta) {
                  final i = value.toInt();
                  if (i < 0 || i >= months.length) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      _monthName(months[i].month),
                      style: TextStyle(
                        fontSize: 10,
                        color: AppTheme.textSecondary(context),
                      ),
                    ),
                  );
                },
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: maxY / 4,
                reservedSize: 38,
                getTitlesWidget: (value, meta) {
                  if (value == 0) return const SizedBox.shrink();
                  return Text(
                    compactAmount(value),
                    style: TextStyle(
                      fontSize: 10,
                      color: AppTheme.textSecondary(context),
                    ),
                  );
                },
              ),
            ),
          ),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (value) => FlLine(
              color: AppTheme.dividerOf(context),
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          barGroups: List.generate(months.length, (i) {
            return BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: income[i],
                  color: AnalyticsPalette.income,
                  width: 7,
                  borderRadius: BorderRadius.circular(3),
                ),
                BarChartRodData(
                  toY: expense[i],
                  color: AnalyticsPalette.expense,
                  width: 7,
                  borderRadius: BorderRadius.circular(3),
                ),
              ],
              barsSpace: 3,
            );
          }),
        ),
      ),
    );
  }

  static String _monthName(int month) {
    const names = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return names[month - 1];
  }
}
