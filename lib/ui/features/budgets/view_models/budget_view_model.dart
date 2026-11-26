import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../../../../data/repositories/budget_repository.dart';
import '../../../../data/repositories/category_repository.dart';
import '../../../../data/repositories/transaction_repository.dart';
import '../../../../domain/models/budget.dart';
import '../../../../domain/models/category.dart';
import '../../../../domain/models/transaction.dart';

/// ViewModel for the Budget Planning screen and the home budget overview card.
///
/// Keeps all budgets, expense categories and expenses in memory so switching
/// between "This Month" and "Next Month" is instant.
class BudgetViewModel extends ChangeNotifier {
  BudgetViewModel({
    required BudgetRepository budgetRepository,
    required CategoryRepository categoryRepository,
    required TransactionRepository transactionRepository,
  })  : _budgetRepo = budgetRepository,
        _categoryRepo = categoryRepository,
        _transactionRepo = transactionRepository;

  final BudgetRepository _budgetRepo;
  final CategoryRepository _categoryRepo;
  final TransactionRepository _transactionRepo;

  // ── State
  List<Budget> _budgets = [];
  List<Category> _categories = [];
  List<Transaction> _expenses = [];
  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _error;
  DateTime _selectedMonth =
      DateTime(DateTime.now().year, DateTime.now().month);

  // ── Getters
  DateTime get selectedMonth => _selectedMonth;
  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  String? get error => _error;
  List<Budget> get budgets => List.unmodifiable(_budgets);
  List<Category> get categories => List.unmodifiable(_categories);

  bool get isCurrentMonthSelected {
    final now = DateTime.now();
    return _selectedMonth.year == now.year && _selectedMonth.month == now.month;
  }

  bool get isNextMonthSelected {
    final next = DateTime(DateTime.now().year, DateTime.now().month + 1);
    return _selectedMonth.year == next.year && _selectedMonth.month == next.month;
  }

  // ── Load
  Future<void> init() async {
    if (_hasLoaded) return;
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await _loadAll();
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
    ]);
    _budgets = (results[0] as List<Budget>);
    _categories = (results[1] as List<Category>);
    _expenses = (results[2] as List<Transaction>);
  }

  // ── Month selection (planning)
  void setSelectedMonth(DateTime month) {
    _selectedMonth = DateTime(month.year, month.month);
    notifyListeners();
  }

  void planThisMonth() {
    final now = DateTime.now();
    setSelectedMonth(DateTime(now.year, now.month));
  }

  void planNextMonth() {
    final now = DateTime.now();
    setSelectedMonth(DateTime(now.year, now.month + 1));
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
    return _budgets
        .where((b) =>
            b.year == month.year &&
            b.month == month.month &&
            subIds.contains(b.categoryId))
        .toList();
  }

  /// Finds budget for [categoryId] in [month].
  Budget? budgetForCategory(String categoryId, DateTime month) {
    try {
      return _budgets.firstWhere(
        (b) =>
            b.categoryId == categoryId &&
            b.year == month.year &&
            b.month == month.month,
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

  /// Total expenses charged to [categoryId] within [month].
  double spentInMonth(String categoryId, DateTime month) {
    double total = 0;
    for (final t in _expenses) {
      if (t.date.year != month.year || t.date.month != month.month) continue;
      if (_rootCategoryId(t) == categoryId) total += t.amount;
    }
    return total;
  }

  /// Total expenses charged to a specific subcategory within [month].
  double spentInMonthForSubCategory(String subCategoryId, DateTime month) {
    double total = 0;
    for (final t in _expenses) {
      if (t.date.year != month.year || t.date.month != month.month) continue;
      if (t.subCategoryId == subCategoryId || t.categoryId == subCategoryId) {
        total += t.amount;
      }
    }
    return total;
  }

  /// Total expenses charged to [categoryId] in the month before [month].
  double spentPreviousMonth(String categoryId, DateTime month) {
    final prev = DateTime(month.year, month.month - 1);
    return spentInMonth(categoryId, prev);
  }

  /// Total expenses charged to a specific subcategory in the previous month.
  double spentPreviousMonthForSubCategory(String subCategoryId, DateTime month) {
    final prev = DateTime(month.year, month.month - 1);
    return spentInMonthForSubCategory(subCategoryId, prev);
  }

  /// Builds the full progress snapshot for any month.
  BudgetMonthSummary summaryFor(DateTime month) {
    final m = DateTime(month.year, month.month);
    final items = <BudgetCategoryProgress>[];

    // Filter top-level category budgets for this month
    for (final b in _budgets) {
      if (b.year != m.year || b.month != m.month) continue;
      final cat = categoryById(b.categoryId);
      // Skip subcategory rows here; they are nested under their parent.
      if (cat != null && cat.isSubCategory) continue;

      // Collect progress for all subcategories under this parent
      final subCategories = _categories
          .where((c) => c.parentId == b.categoryId && c.type == TransactionType.expense)
          .toList()
        ..sort((a, b) => a.name.compareTo(b.name));

      final subItems = <BudgetCategoryProgress>[];
      for (final sub in subCategories) {
        Budget? subBudget;
        try {
          subBudget = _budgets.firstWhere(
            (sb) =>
                sb.categoryId == sub.id &&
                sb.year == m.year &&
                sb.month == m.month,
          );
        } catch (_) {}

        final subSpent = spentInMonthForSubCategory(sub.id, m);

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
          spent: spentInMonth(b.categoryId, m),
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
      month: m,
      items: items,
      planned: planned,
      spent: spent,
    );
  }

  /// Top-level expense categories already planned for [month].
  Set<String> _plannedCategoryIds(DateTime month, {String? exceptBudgetId}) {
    return _budgets
        .where((b) {
          if (b.year != month.year || b.month != month.month || b.id == exceptBudgetId) {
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

  /// Categories with spending in [month] but no budget yet, busiest first.
  List<Category> unbudgetedSpendingCategories(DateTime month) {
    final m = DateTime(month.year, month.month);
    final budgeted = _plannedCategoryIds(m);
    final result = <Category>[];

    for (final c in _categories) {
      if (c.type != TransactionType.expense || c.isSubCategory) continue;
      if (budgeted.contains(c.id)) continue;
      if (spentInMonth(c.id, m) > 0) result.add(c);
    }

    result.sort(
      (a, b) => spentInMonth(b.id, m).compareTo(spentInMonth(a.id, m)),
    );
    return result;
  }

  // ── Mutations
  /// Inserts a new budget, or updates the existing row when the plan already
  /// exists (same id, or same category + month).
  Future<void> saveBudget(Budget budget) async {
    final idx = _budgets.indexWhere(
      (b) =>
          b.id == budget.id ||
          (b.categoryId == budget.categoryId &&
              b.year == budget.year &&
              b.month == budget.month),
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
              b.month == parentBudget.month,
        );
      } catch (_) {}

      if (amount > 0) {
        if (existing != null) {
          final updated = existing.copyWith(amount: amount, note: note);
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
