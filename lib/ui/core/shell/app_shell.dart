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

  void _openAddSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AddTransactionSheet(),
    );
  }

  /// Slides the current page out, swaps the [IndexedStack] index (state of
  /// every page survives), then springs the new page in — like an iPhone
  /// tab switch.
  Future<void> _transitionTo(int index) async {
    if (!mounted) return;
    _isTransitioning = true;
    final forward = index > _displayedIndex;

    // Phase 1 — current page eases out quickly so the switch feels responsive.
    _incoming = false;
    _slideSign = forward ? -1 : 1;
    _transitionCurve = Curves.easeInCubic;
    _contentController.duration = const Duration(milliseconds: 140);
    await _contentController.forward(from: 0);
    if (!mounted) return;

    // Midpoint: switch pages while fully transparent.
    setState(() {
      _displayedIndex = index;
      _selectedIndex = index;
    });

    // Phase 2 — new page glides in with a soft spring and settles at full size.
    _incoming = true;
    _slideSign = forward ? 1 : -1;
    _transitionCurve = const Cubic(0.22, 1.0, 0.36, 1.0);
    _contentController.duration = const Duration(milliseconds: 420);
    await _contentController.forward(from: 0);
    if (!mounted) return;

    _incoming = false;
    _contentController.value = 0;
    _isTransitioning = false;

    // A tab tapped mid-transition is honoured once the current one lands.
    final pending = _pendingIndex;
    _pendingIndex = null;
    if (pending != null && pending != _displayedIndex) {
      await _transitionTo(pending);
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Let the page content scroll underneath the translucent glass bar.
      extendBody: true,
      body: ClipRect(
        child: AnimatedBuilder(
          animation: _contentController,
          builder: (context, _) {
            final t = _transitionCurve.transform(_contentController.value);
            final opacity = (_incoming ? t : 1 - t).clamp(0.0, 1.0).toDouble();
            final dx = _incoming
                ? _slideSign * 64 * (1 - t)
                : _slideSign * 64 * t;
            final scale = _incoming ? 0.97 + 0.03 * t : 1.0 - 0.02 * t;

            return Opacity(
              opacity: opacity,
              child: Transform.scale(
                scale: scale,
                child: Transform.translate(
                  offset: Offset(dx, 0),
                  child: IndexedStack(
                    index: _displayedIndex,
                    children: [
                      HomeView(onViewAllTransactions: () => _onTabSelected(1)),
                      const TransactionsView(),
                      const CategoriesView(),
                      const AnalyticsView(),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
      bottomNavigationBar: GlassBottomBar(
        items: _destinations(context),
        selectedIndex: _selectedIndex,
        onItemSelected: _onTabSelected,
        onAddPressed: _openAddSheet,
      ),
    );
  }
}
