import 'dart:math' as math;

import 'package:expense_tracker/l10n/app_localizations.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/icon_utils.dart';
import 'analytics_chart_card.dart';

/// Vertical bars showing how much was spent/earned on each day of the month.
class DailyBarChart extends StatelessWidget {
  const DailyBarChart({
    super.key,
    required this.totals,
    required this.color,
  });

  /// Index 0 is day 1 of the month.
  final List<double> totals;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (totals.isEmpty) {
      return SizedBox(
        height: 180,
        child: Center(child: Text('No data for this month'.tr(context))),
      );
    }

    final peak = totals.fold(0.0, (max, v) => v > max ? v : max);
    final maxY = _niceMax(peak);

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
                return BarTooltipItem(
                  '${'Day ${group.x + 1}'.tr(context)}\n'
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
                interval: 5,
                reservedSize: 24,
                getTitlesWidget: (value, meta) {
                  final day = value.toInt() + 1;
                  if (day < 1 || day > totals.length) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      '$day',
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
          barGroups: List.generate(totals.length, (i) {
            final amount = totals[i];
            return BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: amount,
                  color: amount > 0 ? color : const Color(0xFFEEF1EE),
                  width: totals.length > 20 ? 5 : 10,
                  borderRadius: BorderRadius.circular(3),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }

  static double _niceMax(double value) {
    if (value <= 0) return 100;
    final exponent = value.floor().toString().length - 1;
    final magnitude = math.pow(10, exponent).toDouble();
    final n = value / magnitude;
    final step = n <= 1 ? 1.0 : n <= 2 ? 2.0 : n <= 5 ? 5.0 : 10.0;
    return step * magnitude;
  }
}
