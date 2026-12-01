import 'dart:io';

import 'package:expense_tracker/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../../data/services/export_service.dart';
import '../../../../domain/models/category.dart';
import '../../../../domain/models/transaction.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/icon_utils.dart';
import '../../../core/widgets/add_transaction_sheet.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/glass_bottom_bar.dart';
import '../../home/view_models/home_view_model.dart';
import '../widgets/export_sheet.dart';

/// A filter chip bar for filtering transactions by type.
class FilterBar extends StatelessWidget {
  const FilterBar({super.key, required this.selected, required this.onChanged});

  final TransactionType? selected;
  final ValueChanged<TransactionType?> onChanged;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          _chip(context, null, 'All'.tr(context), Colors.grey),
          const SizedBox(width: 8),
          _chip(
            context,
            TransactionType.income,
            'Income'.tr(context),
            AppTheme.incomeColor,
          ),
          const SizedBox(width: 8),
          _chip(
            context,
            TransactionType.expense,
            'Expense'.tr(context),
            AppTheme.expenseColor,
          ),
          const SizedBox(width: 8),
          _chip(
            context,
            TransactionType.other,
            'Other'.tr(context),
            AppTheme.otherColor,
          ),
        ],
      ),
    );
  }

  Widget _chip(
    BuildContext context,
    TransactionType? type,
    String label,
    Color color,
  ) {
    final isSelected = selected == type;
    return GestureDetector(
      onTap: () => onChanged(type),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? color : AppTheme.softSurfaceOf(context),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? color : AppTheme.borderOf(context),
          ),
        ),
        child: Text(
          label,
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

/// Full transaction history view with previous AppBar layout & reference day-grouped card list.
class TransactionsView extends StatefulWidget {
  const TransactionsView({super.key});

  @override
  State<TransactionsView> createState() => _TransactionsViewState();
}

/// Quick date ranges offered by the app-bar filter.
enum _DateFilter { all, week, month, period, unassigned }

class _TransactionsViewState extends State<TransactionsView> {
  TransactionType? _filter;
  String _search = '';

  _DateFilter _dateFilter = _DateFilter.all;
  DateTimeRange? _customRange;

  /// Range the list is filtered by right now (null → no date filter).
  DateTimeRange? get _activeDateRange => switch (_dateFilter) {
    _DateFilter.all || _DateFilter.unassigned => null,
    _DateFilter.week => _rollingRange(7),
    _DateFilter.month => _rollingRange(30),
    _DateFilter.period => _customRange,
  };

  /// Rolling window ending today, starting [daysAgo] days back.
  static DateTimeRange _rollingRange(int daysAgo) {
    final today = _today();
    return DateTimeRange(
      start: DateTime(today.year, today.month, today.day - daysAgo),
      end: today,
    );
  }

  /// Fresh "Period" default: today → 15 days ago.
  static DateTimeRange _defaultRange() {
    final today = _today();
    return DateTimeRange(
      start: DateTime(today.year, today.month, today.day - 15),
      end: today,
    );
  }

  static DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  void _onDateFilterSelected(_DateFilter value) {
    if (value == _DateFilter.period) {
      _openPeriodCard();
      return;
    }
    // Tapping the already-active range clears the filter.
    setState(() {
      _dateFilter = _dateFilter == value ? _DateFilter.all : value;
    });
  }

  Future<void> _openPeriodCard() async {
    final range = await showDialog<DateTimeRange>(
      context: context,
      builder: (_) =>
          _PeriodRangeCard(initial: _customRange ?? _defaultRange()),
    );
    if (range == null || !mounted) return;
    setState(() {
      _customRange = range;
      _dateFilter = _DateFilter.period;
    });
  }

  void _openAddSheet(BuildContext context, {Transaction? transaction}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddTransactionSheet(existing: transaction),
    );
  }

  PopupMenuItem<_DateFilter> _filterMenuItem(
    _DateFilter value,
    String label,
    String hint,
  ) {
    final isActive = _dateFilter == value;
    return PopupMenuItem(
      value: value,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 22,
            child: isActive
                ? Icon(Icons.check, size: 18, color: AppTheme.accentOf(context))
                : null,
          ),
          const SizedBox(width: 6),
          Text(label),
          const SizedBox(width: 8),
          Text(
            hint,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: AppTheme.textSecondary(context),
            ),
          ),
        ],
      ),
    );
  }

  /// Opens the export sheet, then the system share sheet for the file.
  Future<void> _exportTransactions() async {
    final file = await showModalBottomSheet<File>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const ExportSheet(),
    );
    if (file == null || !mounted) return;
    await _shareExport(file);
  }

  Future<void> _shareExport(File file) async {
    try {
      final renderObject = context.findRenderObject();
      final box = renderObject is RenderBox ? renderObject : null;
      final origin = (box == null || !box.hasSize)
          ? null
          : box.localToGlobal(Offset.zero) & box.size;
      await ExportService.instance.shareFile(file, sharePositionOrigin: origin);
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        'Could not open the share sheet.'.tr(context),
        tone: AppSnackBarTone.error,
        icon: Icons.ios_share,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'All Transactions'.tr(context),
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          // ── Export icon button in circular white card
          Container(
            margin: const EdgeInsets.only(right: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: IconButton(
              tooltip: 'Export'.tr(context),
              onPressed: _exportTransactions,
              icon: const Icon(Icons.ios_share, color: Colors.white, size: 19),
            ),
          ),
          // ── Date filter popup button in circular white card
          Container(
            margin: const EdgeInsets.only(right: 14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: PopupMenuButton<_DateFilter>(
              tooltip: 'Date filter'.tr(context),
              onSelected: _onDateFilterSelected,
              icon: Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    _dateFilter == _DateFilter.all
                        ? Icons.tune_rounded
                        : Icons.filter_alt,
                    color: Colors.white,
                    size: 19,
                  ),
                  if (_dateFilter != _DateFilter.all)
                    Positioned(
                      top: -2,
                      right: -2,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppTheme.primaryDark),
                        ),
                      ),
                    ),
                ],
              ),
              itemBuilder: (context) => [
                _filterMenuItem(
                  _DateFilter.week,
                  'Week'.tr(context),
                  'Last 7 days'.tr(context),
                ),
                _filterMenuItem(
                  _DateFilter.month,
                  'Month'.tr(context),
                  'Last 30 days'.tr(context),
                ),
                _filterMenuItem(
                  _DateFilter.period,
                  'Period'.tr(context),
                  'Custom'.tr(context),
                ),
                _filterMenuItem(
                  _DateFilter.unassigned,
                  'Unassigned'.tr(context),
                  'In cycle gaps'.tr(context),
                ),
              ],
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(50),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _search = v.toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Search transactions...'.tr(context),
                hintStyle: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 14.5,
                  color: Color(0xFF97A19A),
                ),
                prefixIcon: const Icon(Icons.search, size: 20),
                prefixIconColor: AppTheme.fieldIcon,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 10,
                  horizontal: 4,
                ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: const BorderSide(color: AppTheme.primaryLighter),
                ),
              ),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          FilterBar(
            selected: _filter,
            onChanged: (t) => setState(() => _filter = t),
          ),
          Expanded(
            child: ListenableBuilder(
              listenable: context.read<HomeViewModel>(),
              builder: (context, _) {
                final vm = context.read<HomeViewModel>();
                final dateRange = _activeDateRange;
                final source = _dateFilter == _DateFilter.unassigned
                    ? vm.unassignedTransactions
                    : (dateRange != null
                          ? vm.allTransactions
                          : vm.transactions);
                final txList = source.where((t) {
                  if (dateRange != null) {
                    final day = DateTime(t.date.year, t.date.month, t.date.day);
                    if (day.isBefore(dateRange.start) ||
                        day.isAfter(dateRange.end)) {
                      return false;
                    }
                  }
                  if (_filter != null && t.type != _filter) return false;
                  if (_search.isNotEmpty) {
                    final cat = vm.categoryById(t.categoryId);
                    final note = t.note?.toLowerCase() ?? '';
                    final catName = cat?.name.toLowerCase() ?? '';
                    if (!note.contains(_search) && !catName.contains(_search)) {
                      return false;
                    }
                  }
                  return true;
                }).toList();

                if (txList.isEmpty) {
                  return Center(
                    child: Text(
                      dateRange != null
                          ? 'No transactions in the selected dates'.tr(context)
                          : 'No transactions found'.tr(context),
                      style: TextStyle(color: AppTheme.textSecondary(context)),
                    ),
                  );
                }

                // Group by day (normalized to midnight)
                final groupedByDay = <DateTime, List<Transaction>>{};
                for (final tx in txList) {
                  final day = DateTime(
                    tx.date.year,
                    tx.date.month,
                    tx.date.day,
                  );
                  groupedByDay.putIfAbsent(day, () => []).add(tx);
                }
                final sortedDays = groupedByDay.keys.toList()
                  ..sort((a, b) => b.compareTo(a));

                return ListView.builder(
                  padding: EdgeInsets.only(
                    top: 8,
                    bottom:
                        GlassBottomBar.totalHeight(
                          MediaQuery.viewPaddingOf(context).bottom,
                        ) +
                        70,
                  ),
                  itemCount: sortedDays.length,
                  itemBuilder: (context, index) {
                    final day = sortedDays[index];
                    final dayTx = groupedByDay[day]!;
                    return _DayGroupCard(
                      day: day,
                      transactions: dayTx,
                      vm: vm,
                      onTapTx: (tx) => _openAddSheet(context, transaction: tx),
                      onDeleteTx: (tx) => vm.deleteTransaction(tx.id),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _DayGroupCard extends StatelessWidget {
  const _DayGroupCard({
    required this.day,
    required this.transactions,
    required this.vm,
    required this.onTapTx,
    required this.onDeleteTx,
  });

  final DateTime day;
  final List<Transaction> transactions;
  final HomeViewModel vm;
  final ValueChanged<Transaction> onTapTx;
  final ValueChanged<Transaction> onDeleteTx;

  @override
  Widget build(BuildContext context) {
    final dayIncome = transactions
        .where((t) => t.type == TransactionType.income)
        .fold(0.0, (s, t) => s + t.amount);
    final dayExpense = transactions
        .where((t) => t.type == TransactionType.expense)
        .fold(0.0, (s, t) => s + t.amount);
    final netTotal = dayIncome - dayExpense;

    final weekdays = [
      'SUNDAY',
      'MONDAY',
      'TUESDAY',
      'WEDNESDAY',
      'THURSDAY',
      'FRIDAY',
      'SATURDAY',
    ];
    final months = [
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MAY',
      'JUN',
      'JUL',
      'AUG',
      'SEP',
      'OCT',
      'NOV',
      'DEC',
    ];
    final dayOfWeek = weekdays[day.weekday % 7];
    final monthName = months[day.month - 1];
    final dateHeaderStr = '$dayOfWeek, ${day.day} $monthName';

    final isPositiveNet = netTotal >= 0;
    final badgeBg = isPositiveNet
        ? const Color(0xFFE8F5E9)
        : const Color(0xFFFFEBEE);
    final badgeTextColor = isPositiveNet
        ? AppTheme.primary
        : AppTheme.expenseColor;
    final badgeSign = isPositiveNet ? '+' : '-';

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Date Header Row
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  dateHeaderStr,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF6B7280),
                    letterSpacing: 0.5,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$badgeSign৳${formatAmount(netTotal.abs())}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: badgeTextColor,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Card Wrapping All Transactions for this Day
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.grey.shade200),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.02),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                for (int i = 0; i < transactions.length; i++) ...[
                  if (i > 0)
                    Divider(height: 1, color: Colors.grey.shade100, indent: 64),
                  _DayTransactionRow(
                    transaction: transactions[i],
                    vm: vm,
                    onTap: () => onTapTx(transactions[i]),
                    onDelete: () => onDeleteTx(transactions[i]),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DayTransactionRow extends StatelessWidget {
  const _DayTransactionRow({
    required this.transaction,
    required this.vm,
    required this.onTap,
    required this.onDelete,
  });

  final Transaction transaction;
  final HomeViewModel vm;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final cat = vm.categoryById(transaction.categoryId);
    final sub = transaction.subCategoryId != null
        ? vm.categoryById(transaction.subCategoryId!)
        : null;

    final catColor = cat?.colorValue != null
        ? Color(cat!.colorValue!)
        : AppTheme.primary;
    final icon = cat?.iconCodePoint != null
        ? iconDataFromCodePoint(cat!.iconCodePoint!)
        : Icons.receipt_long;

    final isIncome = transaction.type == TransactionType.income;
    final sign = isIncome ? '+' : '-';
    final amtColor = isIncome ? AppTheme.primary : AppTheme.expenseColor;

    String subtitle = '';
    if (sub != null) {
      subtitle = sub.name;
    }
    if (transaction.note != null && transaction.note!.isNotEmpty) {
      if (subtitle.isNotEmpty) {
        subtitle += ' • ${transaction.note}';
      } else {
        subtitle = transaction.note!;
      }
    }
    if (subtitle.isEmpty) {
      subtitle = transaction.type.label;
    }

    return Dismissible(
      key: Key(transaction.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.red),
      ),
      confirmDismiss: (_) async {
        final confirm = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Delete Transaction'),
            content: const Text('Delete this transaction?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                child: const Text('Delete'),
              ),
            ],
          ),
        );
        if (confirm == true) onDelete();
        return confirm;
      },
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: catColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: catColor, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          cat?.name ?? 'Unassigned',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1F2937),
                          ),
                        ),
                        if (isIncome) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8F5E9),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'INCOME',
                              style: TextStyle(
                                color: AppTheme.primary,
                                fontSize: 9.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Colors.grey.shade500,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '$sign৳${formatAmount(transaction.amount)}',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: amtColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PeriodRangeCard extends StatefulWidget {
  const _PeriodRangeCard({required this.initial});
  final DateTimeRange initial;

  @override
  State<_PeriodRangeCard> createState() => _PeriodRangeCardState();
}

class _PeriodRangeCardState extends State<_PeriodRangeCard> {
  late DateTimeRange _range = widget.initial;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Custom Period'.tr(context)),
      content: SizedBox(
        width: 300,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text('Start Date'.tr(context)),
              subtitle: Text(DateFormat('yyyy-MM-dd').format(_range.start)),
              trailing: const Icon(Icons.calendar_today),
              onTap: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: _range.start,
                  firstDate: DateTime(2000),
                  lastDate: DateTime.now(),
                );
                if (date != null) {
                  setState(() {
                    _range = DateTimeRange(start: date, end: _range.end);
                  });
                }
              },
            ),
            ListTile(
              title: Text('End Date'.tr(context)),
              subtitle: Text(DateFormat('yyyy-MM-dd').format(_range.end)),
              trailing: const Icon(Icons.calendar_today),
              onTap: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: _range.end,
                  firstDate: DateTime(2000),
                  lastDate: DateTime.now(),
                );
                if (date != null) {
                  setState(() {
                    _range = DateTimeRange(start: _range.start, end: date);
                  });
                }
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Cancel'.tr(context)),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, _range),
          child: Text('Apply'.tr(context)),
        ),
      ],
    );
  }
}
