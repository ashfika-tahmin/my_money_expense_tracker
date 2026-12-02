import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:expense_tracker/l10n/app_localizations.dart';

import '../widgets/glass_bottom_bar.dart';
import '../widgets/add_transaction_sheet.dart';
import '../../features/analytics/views/analytics_view.dart';
import '../../features/budgets/view_models/budget_view_model.dart';
import '../../features/categories/views/categories_view.dart';
import '../../features/home/view_models/home_view_model.dart';
import '../../features/home/views/home_view.dart';
import '../../features/transactions/views/transactions_view.dart';

/// Root shell: floating glass bottom bar + iPhone-style tab transitions.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell>
    with SingleTickerProviderStateMixin {
  /// Target tab — drives the glass bar's selection lens immediately.
  int _selectedIndex = 0;

  /// Page currently rendered by the [IndexedStack]. Swapped at the midpoint
  /// of a transition so every tab keeps its scroll position and state alive.
  int _displayedIndex = 0;

  bool _isTransitioning = false;
  int? _pendingIndex;

  // Content-transition state (read while painting).
  bool _incoming = false;
  int _slideSign = 1;
  Curve _transitionCurve = Curves.easeOutCubic;

  late final AnimationController _contentController;

  HomeViewModel? _homeVm;
  bool _budgetSyncScheduled = false;

  List<GlassNavItem> _destinations(BuildContext context) => [
        GlassNavItem(
          icon: Icons.home_outlined,
          activeIcon: Icons.home,
          label: 'Home'.tr(context),
        ),
        GlassNavItem(
          icon: Icons.swap_horiz_outlined,
          activeIcon: Icons.swap_horiz,
          label: 'Transactions'.tr(context),
        ),
        GlassNavItem(
          icon: Icons.category_outlined,
          activeIcon: Icons.category,
          label: 'Categories'.tr(context),
        ),
        GlassNavItem(
          icon: Icons.bar_chart_outlined,
          activeIcon: Icons.bar_chart,
          label: 'Insights'.tr(context),
        ),
      ];

  @override
  void initState() {
    super.initState();
    _contentController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 160),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<BudgetViewModel>().init();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Keep budget spending totals in sync whenever transactions change.
    final homeVm = context.read<HomeViewModel>();
    if (!identical(_homeVm, homeVm)) {
      _homeVm?.removeListener(_onHomeDataChanged);
      _homeVm = homeVm;
      _homeVm?.addListener(_onHomeDataChanged);
    }
  }

  void _onHomeDataChanged() {
    if (_budgetSyncScheduled) return;
    _budgetSyncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _budgetSyncScheduled = false;
      if (!mounted) return;
      context.read<BudgetViewModel>().refresh();
    });
  }

  @override
  void dispose() {
    _homeVm?.removeListener(_onHomeDataChanged);
    _contentController.dispose();
    super.dispose();
  }

  // ── Tab switching ──────────────────────────────────────────────────────────

  void _onTabSelected(int index) {
    if (!_isTransitioning && index == _displayedIndex) return;
    HapticFeedback.selectionClick().ignore();
    setState(() => _selectedIndex = index);
    if (_isTransitioning) {
      _pendingIndex = index;
      return;
    }
    _transitionTo(index);
  }

  void _transitionTo(int nextIndex) {
    final oldIndex = _displayedIndex;
    _slideSign = nextIndex > oldIndex ? 1 : -1;
    _transitionCurve = Curves.easeOutCubic;
    _isTransitioning = true;
    _incoming = false;

    _contentController.forward(from: 0.0).then((_) {
      if (!mounted) return;
      setState(() {
        _displayedIndex = nextIndex;
        _incoming = true;
        _transitionCurve = Curves.easeOutCubic;
      });
      _contentController.forward(from: 0.0).then((_) {
        if (!mounted) return;
        _isTransitioning = false;
        final pending = _pendingIndex;
        _pendingIndex = null;
        if (pending != null && pending != _displayedIndex) {
          _transitionTo(pending);
        }
      });
    });
  }

  void _openAddTransactionSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AddTransactionSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeView(onViewAllTransactions: () => _onTabSelected(1)),
      const TransactionsView(),
      const CategoriesView(),
      const AnalyticsView(),
    ];

    final mediaBottom = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      extendBody: true,
      body: ClipRect(
        child: AnimatedBuilder(
          animation: _contentController,
          builder: (context, child) {
            final t = _contentController.value;
            final curved = _transitionCurve.transform(t);

            double translationX;
            double opacity;

            if (!_incoming) {
              translationX = -_slideSign * 24.0 * curved;
              opacity = (1.0 - curved * 1.1).clamp(0.0, 1.0);
            } else {
              translationX = _slideSign * 24.0 * (1.0 - curved);
              opacity = (curved * 1.1).clamp(0.0, 1.0);
            }

            return Transform.translate(
              offset: Offset(translationX, 0),
              child: Opacity(
                opacity: opacity,
                child: IndexedStack(
                  index: _displayedIndex,
                  children: pages,
                ),
              ),
            );
          },
        ),
      ),
      bottomNavigationBar: Padding(
        padding: EdgeInsets.only(bottom: mediaBottom > 0 ? 0 : 0),
        child: GlassBottomBar(
          items: _destinations(context),
          selectedIndex: _selectedIndex,
          onItemSelected: _onTabSelected,
          onAddPressed: _openAddTransactionSheet,
        ),
      ),
    );
  }
}
