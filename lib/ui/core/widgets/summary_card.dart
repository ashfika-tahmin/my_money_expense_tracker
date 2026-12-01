import 'package:flutter/material.dart';
import 'package:expense_tracker/l10n/app_localizations.dart';
import '../../../domain/models/category.dart';
import '../theme/app_theme.dart';
import '../utils/icon_utils.dart';

/// Displays income, expense, and balance summary cards.
///
/// Tapping the eye icon next to "Current Balance" toggles privacy mode,
/// replacing all amounts with •••• and persisting the preference.
class SummaryCard extends StatefulWidget {
  const SummaryCard({
    super.key,
    required this.income,
    required this.expense,
    required this.other,
    this.hidden = false,
    this.onToggleHidden,
  });

  final double income;
  final double expense;
  final double other;
  /// Initial hidden state (synced from [ProfileSettingsService]).
  final bool hidden;
  /// Called with the new hidden value whenever the user taps the eye icon.
  final ValueChanged<bool>? onToggleHidden;

  @override
  State<SummaryCard> createState() => _SummaryCardState();
}

class _SummaryCardState extends State<SummaryCard> {
  late bool _hidden;

  @override
  void initState() {
    super.initState();
    _hidden = widget.hidden;
  }

  @override
  void didUpdateWidget(SummaryCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.hidden != widget.hidden) {
      _hidden = widget.hidden;
    }
  }

  void _toggle() {
    setState(() => _hidden = !_hidden);
    widget.onToggleHidden?.call(_hidden);
  }

  double get _balance => widget.income - widget.expense;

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
            // ── Current Balance label + eye toggle
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Current Balance'.tr(context),
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: _toggle,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      _hidden
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      key: ValueKey(_hidden),
                      color: Colors.white60,
                      size: 18,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            // ── Balance amount
            Text(
              _hidden ? '••••••' : formatCurrency(_balance),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 25,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 10),
            // ── Income / Expense / Other tiles
            Row(
              children: [
                _SummaryTile(
                  label: 'Income'.tr(context),
                  amount: widget.income,
                  icon: Icons.arrow_downward_rounded,
                  color: const Color(0xFF80DEEA),
                  hidden: _hidden,
                ),
                const SizedBox(width: 8),
                _SummaryTile(
                  label: 'Expense'.tr(context),
                  amount: widget.expense,
                  icon: Icons.arrow_upward_rounded,
                  color: const Color(0xFFFF8A80),
                  hidden: _hidden,
                ),
                const SizedBox(width: 8),
                _SummaryTile(
                  label: 'Other'.tr(context),
                  amount: widget.other,
                  icon: Icons.swap_horiz_rounded,
                  color: const Color(0xFFFFD180),
                  hidden: _hidden,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.label,
    required this.amount,
    required this.icon,
    required this.color,
    this.hidden = false,
  });

  final String label;
  final double amount;
  final IconData icon;
  final Color color;
  final bool hidden;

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
                hidden ? '••••' : '৳${_fmt(amount)}',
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
