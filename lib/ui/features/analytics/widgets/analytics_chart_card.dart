import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../../domain/models/category.dart';

/// Shared palette for every analytics chart. Keeping one palette means the
/// donut, bars and lines all use the same colour for a given category rank.
class AnalyticsPalette {
  AnalyticsPalette._();

  static const List<Color> colors = [
    Color(0xFFFDD835), // Pastel Yellow
    Color(0xFF4FC3F7), // Sky Blue
    Color(0xFFF48FB1), // Soft Pink
    Color(0xFF81C784), // Soft Green
    Color(0xFFFFB74D), // Soft Orange
    Color(0xFFEF5350), // Coral Red
    Color(0xFF26A69A), // Teal
    Color(0xFFAB47BC), // Purple
    Color(0xFF7E57C2), // Deep Violet
    Color(0xFF29B6F6), // Vibrant Cyan
  ];

  static Color at(int index) => colors[index % colors.length];

  static const Color income = AppTheme.incomeColor;
  static const Color expense = AppTheme.expenseColor;
  static const Color other = AppTheme.otherColor;

  static Color forType(TransactionType type) => switch (type) {
        TransactionType.income => income,
        TransactionType.expense => expense,
        TransactionType.other => other,
      };
}

/// One category's contribution to a chart, with its resolved name and colour.
class CategorySlice {
  const CategorySlice({
    required this.id,
    required this.name,
    required this.value,
    required this.color,
  });

  final String id;
  final String name;
  final double value;
  final Color color;
}

/// Short axis label (e.g. 25,000 -> "25k", 1,200 -> "1.2k").
String compactAmount(double value) {
  final abs = value.abs();
  if (abs >= 1_000_000) {
    return '${(value / 1_000_000).toStringAsFixed(1)}m';
  }
  if (abs >= 1000) {
    final k = value / 1000;
    return '${k.toStringAsFixed(k.abs() >= 10 ? 0 : 1)}k';
  }
  return value.toStringAsFixed(0);
}

/// White card with a title/subtitle header used to wrap every chart.
class AnalyticsChartCard extends StatelessWidget {
  const AnalyticsChartCard({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(16, 16, 12, 16),
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppTheme.cardOf(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderOf(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary(context),
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppTheme.textSecondary(context),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}
