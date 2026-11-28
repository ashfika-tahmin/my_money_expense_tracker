import 'dart:io';

import 'package:expense_tracker/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../../data/services/export_service.dart';
import '../../../../domain/models/category.dart';
import '../../../../domain/models/transaction.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/add_transaction_sheet.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/glass_bottom_bar.dart';
import '../../../core/widgets/transaction_tile.dart';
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

/// Full transaction history view with type filter and search matching Home page date grouping.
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
    // Cancel (or tap outside) → no filter is applied.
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
    // Sheet dismissed (back / outside tap) → nothing to share, not an error.
    if (file == null || !mounted) return;
    await _shareExport(file);
  }

  Future<void> _shareExport(File file) async {
    try {
      final renderObject = context.findRenderObject();
      final box = renderObject is RenderBox ? renderObject : null;
      // iPad requires an anchor rectangle for the share popover.
      final origin = (box == null || !box.hasSize)
          ? null
          : box.localToGlobal(Offset.zero) & box.size;
      // A dismissed share sheet (ShareResultStatus.dismissed) is a normal
      // outcome, so the result is deliberately not treated as an error.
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
        title: Text('All Transactions'.tr(context)),
        actions: [
          // ── Export (JSON / Excel / PDF)
          IconButton(
            tooltip: 'Export'.tr(context),
            onPressed: _exportTransactions,
            icon: const Icon(Icons.ios_share),
          ),
          // ── Date filter: Week / Month / Period
          PopupMenuButton<_DateFilter>(
            tooltip: 'Date filter'.tr(context),
            onSelected: _onDateFilterSelected,
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  _dateFilter == _DateFilter.all
                      ? Icons.filter_alt_outlined
                      : Icons.filter_alt,
                ),
                if (_dateFilter != _DateFilter.all)
                  Positioned(
                    top: -2,
                    right: -2,
                    child: Container(
                      width: 9,
                      height: 9,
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
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(50),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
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

                // Calculate item count across all day groups (headers + items)
                int totalCount = 0;
                for (final day in sortedDays) {
                  totalCount += 1; // DateHeader
                  totalCount += groupedByDay[day]!.length; // Transactions
                }

                return ListView.builder(
                  padding: EdgeInsets.only(
                    bottom:
                        GlassBottomBar.totalHeight(
                          MediaQuery.viewPaddingOf(context).bottom,
                        ) +
                        70,
                  ),
                  itemCount: totalCount,
                  itemBuilder: (context, index) {
                    int cursor = 0;
                    for (final day in sortedDays) {
                      final dayTx = groupedByDay[day]!;
                      if (cursor == index) {
                        final dayIncome = dayTx
                            .where((t) => t.type == TransactionType.income)
                            .fold(0.0, (s, t) => s + t.amount);
                        final dayExpense = dayTx
                            .where((t) => t.type == TransactionType.expense)
                            .fold(0.0, (s, t) => s + t.amount);
                        return DateHeader(
                          date: day,
                          dayTotal: dayIncome - dayExpense,
                          dayIncome: dayIncome,
                          dayExpense: dayExpense,
                        );
                      }
                      cursor++;
                      for (final tx in dayTx) {
                        if (cursor == index) {
                          final cat = vm.categoryById(tx.categoryId);
                          final sub = tx.subCategoryId != null
                              ? vm.categoryById(tx.subCategoryId!)
                              : null;
                          return TransactionTile(
                            transaction: tx,
                            category: cat,
                            subCategory: sub,
                            onTap: () =>
                                _openAddSheet(context, transaction: tx),
                            onDelete: () => vm.deleteTransaction(tx.id),
                          );
                        }
                        cursor++;
                      }
                    }
                    return const SizedBox.shrink();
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

/// Simple date range picker dialog for the "Period" filter.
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
