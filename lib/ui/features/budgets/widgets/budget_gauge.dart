import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:expense_tracker/l10n/app_localizations.dart';
import '../../../../domain/models/budget.dart';
import '../../../core/theme/app_theme.dart';

/// Accent colour for a [BudgetStatus].
Color budgetStatusColor(BudgetStatus status) {
  return switch (status) {
    BudgetStatus.safe => AppTheme.primary,
    BudgetStatus.watch => const Color(0xFFFFA726),
    BudgetStatus.over => AppTheme.expenseColor,
  };
}

/// Soft background colour for a [BudgetStatus] on light surfaces.
Color budgetStatusBackground(BudgetStatus status) {
  return switch (status) {
    BudgetStatus.safe => const Color(0xFFE8F5E9),
    BudgetStatus.watch => const Color(0xFFFFF3E0),
    BudgetStatus.over => const Color(0xFFFFEBEE),
  };
}

/// Readable text colour for a [BudgetStatus] on dark/green surfaces.
Color budgetStatusOnDarkColor(BudgetStatus status) {
  return switch (status) {
    BudgetStatus.safe => const Color(0xFFA5D6A7),
    BudgetStatus.watch => const Color(0xFFFFE082),
    BudgetStatus.over => const Color(0xFFFF8A80),
  };
}

/// A compact pill showing the status of a budget.
class BudgetStatusChip extends StatelessWidget {
  const BudgetStatusChip({
    super.key,
    required this.status,
    this.onDark = false,
  });

  final BudgetStatus status;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final bg = onDark
        ? Colors.white.withValues(alpha: 0.18)
        : budgetStatusBackground(status);
    final fg = onDark
        ? budgetStatusOnDarkColor(status)
        : budgetStatusColor(status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status.label.tr(context),
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: fg,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

/// Circular gauge showing how much of a budget has been consumed.
class BudgetGauge extends StatelessWidget {
  const BudgetGauge({
    super.key,
    required this.ratio,
    required this.status,
    this.size = 96,
    this.stroke = 11,
    this.trackColor = const Color(0xFFE8F5E9),
    this.textColor,
    this.subTextColor,
    this.label = 'used',
  });

  /// Fraction consumed; values above 1 render as a full ring.
  final double ratio;
  final BudgetStatus status;
  final double size;
  final double stroke;
  final Color trackColor;
  final Color? textColor;
  final Color? subTextColor;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final clamped = ratio.clamp(0.0, 1.0).toDouble();
    final percent = (ratio * 100).round();
    final color = budgetStatusColor(status);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          PieChart(
            PieChartData(
              sections: [
                if (clamped > 0)
                  PieChartSectionData(
                    color: color,
                    value: clamped,
                    radius: stroke,
                    title: '',
                  ),
                if (clamped < 1)
                  PieChartSectionData(
                    color: trackColor,
                    value: 1 - clamped,
                    radius: stroke,
                    title: '',
                  ),
              ],
              centerSpaceRadius: size / 2 - stroke,
              sectionsSpace: 0,
              startDegreeOffset: -90,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$percent%',
                style: TextStyle(
                  fontSize: size * 0.21,
                  fontWeight: FontWeight.bold,
                  color: textColor ?? AppTheme.textPrimary(context),
                  height: 1,
                ),
              ),
              if (label != null) ...[
                const SizedBox(height: 2),
                Text(
                  label!.tr(context),
                  style: TextStyle(
                    fontSize: size * 0.115,
                    fontWeight: FontWeight.w500,
                    color: subTextColor ?? AppTheme.textSecondary(context),
                    height: 1,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
