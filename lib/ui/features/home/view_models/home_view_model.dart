import 'package:flutter/material.dart';
import '../../../../data/repositories/category_repository.dart';
import '../../../../data/repositories/transaction_repository.dart';
import '../../../../domain/models/category.dart';
import '../../../../domain/models/transaction.dart';

/// ViewModel for the Home screen and its day-wise transaction list.
class HomeViewModel extends ChangeNotifier {
  HomeViewModel({
    required CategoryRepository categoryRepository,
    required TransactionRepository transactionRepository,
  })  : _categoryRepo = categoryRepository,
        _transactionRepo = transactionRepository;

  final CategoryRepository _categoryRepo;
  final TransactionRepository _transactionRepo;

  // ── State
  List<Transaction> _transactions = [];
  List<Category> _categories = [];
  bool _isLoading = false;
  String? _error;

  // ── Totals
  double _totalIncome = 0;
  double _totalExpense = 0;
  double _totalOther = 0;

  // ── Month Filter State
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  bool _filterByMonth = true;

  // ── Getters
  DateTime get selectedMonth => _selectedMonth;
  bool get filterByMonth => _filterByMonth;
  List<Transaction> get allTransactions => List.unmodifiable(_transactions);
  List<Transaction> get transactions => List.unmodifiable(currentTransactions);
  List<Category> get categories => List.unmodifiable(_categories);
  bool get isLoading => _isLoading;
  String? get error => _error;
  double get totalIncome => _totalIncome;
  double get totalExpense => _totalExpense;
  double get totalOther => _totalOther;
  double get balance => _totalIncome - _totalExpense;

  List<Transaction> get currentTransactions {
    if (!_filterByMonth) return _transactions;
    return _transactions.where((t) =>
        t.date.year == _selectedMonth.year &&
        t.date.month == _selectedMonth.month).toList();
  }

  void setSelectedMonth(DateTime month) {
    _selectedMonth = DateTime(month.year, month.month);
    _recalcTotals();
    notifyListeners();
  }

  void previousMonth() {
    _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1);
    _recalcTotals();
    notifyListeners();
  }

  void nextMonth() {
    _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1);
    _recalcTotals();
    notifyListeners();
  }

  void toggleMonthFilter(bool enabled) {
    _filterByMonth = enabled;
    _recalcTotals();
    notifyListeners();
  }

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

  /// Groups recent transactions (today & previous day / yesterday) by date.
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

  Category? categoryById(String id) {
    try {
      return _categories.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }

  // ── Load
  Future<void> init() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await Future.wait([
        _loadCategories(),
        _loadTransactions(),
      ]);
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
    _recalcTotals();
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
