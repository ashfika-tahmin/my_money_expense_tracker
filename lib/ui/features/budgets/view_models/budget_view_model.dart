import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../../../../data/repositories/budget_cycle_repository.dart';
import '../../../../data/repositories/budget_repository.dart';
import '../../../../data/repositories/category_repository.dart';
import '../../../../data/repositories/transaction_repository.dart';
import '../../../../data/services/budget_cycle_service.dart';
import '../../../../data/services/profile_settings_service.dart';
import '../../../../domain/models/budget.dart';
import '../../../../domain/models/budget_cycle.dart';
import '../../../../domain/models/category.dart';
import '../../../../domain/models/transaction.dart';

/// ViewModel for the Budget Planning screen and the home budget overview card.
///
/// Fully cycle-aware: tracks spending, plans, and summaries per budget cycle.
class BudgetViewModel extends ChangeNotifier {
  BudgetViewModel({
    required BudgetRepository budgetRepository,
    required CategoryRepository categoryRepository,
    required TransactionRepository transactionRepository,
    BudgetCycleRepository? budgetCycleRepository,
  })  : _budgetRepo = budgetRepository,
        _categoryRepo = categoryRepository,
        _transactionRepo = transactionRepository,
        _cycleRepo = budgetCycleRepository ?? BudgetCycleRepository();

  final BudgetRepository _budgetRepo;
  final CategoryRepository _categoryRepo;
  final TransactionRepository _transactionRepo;
  final BudgetCycleRepository _cycleRepo;

  // ── State
  List<Budget> _budgets = [];
  List<Category> _categories = [];
  List<Transaction> _expenses = [];
  List<BudgetCycle> _persistedCycles = [];
  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _error;

  CycleDateRange? _selectedCycle;
  DateTime _selectedMonth =
      DateTime(DateTime.now().year, DateTime.now().month);

  // ── Getters
  DateTime get selectedMonth => _selectedCycle?.start ?? _selectedMonth;
  CycleDateRange get selectedCycle => _selectedCycle ?? _buildCurrentCycle();
  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  String? get error => _error;
  List<Budget> get budgets => List.unmodifiable(_budgets);
  List<Category> get categories => List.unmodifiable(_categories);
  List<BudgetCycle> get persistedCycles => List.unmodifiable(_persistedCycles);

  bool get isCurrentMonthSelected {
    final now = DateTime.now();
    final c = selectedCycle;
    return c.contains(now);
  }

  bool get isNextMonthSelected {
    final next = DateTime(DateTime.now().year, DateTime.now().month + 1);
    final c = selectedCycle;
    return c.contains(next);
  }

  // ── Load
  Future<void> init() async {
    if (_hasLoaded) return;
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await _loadAll();
      _selectedCycle ??= _buildCurrentCycle();
      _hasLoaded = true;
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Reloads everything without showing the full-screen loader again.
  Future<void> refresh() async {
    if (_isLoading) return;
    try {
      await _loadAll();
      _error = null;
      _hasLoaded = true;
    } catch (e) {
      _error = e.toString();
    }
    notifyListeners();
  }

  Future<void> _loadAll() async {
    final results = await Future.wait([
      _budgetRepo.getAllBudgets(),
      _categoryRepo.getAllCategories(),
      _transactionRepo.getTransactionsByType(TransactionType.expense),
      _cycleRepo.getAllCycles(),
    ]);
    _budgets = (results[0] as List<Budget>);
    _categories = (results[1] as List<Category>);
    _expenses = (results[2] as List<Transaction>);
    _persistedCycles = (results[3] as List<BudgetCycle>);
  }

  CycleDateRange _buildCurrentCycle() {
    final settings = ProfileSettingsService.instance;
    final lastStart = settings.lastSelectedCycleStart;
    if (lastStart != null) {
      switch (settings.cycleMode) {
        case CycleMode.fixedDay:
          return BudgetCycleService.fixedDayCycleFor(lastStart, settings.fixedCycleStartDay);
        case CycleMode.salaryTriggered:
        case CycleMode.custom:
          final matching = _persistedCycles
              .where((c) =>
                  DateTime(c.startDate.year, c.startDate.month, c.startDate.day) ==
                  DateTime(lastStart.year, lastStart.month, lastStart.day))
              .toList();
          if (matching.isNotEmpty) {
            return BudgetCycleService.fromPersistedCycle(matching.first);
          }
      }
    }

    switch (settings.cycleMode) {
      case CycleMode.fixedDay:
        return BudgetCycleService.fixedDayCurrent(settings.fixedCycleStartDay);
      case CycleMode.salaryTriggered:
      case CycleMode.custom:
        final active = _persistedCycles.where((c) => c.isActive).toList();
        if (active.isNotEmpty) {
          return BudgetCycleService.fromPersistedCycle(active.first);
        }
        final now = DateTime.now();
        final start = DateTime(now.year, now.month, 1);
        final end = DateTime(now.year, now.month + 1, 0);
        return CycleDateRange(
          start: start,
          end: end,
          label: BudgetCycleService.formatCycleLabel(start, end),
        );
    }
  }

  // ── Cycle / Month selection (planning)
  void setSelectedCycle(CycleDateRange cycle) {
    _selectedCycle = cycle;
    _selectedMonth = DateTime(cycle.start.year, cycle.start.month);
    ProfileSettingsService.instance.setLastSelectedCycleStart(cycle.start);
    notifyListeners();
  }

  void setSelectedMonth(DateTime month) {
    _selectedMonth = DateTime(month.year, month.month);
    final settings = ProfileSettingsService.instance;
    if (settings.cycleMode == CycleMode.fixedDay) {
      _selectedCycle = BudgetCycleService.fixedDayCycleFor(
        month,
        settings.fixedCycleStartDay,
      );
    } else {
      final matching = _persistedCycles.where((c) => c.contains(month)).toList();
      if (matching.isNotEmpty) {
        _selectedCycle = BudgetCycleService.fromPersistedCycle(matching.first);
      } else {
        final start = DateTime(month.year, month.month, 1);
        final end = DateTime(month.year, month.month + 1, 0);
        _selectedCycle = CycleDateRange(
          start: start,
          end: end,
          label: BudgetCycleService.formatCycleLabel(start, end),
        );
      }
    }
    notifyListeners();
  }

  void planThisMonth() {
    setSelectedCycle(_buildCurrentCycle());
  }

  void planNextMonth() {
    final cur = selectedCycle;
    final settings = ProfileSettingsService.instance;
    if (settings.cycleMode == CycleMode.fixedDay && cur.end != null) {
      setSelectedCycle(
        BudgetCycleService.fixedDayNext(cur, settings.fixedCycleStartDay),
      );
    } else {
      final next = DateTime(_selectedMonth.year, _selectedMonth.month + 1);
      setSelectedMonth(next);
    }
  }

  // ── Lookups
  Category? categoryById(String id) {
    try {
      return _categories.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }

  /// Returns all subcategories for a given parent category ID.
  List<Category> subCategoriesFor(String parentId) {
    return _categories
        .where((c) => c.parentId == parentId && c.type == TransactionType.expense)
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));
  }

  /// Finds existing subcategory budget rows for a given parent category in [month].
  List<Budget> subBudgetsForParent(String parentId, DateTime month) {
    final subIds = subCategoriesFor(parentId).map((c) => c.id).toSet();
    final cycle = _resolveCycleForMonth(month);
    return _budgets
        .where((b) =>
            _budgetMatchesCycleOrMonth(b, cycle, month) &&
            subIds.contains(b.categoryId))
        .toList();
  }

  /// Finds budget for [categoryId] in [month].
  Budget? budgetForCategory(String categoryId, DateTime month) {
    final cycle = _resolveCycleForMonth(month);
    try {
      return _budgets.firstWhere(
        (b) =>
            b.categoryId == categoryId &&
            _budgetMatchesCycleOrMonth(b, cycle, month),
      );
    } catch (_) {
      return null;
    }
  }

  /// Maps a transaction to its top-level (budgetable) category id.
  String _rootCategoryId(Transaction t) {
    final cat = categoryById(t.categoryId);
    return cat?.parentId ?? t.categoryId;
  }

  CycleDateRange _resolveCycleForMonth(DateTime month) {
    final settings = ProfileSettingsService.instance;
    if (settings.cycleMode == CycleMode.fixedDay) {
      return BudgetCycleService.fixedDayCycleFor(
        month,
        settings.fixedCycleStartDay,
      );
    }
    final matching = _persistedCycles.where((c) => c.contains(month)).toList();
    if (matching.isNotEmpty) {
      return BudgetCycleService.fromPersistedCycle(matching.first);
    }
    final start = DateTime(month.year, month.month, 1);
    final end = DateTime(month.year, month.month + 1, 0);
    return CycleDateRange(
      start: start,
      end: end,
      label: BudgetCycleService.formatCycleLabel(start, end),
    );
  }

  bool _budgetMatchesCycleOrMonth(
    Budget b,
    CycleDateRange cycle,
    DateTime month,
  ) {
    // If budget has cycleId, check if it matches an active cycle
    if (b.cycleId != null) {
      final matchingCycle = _persistedCycles.where((c) => c.id == b.cycleId);
      if (matchingCycle.isNotEmpty) {
        final c = matchingCycle.first;
        final cRange = BudgetCycleService.fromPersistedCycle(c);
        if (cRange.start == cycle.start) return true;
      }
    }
    return b.year == month.year && b.month == month.month;
  }

  /// Total expenses charged to [categoryId] within a cycle.
  double spentInCycle(String categoryId, CycleDateRange cycle) {
    double total = 0;
    for (final t in _expenses) {
      if (!cycle.contains(t.date)) continue;
      if (_rootCategoryId(t) == categoryId) total += t.amount;
    }
    return total;
  }

  /// Total expenses charged to a specific subcategory within a cycle.
  double spentInCycleForSubCategory(
    String subCategoryId,
    CycleDateRange cycle,
  ) {
    double total = 0;
    for (final t in _expenses) {
      if (!cycle.contains(t.date)) continue;
      if (t.subCategoryId == subCategoryId || t.categoryId == subCategoryId) {
        total += t.amount;
      }
    }
    return total;
  }

  /// Total expenses charged to [categoryId] within [month].
  double spentInMonth(String categoryId, DateTime month) {
    final cycle = _resolveCycleForMonth(month);
    return spentInCycle(categoryId, cycle);
  }

  /// Total expenses charged to a specific subcategory within [month].
  double spentInMonthForSubCategory(String subCategoryId, DateTime month) {
    final cycle = _resolveCycleForMonth(month);
    return spentInCycleForSubCategory(subCategoryId, cycle);
  }

  /// Total expenses charged to [categoryId] in the cycle before [month].
  double spentPreviousMonth(String categoryId, DateTime month) {
    final curCycle = _resolveCycleForMonth(month);
    final settings = ProfileSettingsService.instance;
    CycleDateRange prevCycle;
    if (settings.cycleMode == CycleMode.fixedDay) {
      prevCycle = BudgetCycleService.fixedDayPrevious(
        curCycle,
        settings.fixedCycleStartDay,
      );
    } else {
      final prevDate = curCycle.start.subtract(const Duration(days: 1));
      prevCycle = _resolveCycleForMonth(prevDate);
    }
    return spentInCycle(categoryId, prevCycle);
  }

  /// Total expenses charged to a specific subcategory in the previous cycle.
  double spentPreviousMonthForSubCategory(
    String subCategoryId,
    DateTime month,
  ) {
    final curCycle = _resolveCycleForMonth(month);
    final settings = ProfileSettingsService.instance;
    CycleDateRange prevCycle;
    if (settings.cycleMode == CycleMode.fixedDay) {
      prevCycle = BudgetCycleService.fixedDayPrevious(
        curCycle,
        settings.fixedCycleStartDay,
      );
    } else {
      final prevDate = curCycle.start.subtract(const Duration(days: 1));
      prevCycle = _resolveCycleForMonth(prevDate);
    }
    return spentInCycleForSubCategory(subCategoryId, prevCycle);
  }

  /// Builds the full progress snapshot for any month / cycle.
  BudgetMonthSummary summaryFor(DateTime month) {
    final cycle = _resolveCycleForMonth(month);
    return summaryForCycle(cycle);
  }

  /// Builds the full progress snapshot for a specific cycle.
  BudgetMonthSummary summaryForCycle(CycleDateRange cycle) {
    final m = DateTime(cycle.start.year, cycle.start.month);
    final items = <BudgetCategoryProgress>[];

    // Filter top-level category budgets for this cycle
    for (final b in _budgets) {
      if (!_budgetMatchesCycleOrMonth(b, cycle, m)) continue;
      final cat = categoryById(b.categoryId);
      // Skip subcategory rows here; they are nested under their parent.
      if (cat != null && cat.isSubCategory) continue;

      // Collect progress for all subcategories under this parent
      final subCategories = _categories
          .where((c) =>
              c.parentId == b.categoryId && c.type == TransactionType.expense)
          .toList()
        ..sort((a, b) => a.name.compareTo(b.name));

      final subItems = <BudgetCategoryProgress>[];
      for (final sub in subCategories) {
        Budget? subBudget;
        try {
          subBudget = _budgets.firstWhere(
            (sb) =>
                sb.categoryId == sub.id &&
                _budgetMatchesCycleOrMonth(sb, cycle, m),
          );
        } catch (_) {}

        final subSpent = spentInCycleForSubCategory(sub.id, cycle);

        // Include subcategory if a budget was planned for it
        if (subBudget != null && subBudget.amount > 0) {
          subItems.add(
            BudgetCategoryProgress(
              budget: subBudget,
              category: sub,
              spent: subSpent,
            ),
          );
        }
      }

      // Sort sub-items by ratio descending or planned descending
      subItems.sort((a, b) {
        final byRatio = b.ratio.compareTo(a.ratio);
        if (byRatio != 0) return byRatio;
        return b.planned.compareTo(a.planned);
      });

      items.add(
        BudgetCategoryProgress(
          budget: b,
          category: cat,
          spent: spentInCycle(b.categoryId, cycle),
          subItems: subItems,
        ),
      );
    }

    // Most urgent first: closest to / over the limit, then biggest plan.
    items.sort((a, b) {
      final byRatio = b.ratio.compareTo(a.ratio);
      if (byRatio != 0) return byRatio;
      return b.planned.compareTo(a.planned);
    });

    final planned = items.fold<double>(0, (s, i) => s + i.planned);
    final spent = items.fold<double>(0, (s, i) => s + i.spent);
    return BudgetMonthSummary(
      cycleStart: cycle.start,
      cycleEnd: cycle.end,
      cycleLabel: cycle.label,
      items: items,
      planned: planned,
      spent: spent,
    );
  }

  /// Top-level expense categories already planned for [month].
  Set<String> _plannedCategoryIds(DateTime month, {String? exceptBudgetId}) {
    final cycle = _resolveCycleForMonth(month);
    return _budgets
        .where((b) {
          if (!_budgetMatchesCycleOrMonth(b, cycle, month) ||
              b.id == exceptBudgetId) {
            return false;
          }
          final cat = categoryById(b.categoryId);
          return cat == null || !cat.isSubCategory;
        })
        .map((b) => b.categoryId)
        .toSet();
  }

  /// Whether [categoryId] already has a budget in [month].
  bool isPlanned(String categoryId, DateTime month, {String? exceptBudgetId}) {
    return _plannedCategoryIds(month, exceptBudgetId: exceptBudgetId)
        .contains(categoryId);
  }

  /// Whether [categoryId] already has a budget for [cycle].
  bool isPlannedForCycle(String categoryId, CycleDateRange cycle, {String? exceptBudgetId}) {
    final m = DateTime(cycle.start.year, cycle.start.month);
    return _budgets.any((b) =>
        b.id != exceptBudgetId &&
        b.categoryId == categoryId &&
        _budgetMatchesCycleOrMonth(b, cycle, m));
  }

  /// Categories with spending in [month] but no budget yet, busiest first.
  List<Category> unbudgetedSpendingCategories(DateTime month) {
    final cycle = _resolveCycleForMonth(month);
    final budgeted = _plannedCategoryIds(month);
    final result = <Category>[];

    for (final c in _categories) {
      if (c.type != TransactionType.expense || c.isSubCategory) continue;
      if (budgeted.contains(c.id)) continue;
      if (spentInCycle(c.id, cycle) > 0) result.add(c);
    }

    result.sort(
      (a, b) => spentInCycle(b.id, cycle).compareTo(spentInCycle(a.id, cycle)),
    );
    return result;
  }

  // ── Mutations
  /// Inserts a new budget, or updates the existing row when the plan already
  /// exists (same id, or same category + cycle/month).
  Future<void> saveBudget(Budget budget) async {
    final idx = _budgets.indexWhere(
      (b) =>
          b.id == budget.id ||
          (b.categoryId == budget.categoryId &&
              b.year == budget.year &&
              b.month == budget.month &&
              (budget.cycleId == null || b.cycleId == budget.cycleId)),
    );

    if (idx != -1) {
      final existing = _budgets[idx];
      final toSave = budget.id == existing.id
          ? budget
          : budget.copyWith(id: existing.id);
      await _budgetRepo.updateBudget(toSave);
      _budgets[idx] = toSave;
    } else {
      await _budgetRepo.insertBudget(budget);
      _budgets.add(budget);
    }
    notifyListeners();
  }

  /// Copies the budgets from the previous cycle to the newly created cycle.
  Future<void> copyBudgetsToNewCycle({
    String? previousCycleId,
    required String newCycleId,
    required int toYear,
    required int toMonth,
  }) async {
    List<Budget> sourceBudgets = [];
    if (previousCycleId != null) {
      sourceBudgets =
          _budgets.where((b) => b.cycleId == previousCycleId).toList();
    }
    if (sourceBudgets.isEmpty && _budgets.isNotEmpty) {
      // Find the latest cycle / month budgets
      final latestYear =
          _budgets.map((b) => b.year).reduce((a, b) => a > b ? a : b);
      final latestMonth = _budgets
          .where((b) => b.year == latestYear)
          .map((b) => b.month)
          .reduce((a, b) => a > b ? a : b);
      sourceBudgets = _budgets
          .where((b) => b.year == latestYear && b.month == latestMonth)
          .toList();
    }

    // Deduplicate by categoryId to ensure one plan per category in the new cycle
    final seenCategories = <String>{};
    for (final sb in sourceBudgets) {
      if (seenCategories.contains(sb.categoryId)) continue;
      seenCategories.add(sb.categoryId);

      final newBudget = Budget(
        id: const Uuid().v4(),
        categoryId: sb.categoryId,
        year: toYear,
        month: toMonth,
        amount: sb.amount,
        note: sb.note,
        cycleId: newCycleId,
      );

      try {
        await _budgetRepo.insertBudget(newBudget);
        _budgets.removeWhere(
          (b) => b.categoryId == sb.categoryId && b.cycleId == newCycleId,
        );
        _budgets.add(newBudget);
      } catch (e) {
        debugPrint('Failed to copy budget for category ${sb.categoryId}: $e');
      }
    }
    notifyListeners();
  }

  /// Saves a parent budget together with its subcategory budgets.
  Future<void> saveBudgetWithSubcategories({
    required Budget parentBudget,
    required Map<String, double> subcategoryAmounts,
    Map<String, String?>? subcategoryNotes,
  }) async {
    // 1. Save/update the parent budget
    await saveBudget(parentBudget);

    // 2. Manage all subcategories under this parent
    final parentSubCats = _categories
        .where((c) => c.parentId == parentBudget.categoryId)
        .toList();

    for (final sub in parentSubCats) {
      final amount = subcategoryAmounts[sub.id] ?? 0;
      final note = subcategoryNotes?[sub.id];

      Budget? existing;
      try {
        existing = _budgets.firstWhere(
          (b) =>
              b.categoryId == sub.id &&
              b.year == parentBudget.year &&
              b.month == parentBudget.month &&
              (parentBudget.cycleId == null || b.cycleId == parentBudget.cycleId),
        );
      } catch (_) {}

      if (amount > 0) {
        if (existing != null) {
          final updated = existing.copyWith(
            amount: amount,
            note: note,
            cycleId: parentBudget.cycleId,
          );
          await _budgetRepo.updateBudget(updated);
          final idx = _budgets.indexWhere((b) => b.id == updated.id);
          if (idx != -1) _budgets[idx] = updated;
        } else {
          final newBudget = Budget(
            id: const Uuid().v4(),
            categoryId: sub.id,
            year: parentBudget.year,
            month: parentBudget.month,
            amount: amount,
            note: note,
            cycleId: parentBudget.cycleId,
          );
          await _budgetRepo.insertBudget(newBudget);
          _budgets.add(newBudget);
        }
      } else if (existing != null) {
        final existingId = existing.id;
        await _budgetRepo.deleteBudget(existingId);
        _budgets.removeWhere((b) => b.id == existingId);
      }
    }
    notifyListeners();
  }

  Future<void> deleteBudget(String id) async {
    Budget? target;
    try {
      target = _budgets.firstWhere((b) => b.id == id);
    } catch (_) {}

    if (target != null) {
      final cat = categoryById(target.categoryId);
      // If it's a top-level category, also remove all its subcategory budgets for that month
      if (cat != null && !cat.isSubCategory) {
        final subIds = _categories
            .where((c) => c.parentId == cat.id)
            .map((c) => c.id)
            .toSet();
        final toRemoveSubs = _budgets
            .where((b) =>
                b.year == target!.year &&
                b.month == target.month &&
                subIds.contains(b.categoryId))
            .toList();
        for (final s in toRemoveSubs) {
          await _budgetRepo.deleteBudget(s.id);
          _budgets.removeWhere((b) => b.id == s.id);
        }
      }
    }

    await _budgetRepo.deleteBudget(id);
    _budgets.removeWhere((b) => b.id == id);
    notifyListeners();
  }
}
