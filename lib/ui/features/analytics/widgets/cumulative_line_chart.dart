import 'dart:math' as math;

import 'package:expense_tracker/l10n/app_localizations.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/icon_utils.dart';
import 'analytics_chart_card.dart';

/// Smooth, gradient-filled line showing the running total across the month.
class CumulativeLineChart extends StatelessWidget {
  const CumulativeLineChart({
    super.key,
    required this.cumulative,
    required this.color,
  });

  /// Index 0 is day 1; each value is the running total up to that day.
  final List<double> cumulative;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (cumulative.isEmpty) {
      return SizedBox(
        height: 180,
        child: Center(child: Text('No data for this month'.tr(context))),
      );
    }

    final peak = cumulative.fold(0.0, (max, v) => v > max ? v : max);
    final maxY = peak <= 0 ? 100.0 : peak * 1.05;
    final spots = <FlSpot>[
      const FlSpot(0, 0),
      ...cumulative.asMap().entries.map(
            (e) => FlSpot(e.key + 1.0, e.value),
          ),
    ];

    return SizedBox(
      height: 200,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: cumulative.length.toDouble() + 1,
          minY: 0,
          maxY: maxY,
          lineTouchData: LineTouchData(
            handleBuiltInTouches: true,
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => AppTheme.primaryDark,
              tooltipRoundedRadius: 8,
              getTooltipItems: (spots) => spots.map((spot) {
                final day = spot.x.toInt();
                final label = day == 0
                    ? 'Start'.tr(context)
                    : 'Day ${math.min(day, cumulative.length)}'.tr(context);
                return LineTooltipItem(
                  '$label\n৳${formatCurrency(spot.y)}',
                  const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                );
              }).toList(),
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
                  final day = value.toInt();
                  if (day < 1 || day > cumulative.length) {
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
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              // Straight segments keep the running total monotonic — curve
              // smoothing would introduce visual dips that can't happen here.
              isCurved: false,
              color: color,
              barWidth: 3,
              isStrokeCapRound: true,
              dotData: FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  colors: [
                    color.withValues(alpha: 0.28),
                    color.withValues(alpha: 0.0),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
