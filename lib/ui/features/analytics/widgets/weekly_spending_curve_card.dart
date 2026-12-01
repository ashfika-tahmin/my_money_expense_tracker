import 'package:flutter/material.dart';
import 'package:expense_tracker/domain/models/category.dart';
import 'package:expense_tracker/domain/models/transaction.dart';
import 'package:expense_tracker/ui/core/theme/app_theme.dart';
import 'package:expense_tracker/ui/core/utils/icon_utils.dart';

/// Weekly Spending Curve widget with dynamic heights scaling proportionally to weekly amounts.
class WeeklySpendingCurveCard extends StatelessWidget {
  const WeeklySpendingCurveCard({
    super.key,
    required this.transactions,
    required this.selectedMonth,
  });

  final List<Transaction> transactions;
  final DateTime selectedMonth;

  @override
  Widget build(BuildContext context) {
    // Group expense transactions into 4 weeks
    final weeklyTotals = [0.0, 0.0, 0.0, 0.0];

    for (final t in transactions) {
      if (t.type != TransactionType.expense) continue;
      final day = t.date.day;
      int weekIdx = ((day - 1) / 7).floor().clamp(0, 3);
      weeklyTotals[weekIdx] += t.amount;
    }

    final totalExpense = weeklyTotals.fold(0.0, (s, v) => s + v);
    final weeklyAvg = totalExpense / 4;

    double maxTotal = 0;
    int maxWeekIdx = 0;
    for (int i = 0; i < 4; i++) {
      if (weeklyTotals[i] > maxTotal) {
        maxTotal = weeklyTotals[i];
        maxWeekIdx = i;
      }
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Weekly Spending Curve',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryDark,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  '4 WEEKS',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF4B5563),
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            'Average ৳${formatAmount(weeklyAvg)} / week',
            style: TextStyle(
              fontSize: 12.5,
              color: Colors.grey.shade500,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(4, (i) {
              final isHighlighted = i == maxWeekIdx;
              final amt = weeklyTotals[i];
              // Dynamically scale bar height between min 28dp and max 84dp
              final double barHeight = maxTotal > 0
                  ? (28 + (amt / maxTotal) * 56).clamp(28.0, 84.0)
                  : 28.0;

              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '৳${formatAmount(amt)}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: isHighlighted ? AppTheme.primaryDark : Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: 84,
                    alignment: Alignment.bottomCenter,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 320),
                      curve: Curves.easeOutCubic,
                      width: 58,
                      height: barHeight,
                      decoration: BoxDecoration(
                        color: isHighlighted
                            ? const Color(0xFF0B1915)
                            : const Color(0xFFD4EDDF),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'W${i + 1}',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: isHighlighted ? FontWeight.bold : FontWeight.w600,
                      color: isHighlighted ? AppTheme.primaryDark : Colors.grey.shade500,
                    ),
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }
}
