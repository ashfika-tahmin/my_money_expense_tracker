import 'package:flutter/material.dart';
import 'package:expense_tracker/l10n/app_localizations.dart';
import '../../../domain/models/category.dart';
import '../../../domain/models/transaction.dart';
import '../theme/app_theme.dart';
import '../utils/icon_utils.dart';

/// A single row in the transactions list showing amount, category, note and time.
class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.transaction,
    required this.category,
    this.subCategory,
    this.onTap,
    this.onDelete,
  });

  final Transaction transaction;
  final Category? category;
  final Category? subCategory;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final color = switch (transaction.type) {
      TransactionType.income => AppTheme.incomeColor,
      TransactionType.expense => AppTheme.expenseColor,
      TransactionType.other => AppTheme.otherColor,
    };

    final amountPrefix = switch (transaction.type) {
      TransactionType.income => '+',
      TransactionType.expense => '-',
      TransactionType.other => '±',
    };

    final iconData = category?.iconCodePoint != null
        ? iconDataFromCodePoint(category!.iconCodePoint!)
        : Icons.attach_money;

    final catColor = category?.colorValue != null
        ? Color(category!.colorValue!)
        : color;

    return Dismissible(
      key: Key(transaction.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.red),
      ),
      confirmDismiss: (_) async {
        return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text('Delete Transaction'.tr(context)),
            content: Text(
                'Are you sure you want to delete this entry?'.tr(context)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text('Cancel'.tr(context)),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                child: Text('Delete'.tr(context)),
              ),
            ],
          ),
        );
      },
      onDismissed: (_) => onDelete?.call(),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4.5),
        decoration: BoxDecoration(
          color: AppTheme.cardOf(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppTheme.borderOf(context),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.035),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: catColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(iconData, color: catColor, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          category?.name ?? 'Unknown'.tr(context),
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                            color: AppTheme.textPrimary(context),
                          ),
                        ),
                        if (subCategory != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            subCategory!.name,
                            style: TextStyle(
                              color: AppTheme.textSecondary(context),
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                        if (transaction.note != null &&
                            transaction.note!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            transaction.note!,
                            style: TextStyle(
                              color: AppTheme.textSecondary(context),
                              fontSize: 11,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$amountPrefix৳${_format(transaction.amount)}',
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          letterSpacing: 0.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _timeLabel(transaction.date),
                        style: TextStyle(
                          color: AppTheme.textSecondary(context),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _format(double v) {
    return formatAmount(v);
  }

  String _timeLabel(DateTime dt) {
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final min = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour < 12 ? 'AM' : 'PM';
    return '$hour:$min $period';
  }
}

/// A sticky date header shown above grouped transactions.
class DateHeader extends StatelessWidget {
  const DateHeader({
    super.key,
    required this.date,
    required this.dayTotal,
    required this.dayExpense,
    required this.dayIncome,
  });

  final DateTime date;
  final double dayTotal;
  final double dayExpense;
  final double dayIncome;

  @override
  Widget build(BuildContext context) {
    final months = [
      'Jan'.tr(context), 'Feb'.tr(context), 'Mar'.tr(context),
      'Apr'.tr(context), 'May'.tr(context), 'Jun'.tr(context),
      'Jul'.tr(context), 'Aug'.tr(context), 'Sep'.tr(context),
      'Oct'.tr(context), 'Nov'.tr(context), 'Dec'.tr(context),
    ];
    final weekdays = [
      'Monday'.tr(context), 'Tuesday'.tr(context), 'Wednesday'.tr(context),
      'Thursday'.tr(context), 'Friday'.tr(context), 'Saturday'.tr(context),
      'Sunday'.tr(context),
    ];
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    final target = DateTime(date.year, date.month, date.day);

    String prefix = '';
    if (target == today) {
      prefix = '${'Today'.tr(context)} · ';
    } else if (target == yesterday) {
      prefix = '${'Yesterday'.tr(context)} · ';
    }
    final label = '$prefix${date.day} ${months[date.month - 1]}, ${weekdays[date.weekday - 1]}';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: AppTheme.textPrimary(context),
              ),
            ),
          ),
          if (dayIncome > 0)
            Text(
              '+৳${_fmt(dayIncome)}',
              style: const TextStyle(
                color: AppTheme.incomeColor,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          if (dayIncome > 0 && dayExpense > 0) const SizedBox(width: 8),
          if (dayExpense > 0)
            Text(
              '-৳${_fmt(dayExpense)}',
              style: const TextStyle(
                color: AppTheme.expenseColor,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
    );
  }

  String _fmt(double v) {
    return formatAmount(v);
  }
}
