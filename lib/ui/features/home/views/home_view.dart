import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:expense_tracker/l10n/app_localizations.dart';
import '../../../../data/services/profile_settings_service.dart';
import '../../../../domain/models/category.dart';
import '../../../../domain/models/transaction.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/add_transaction_sheet.dart';
import '../../../core/widgets/compact_month_card.dart';
import '../../../core/widgets/glass_bottom_bar.dart';
import '../../../core/widgets/summary_card.dart';
import '../../../core/widgets/transaction_tile.dart';
import '../../budgets/views/budgets_view.dart';
import '../../budgets/widgets/budget_overview_card.dart';
import '../../profile/views/profile_view.dart';
import '../../transactions/views/transactions_view.dart';
import '../view_models/home_view_model.dart';

/// The main home screen showing summary totals and recent transaction list.
class HomeView extends StatefulWidget {
  const HomeView({super.key, this.onViewAllTransactions});

  final VoidCallback? onViewAllTransactions;

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  bool _balanceHidden = ProfileSettingsService.instance.balanceHidden;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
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
    if (!mounted) return;
    // The profile page may have changed the photo, name or preferences.
    setState(() {});
  }

  ImageProvider _avatarImage() {
    final path = ProfileSettingsService.instance.profileImagePath;
    if (path != null) return FileImage(File(path));
    return const NetworkImage(
      'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=200',
    );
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListenableBuilder(
        listenable: context.read<HomeViewModel>(),
        builder: (context, _) {
          final vm = context.read<HomeViewModel>();

          if (vm.isLoading) {
            return const Center(
              child: CircularProgressIndicator(color: AppTheme.primary),
            );
          }

          if (vm.error != null) {
            return Center(
              child: Text('Error: '.tr(context) + vm.error.toString(),
                  style: const TextStyle(color: Colors.red)),
            );
          }

          return CustomScrollView(
            slivers: [
              // ── App bar matching Image 1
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
                      child: const Icon(Icons.account_balance_wallet, color: Colors.white, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'My Money'.tr(context),
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                        Text(
                          'Personal Finance'.tr(context),
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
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
                      backgroundColor: AppTheme.cardOf(context),
                      textColor: AppTheme.textPrimary(context),
                      yearColor: AppTheme.textSecondary(context),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    margin: const EdgeInsets.only(right: 14),
                    child: InkWell(
                      onTap: _openProfile,
                      customBorder: const CircleBorder(),
                      child: Stack(
                        children: [
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: Colors.grey.shade300,
                            backgroundImage: _avatarImage(),
                          ),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: AppTheme.primary,
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: Colors.white, width: 2),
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
                child: BudgetOverviewCard(onOpenPlan: _openBudgetPlanner),
              ),

              // ── Recent Transactions header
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
                          padding: EdgeInsets.symmetric(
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
                              SizedBox(width: 2),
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

              // ── Day-grouped list or Empty State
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
                      // Calculate the flat index across all day groups
                      int cursor = 0;
                      for (final day in days) {
                        final dayTx = vm.recentGroupedByDay[day]!;
                        // header item
                        if (cursor == index) {
                          final dayIncome = dayTx
                              .where((t) =>
                                  t.type == TransactionType.income)
                              .fold(0.0, (s, t) => s + t.amount);
                          final dayExpense = dayTx
                              .where((t) =>
                                  t.type == TransactionType.expense)
                              .fold(0.0, (s, t) => s + t.amount);
                          return DateHeader(
                            date: day,
                            dayTotal: dayIncome - dayExpense,
                            dayIncome: dayIncome,
                            dayExpense: dayExpense,
                          );
                        }
                        cursor++;
                        // transaction items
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
                              onTap: () => _openAddSheet(transaction: tx),
                              onDelete: () =>
                                  vm.deleteTransaction(tx.id),
                            );
                          }
                          cursor++;
                        }
                      }
                      return null;
                    },
                    childCount: vm.sortedRecentDays.fold<int>(
                      0,
                      (sum, day) =>
                          sum + 1 + (vm.recentGroupedByDay[day]?.length ?? 0),
                    ),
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
            color: AppTheme.textSecondary(context),
          ),
          const SizedBox(height: 12),
          Text(
            'No recent transactions'.tr(context),
            style: TextStyle(
              fontSize: 16,
              color: AppTheme.textPrimary(context),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Transactions from today & previous day will appear here'
                .tr(context),
            style:
                TextStyle(color: AppTheme.textSecondary(context), fontSize: 13),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
