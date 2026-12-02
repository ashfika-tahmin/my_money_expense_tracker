import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:expense_tracker/l10n/app_localizations.dart';
import '../../../../domain/models/category.dart';
import '../../../../domain/models/transaction.dart';
import '../../../../data/services/profile_settings_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/icon_utils.dart';
import '../../../core/widgets/add_transaction_sheet.dart';
import '../../../core/widgets/compact_month_card.dart';
import '../../../core/widgets/glass_bottom_bar.dart';
import '../../../core/widgets/home_shimmer_skeleton.dart';
import '../../../core/widgets/summary_card.dart';
import '../../budgets/views/budgets_view.dart';
import '../../budgets/widgets/budget_overview_card.dart';
import '../../notifications/views/reminder_settings_sheet.dart';
import '../../profile/views/profile_view.dart';
import '../../transactions/views/transactions_view.dart';
import '../view_models/home_view_model.dart';

/// The main home screen showing summary totals and recent transaction list grouped by day cards.
class HomeView extends StatefulWidget {
  const HomeView({super.key, this.onViewAllTransactions});

  final VoidCallback? onViewAllTransactions;

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  bool _balanceHidden = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final settings = ProfileSettingsService.instance;
      setState(() => _balanceHidden = settings.balanceHidden);
      context.read<HomeViewModel>().init();
    });
  }

  void _openAddSheet({Transaction? transaction}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddTransactionSheet(existing: transaction),
    );
  }

  void _openBudgetPlanner() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const BudgetsView()),
    );
  }

  Future<void> _openProfile() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ProfileView()),
    );
    if (mounted) {
      setState(() {});
    }
  }

  void _viewAllTransactions() {
    if (widget.onViewAllTransactions != null) {
      widget.onViewAllTransactions!();
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const TransactionsView()),
      );
    }
  }

  ImageProvider _avatarImage() {
    final path = ProfileSettingsService.instance.profileImagePath;
    if (path != null && path.isNotEmpty) {
      if (path.startsWith('http://') || path.startsWith('https://')) {
        return NetworkImage(path);
      }
      final file = File(path);
      if (file.existsSync()) {
        return FileImage(file);
      }
    }
    return const NetworkImage(
      'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=100',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListenableBuilder(
        listenable: context.read<HomeViewModel>(),
        builder: (context, _) {
          final vm = context.read<HomeViewModel>();

          if (vm.isLoading && !vm.hasLoaded) {
            return const HomeShimmerSkeleton();
          }

          if (vm.error != null) {
            return Center(
              child: Text(
                '${'Error:'.tr(context)} ${vm.error}',
                style: const TextStyle(color: Colors.red),
              ),
            );
          }

          return CustomScrollView(
            slivers: [
              // ── App bar matching Emerald Glass Finance theme
              SliverAppBar(
                expandedHeight: 70,
                pinned: true,
                backgroundColor: AppTheme.primary,
                title: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.account_balance_wallet,
                          color: Colors.white, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'My Money'.tr(context),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                          Text(
                            'Personal Finance'.tr(context),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                actions: [
                  Center(
                    child: CompactMonthCard(
                      selectedMonth: vm.selectedMonth,
                      cycleLabel: vm.selectedCycle?.label,
                      onMonthChanged: vm.setSelectedMonth,
                      showArrows: false,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    margin: const EdgeInsets.only(right: 14),
                    child: InkWell(
                      onTap: _openProfile,
                      customBorder: const CircleBorder(),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.35),
                                width: 1.2,
                              ),
                            ),
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.65),
                                  width: 1.2,
                                ),
                              ),
                              child: CircleAvatar(
                                radius: 17,
                                backgroundColor: Colors.grey.shade300,
                                backgroundImage: _avatarImage(),
                              ),
                            ),
                          ),
                          Positioned(
                            right: -2,
                            bottom: -2,
                            child: Container(
                              width: 18,
                              height: 18,
                              decoration: BoxDecoration(
                                color: const Color(0xFF105B3B),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xFFD4EDDF),
                                  width: 1.5,
                                ),
                              ),
                              child: const Icon(
                                Icons.category,
                                color: Colors.white,
                                size: 10,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              // ── Summary card (Current Balance)
              SliverToBoxAdapter(
                child: SummaryCard(
                  income: vm.totalIncome,
                  expense: vm.totalExpense,
                  other: vm.totalOther,
                  hidden: _balanceHidden,
                  onToggleHidden: (isHidden) {
                    setState(() => _balanceHidden = isHidden);
                    ProfileSettingsService.instance.setBalanceHidden(isHidden);
                  },
                ),
              ),

              // ── Budget planning shortcut
              SliverToBoxAdapter(
                child: BudgetOverviewCard(
                  onOpenPlan: _openBudgetPlanner,
                  useGradient: false,
                ),
              ),

              // ── Recent Activity header
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Recent Activity'.tr(context),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: AppTheme.textPrimary(context),
                        ),
                      ),
                      InkWell(
                        onTap: _viewAllTransactions,
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 4,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'View all'.tr(context),
                                style: TextStyle(
                                  color: AppTheme.accentOf(context),
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(width: 2),
                              Icon(
                                Icons.chevron_right,
                                size: 16,
                                color: AppTheme.accentOf(context),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ── Day-grouped list card or Empty State
              if (vm.recentTransactions.isEmpty)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: _EmptyState(),
                  ),
                )
              else
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final days = vm.sortedRecentDays;
                      final day = days[index];
                      final dayTx = vm.recentGroupedByDay[day]!;
                      return _HomeDayGroupCard(
                        day: day,
                        transactions: dayTx,
                        vm: vm,
                        onTapTx: (tx) => _openAddSheet(transaction: tx),
                        onDeleteTx: (tx) => vm.deleteTransaction(tx.id),
                      );
                    },
                    childCount: vm.sortedRecentDays.length,
                  ),
                ),

              SliverToBoxAdapter(
                child: SizedBox(
                  height: GlassBottomBar.totalHeight(
                    MediaQuery.viewPaddingOf(context).bottom,
                  ) + 70,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _HomeDayGroupCard extends StatelessWidget {
  const _HomeDayGroupCard({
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

    final shortWeekdays = [
      'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat',
    ];
    final shortMonths = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];

    final dayOfWeek = shortWeekdays[day.weekday % 7];
    final monthName = shortMonths[day.month - 1];

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    final target = DateTime(day.year, day.month, day.day);

    String prefix = '';
    if (target == today) {
      prefix = '${'Today'.tr(context)} · ';
    } else if (target == yesterday) {
      prefix = '${'Yesterday'.tr(context)} · ';
    }

    final dateHeaderStr = '$prefix${day.day} $monthName, $dayOfWeek';

    final isPositiveNet = netTotal >= 0;
    final badgeBg =
        isPositiveNet ? const Color(0xFFE8F5E9) : const Color(0xFFFFEBEE);
    final badgeTextColor =
        isPositiveNet ? AppTheme.primary : AppTheme.expenseColor;
    final badgeSign = isPositiveNet ? '+' : '-';

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Date Header Row
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  dateHeaderStr,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textSecondary(context),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$badgeSign৳${formatAmount(netTotal.abs())}',
                    style: TextStyle(
                      fontSize: 11.5,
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
                    Divider(
                        height: 1, color: Colors.grey.shade100, indent: 64),
                  _HomeTransactionRow(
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

class _HomeTransactionRow extends StatelessWidget {
  const _HomeTransactionRow({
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

    final hour =
        transaction.date.hour % 12 == 0 ? 12 : transaction.date.hour % 12;
    final min = transaction.date.minute.toString().padLeft(2, '0');
    final period = transaction.date.hour < 12 ? 'AM' : 'PM';
    final timeStr = '$hour:$min $period';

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
            title: Text('Delete Transaction'.tr(ctx)),
            content:
                Text('Are you sure you want to delete this entry?'.tr(ctx)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text('Cancel'.tr(ctx)),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                child: Text('Delete'.tr(ctx)),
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
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: catColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: catColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cat?.name ?? 'Unassigned'.tr(context),
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary(context),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '$sign৳${formatAmount(transaction.amount)}',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.bold,
                      color: amtColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    timeStr,
                    style: TextStyle(
                      fontSize: 11,
                      color: AppTheme.textSecondary(context),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.receipt_long_outlined,
            size: 64,
            color: Colors.grey.shade300,
          ),
          const SizedBox(height: 12),
          Text(
            'No recent transactions'.tr(context),
            style: TextStyle(
              fontSize: 16,
              color: AppTheme.textSecondary(context),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Transactions from today & previous day will appear here'.tr(context),
            style: TextStyle(
              color: AppTheme.textSecondary(context),
              fontSize: 13,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
