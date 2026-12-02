import 'package:flutter/material.dart';
import '../../../../data/repositories/budget_cycle_repository.dart';
import '../../../../data/repositories/category_repository.dart';
import '../../../../data/repositories/transaction_repository.dart';
import '../../../../data/services/budget_cycle_service.dart';
import '../../../../data/services/profile_settings_service.dart';
import '../../../../domain/models/budget_cycle.dart';
import '../../../../domain/models/category.dart';
import '../../../../domain/models/transaction.dart';

/// ViewModel for the Home screen and its day-wise transaction list.
///
/// The concept of "selected month" has been replaced by [selectedCycle],
/// a [CycleDateRange] computed from the user's cycle settings.
class HomeViewModel extends ChangeNotifier {
  HomeViewModel({
    required CategoryRepository categoryRepository,
    required TransactionRepository transactionRepository,
    BudgetCycleRepository? budgetCycleRepository,
  })  : _categoryRepo = categoryRepository,
        _transactionRepo = transactionRepository,
        _cycleRepo = budgetCycleRepository ?? BudgetCycleRepository();

  final CategoryRepository _categoryRepo;
  final TransactionRepository _transactionRepo;
  final BudgetCycleRepository _cycleRepo;

  // ── State
  List<Transaction> _transactions = [];
  List<Category> _categories = [];
  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _error;

  bool get hasLoaded => _hasLoaded;

  // ── Totals for the selected cycle
  double _totalIncome = 0;
  double _totalExpense = 0;
  double _totalOther = 0;

  // ── Cycle filter state
  CycleDateRange? _selectedCycle;
  bool _filterByCycle = true;

  // ── Persisted cycles (for salaryTriggered / custom modes)
  List<BudgetCycle> _persistedCycles = [];

  // ── Getters
  CycleDateRange? get selectedCycle => _selectedCycle;
  bool get filterByCycle => _filterByCycle;
  bool get filterByMonth => _filterByCycle;

  /// Convenience alias: the first day of the selected cycle (for legacy widgets).
  DateTime get selectedMonth =>
      _selectedCycle?.start ?? DateTime(DateTime.now().year, DateTime.now().month);

  List<Transaction> get allTransactions => List.unmodifiable(_transactions);
  List<Transaction> get transactions => List.unmodifiable(currentTransactions);
  List<Category> get categories => List.unmodifiable(_categories);
  List<BudgetCycle> get persistedCycles => List.unmodifiable(_persistedCycles);
  bool get isLoading => _isLoading;
  String? get error => _error;
  double get totalIncome => _totalIncome;
  double get totalExpense => _totalExpense;
  double get totalOther => _totalOther;
  double get balance => _totalIncome - _totalExpense;

  /// Whether the current selected cycle contains today.
  bool get isCurrentCycle {
    final c = _selectedCycle;
    if (c == null) return false;
    return c.contains(DateTime.now());
  }

  // ── Filtered transaction list
  List<Transaction> get currentTransactions {
    if (!_filterByCycle || _selectedCycle == null) return _transactions;
    return _transactions.where((t) => _selectedCycle!.contains(t.date)).toList();
  }

  // ── Cycle navigation
  void setSelectedCycle(CycleDateRange cycle) {
    _selectedCycle = cycle;
    ProfileSettingsService.instance.setLastSelectedCycleStart(cycle.start);
    _recalcTotals();
    notifyListeners();
  }

  void setSelectedMonth(DateTime month) {
    final settings = ProfileSettingsService.instance;
    switch (settings.cycleMode) {
      case CycleMode.fixedDay:
        _selectedCycle = BudgetCycleService.fixedDayCycleFor(
          month,
          settings.fixedCycleStartDay,
        );
      case CycleMode.salaryTriggered:
      case CycleMode.custom:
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
    _recalcTotals();
    notifyListeners();
  }

  void previousCycle() {
    final c = _selectedCycle;
    if (c == null) return;
    final settings = ProfileSettingsService.instance;
    switch (settings.cycleMode) {
      case CycleMode.fixedDay:
        _selectedCycle =
            BudgetCycleService.fixedDayPrevious(c, settings.fixedCycleStartDay);
      case CycleMode.salaryTriggered:
      case CycleMode.custom:
        _selectedCycle = _prevPersistedCycle(c);
    }
    _recalcTotals();
    notifyListeners();
  }

  void nextCycle() {
    final c = _selectedCycle;
    if (c == null || c.end == null) return;
    final settings = ProfileSettingsService.instance;
    switch (settings.cycleMode) {
      case CycleMode.fixedDay:
        _selectedCycle =
            BudgetCycleService.fixedDayNext(c, settings.fixedCycleStartDay);
      case CycleMode.salaryTriggered:
      case CycleMode.custom:
        _selectedCycle = _nextPersistedCycle(c);
    }
    _recalcTotals();
    notifyListeners();
  }

  void previousMonth() => previousCycle();
  void nextMonth() => nextCycle();
  void toggleMonthFilter(bool enabled) => toggleCycleFilter(enabled);

  CycleDateRange? _prevPersistedCycle(CycleDateRange current) {
    final sorted = [..._persistedCycles]
      ..sort((a, b) => a.startDate.compareTo(b.startDate));
    for (var i = sorted.length - 1; i >= 0; i--) {
      final c = sorted[i];
      final s = DateTime(c.startDate.year, c.startDate.month, c.startDate.day);
      if (s.isBefore(current.start)) {
        return BudgetCycleService.fromPersistedCycle(c);
      }
    }
    return current; // already at earliest
  }

  CycleDateRange? _nextPersistedCycle(CycleDateRange current) {
    final sorted = [..._persistedCycles]
      ..sort((a, b) => a.startDate.compareTo(b.startDate));
    for (final c in sorted) {
      final s = DateTime(c.startDate.year, c.startDate.month, c.startDate.day);
      if (s.isAfter(current.start)) {
        return BudgetCycleService.fromPersistedCycle(c);
      }
    }
    return current; // already at latest
  }

  void toggleCycleFilter(bool enabled) {
    _filterByCycle = enabled;
    _recalcTotals();
    notifyListeners();
  }

  /// Called when the user changes the cycle mode or start day in Settings.
  /// Recomputes the selected cycle from scratch.
  void onCycleSettingsChanged() {
    _selectedCycle = _buildCurrentCycle();
    _recalcTotals();
    notifyListeners();
  }

  // ── Salary-triggered: start a new cycle
  /// Returns true if the cycle was started, false if one already started today.
  Future<bool> startNewSalaryCycle(DateTime startDate) async {
    // Guard: prevent double-start on the same day.
    if (BudgetCycleService.startsOnSameDay(startDate, _persistedCycles)) {
      return false;
    }

    final active = _persistedCycles.where((c) => c.isActive).toList();
    final previousId = active.isNotEmpty ? active.first.id : null;
    final previousEnd = previousId != null
        ? BudgetCycleService.dayBefore(startDate)
        : null;

    await _cycleRepo.openNewCycle(
      mode: CycleMode.salaryTriggered,
      startDate: DateTime(startDate.year, startDate.month, startDate.day),
      previousId: previousId,
      previousEndDate: previousEnd,
    );

    await _reloadPersistedCycles();
    _selectedCycle = _buildCurrentCycle();
    _recalcTotals();
    notifyListeners();
    return true;
  }

  // ── Custom cycles
  Future<void> addCustomCycle(DateTime start, DateTime end) async {
    await _cycleRepo.openNewCycle(
      mode: CycleMode.custom,
      startDate: DateTime(start.year, start.month, start.day),
    );
    await _reloadPersistedCycles();
    _selectedCycle = _buildCurrentCycle();
    _recalcTotals();
    notifyListeners();
  }

  // ── Grouping helpers
  /// Groups transactions by date (day precision) for day-wise display.
  Map<DateTime, List<Transaction>> get groupedByDay {
    final Map<DateTime, List<Transaction>> map = {};
    for (final t in currentTransactions) {
      final key = DateTime(t.date.year, t.date.month, t.date.day);
      map.putIfAbsent(key, () => []).add(t);
    }
    return map;
  }

  /// Sorted day keys (newest first).
  List<DateTime> get sortedDays {
    final keys = groupedByDay.keys.toList();
    keys.sort((a, b) => b.compareTo(a));
    return keys;
  }

  /// Groups recent transactions (today & previous day) by date.
  Map<DateTime, List<Transaction>> get recentGroupedByDay {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = DateTime(today.year, today.month, today.day - 1);

    final Map<DateTime, List<Transaction>> map = {};
    for (final t in _transactions) {
      final key = DateTime(t.date.year, t.date.month, t.date.day);
      if (key == today || key == yesterday) {
        map.putIfAbsent(key, () => []).add(t);
      }
    }
    return map;
  }

  /// Sorted day keys for recent transactions (newest first).
  List<DateTime> get sortedRecentDays {
    final keys = recentGroupedByDay.keys.toList();
    keys.sort((a, b) => b.compareTo(a));
    return keys;
  }

  /// All transactions belonging to today and the previous day (yesterday).
  List<Transaction> get recentTransactions {
    final list = <Transaction>[];
    for (final day in sortedRecentDays) {
      list.addAll(recentGroupedByDay[day]!);
    }
    return list;
  }

  /// Transactions not belonging to any persisted cycle (gap transactions).
  List<Transaction> get unassignedTransactions {
    if (ProfileSettingsService.instance.cycleMode == CycleMode.fixedDay) {
      return const []; // fixed-day has no gaps
    }
    return _transactions.where((t) {
      return !_persistedCycles.any((c) {
        final cs = DateTime(c.startDate.year, c.startDate.month, c.startDate.day);
        final d = DateTime(t.date.year, t.date.month, t.date.day);
        if (d.isBefore(cs)) return false;
        if (c.endDate == null) return true;
        final ce = DateTime(c.endDate!.year, c.endDate!.month, c.endDate!.day);
        return !d.isAfter(ce);
      });
    }).toList();
  }

  Category? categoryById(String id) {
    try {
      return _categories.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }

  // ── Load
  Future<void> init() async {
    if (_hasLoaded) return;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await Future.wait([
        _loadCategories(),
        _loadTransactions(),
        _reloadPersistedCycles(),
      ]);
      _selectedCycle ??= _buildCurrentCycle();
      _recalcTotals();
      _hasLoaded = true;
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _loadCategories() async {
    _categories = await _categoryRepo.getAllCategories();
  }

  Future<void> _loadTransactions() async {
    _transactions = await _transactionRepo.getAllTransactions();
  }

  Future<void> _reloadPersistedCycles() async {
    _persistedCycles = await _cycleRepo.getAllCycles();
  }

  /// Builds a [CycleDateRange] for "right now" based on the current settings.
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
        final active = _persistedCycles
            .where((c) => c.isActive)
            .toList();
        if (active.isNotEmpty) {
          return BudgetCycleService.fromPersistedCycle(active.first);
        }
        // No active cycle yet — fall back to calendar month.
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

  void _recalcTotals() {
    final list = currentTransactions;
    _totalIncome = list
        .where((t) => t.type == TransactionType.income)
        .fold(0, (s, t) => s + t.amount);
    _totalExpense = list
        .where((t) => t.type == TransactionType.expense)
        .fold(0, (s, t) => s + t.amount);
    _totalOther = list
        .where((t) => t.type == TransactionType.other)
        .fold(0, (s, t) => s + t.amount);
  }

  // ── Mutations
  Future<void> addTransaction(Transaction transaction) async {
    await _transactionRepo.insertTransaction(transaction);
    _transactions.insert(0, transaction);
    _transactions.sort((a, b) => b.date.compareTo(a.date));
    _recalcTotals();
    notifyListeners();
  }

  Future<void> updateTransaction(Transaction transaction) async {
    await _transactionRepo.updateTransaction(transaction);
    final idx = _transactions.indexWhere((t) => t.id == transaction.id);
    if (idx != -1) {
      _transactions[idx] = transaction;
      _transactions.sort((a, b) => b.date.compareTo(a.date));
    }
    _recalcTotals();
    notifyListeners();
  }

  Future<void> deleteTransaction(String id) async {
    await _transactionRepo.deleteTransaction(id);
    _transactions.removeWhere((t) => t.id == id);
    _recalcTotals();
    notifyListeners();
  }

  // ── Category mutations (used by Categories screen)
  Future<void> addCategory(Category category) async {
    await _categoryRepo.insertCategory(category);
    _categories.add(category);
    _categories.sort((a, b) => a.name.compareTo(b.name));
    notifyListeners();
  }

  Future<void> updateCategory(Category category) async {
    await _categoryRepo.updateCategory(category);
    final idx = _categories.indexWhere((c) => c.id == category.id);
    if (idx != -1) {
      _categories[idx] = category;
      _categories.sort((a, b) => a.name.compareTo(b.name));
      notifyListeners();
    }
  }

  Future<void> deleteCategory(String id) async {
    await _categoryRepo.deleteCategory(id);
    _categories.removeWhere((c) => c.id == id || c.parentId == id);
    notifyListeners();
  }
}
