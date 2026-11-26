import 'package:flutter/material.dart';
import 'package:expense_tracker/l10n/app_localizations.dart';
import '../../../domain/models/category.dart';
import '../theme/app_theme.dart';
import '../utils/icon_utils.dart';

/// Displays income, expense, and balance summary cards.
class SummaryCard extends StatelessWidget {
  const SummaryCard({
    super.key,
    required this.income,
    required this.expense,
    required this.other,
  });

  final double income;
  final double expense;
  final double other;

  double get balance => income - expense;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryDark, AppTheme.primary, AppTheme.primaryLight],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          children: [
            // Current Balance row
            Column(
              children: [
                Text(
                  'Current Balance'.tr(context),
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _formatAmount(balance),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            // Income / Expense / Other row
            Row(
              children: [
                _SummaryTile(
                  label: 'Income'.tr(context),
                  amount: income,
                  icon: Icons.arrow_downward_rounded,
                  color: const Color(0xFF80DEEA),
                ),
                const SizedBox(width: 8),
                _SummaryTile(
                  label: 'Expense'.tr(context),
                  amount: expense,
                  icon: Icons.arrow_upward_rounded,
                  color: const Color(0xFFFF8A80),
                ),
                const SizedBox(width: 8),
                _SummaryTile(
                  label: 'Other'.tr(context),
                  amount: other,
                  icon: Icons.swap_horiz_rounded,
                  color: const Color(0xFFFFD180),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatAmount(double amount) {
    return formatCurrency(amount);
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.label,
    required this.amount,
    required this.icon,
    required this.color,
  });

  final String label;
  final double amount;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(height: 2),
            FittedBox(
              child: Text(
                '৳${_fmt(amount)}',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
            Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  String _fmt(double v) {
    return formatAmount(v);
  }
}

/// A compact chip showing a [TransactionType] with appropriate styling.
class TransactionTypeChip extends StatelessWidget {
  const TransactionTypeChip({
    super.key,
    required this.type,
    required this.isSelected,
    required this.onTap,
  });

  final TransactionType type;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = switch (type) {
      TransactionType.income => AppTheme.incomeColor,
      TransactionType.expense => AppTheme.expenseColor,
      TransactionType.other => AppTheme.otherColor,
    };
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? color : AppTheme.softSurfaceOf(context),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? color : AppTheme.borderOf(context),
          ),
        ),
        child: Text(
          type.label,
          style: TextStyle(
            color: isSelected ? Colors.white : AppTheme.textSecondary(context),
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}
