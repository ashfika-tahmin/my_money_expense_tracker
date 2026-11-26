import 'category.dart';

/// Domain model representing a planned monthly budget for a category.
class Budget {
  const Budget({
    required this.id,
    required this.categoryId,
    required this.year,
    required this.month,
    required this.amount,
    this.note,
  });

  factory Budget.fromMap(Map<String, dynamic> map) {
    return Budget(
      id: map['id'] as String,
      categoryId: map['category_id'] as String,
      year: map['year'] as int,
      month: map['month'] as int,
      amount: (map['amount'] as num).toDouble(),
      note: map['note'] as String?,
    );
  }

  /// Unique row id.
  final String id;

  /// Top-level expense category the budget applies to.
  final String categoryId;

  /// Four-digit year of the planned month (e.g. 2026).
  final int year;

  /// Planned month, 1-12 (e.g. 11 for November).
  final int month;

  /// Planned spending limit for the month.
  final double amount;

  /// Optional planning note.
  final String? note;

  /// First instant of the planned month.
  DateTime get monthDate => DateTime(year, month);

  /// Whether this budget belongs to [categoryId] within [month].
  bool appliesTo(String categoryId, DateTime month) =>
      this.categoryId == categoryId &&
      year == month.year &&
      this.month == month.month;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'category_id': categoryId,
      'year': year,
      'month': month,
      'amount': amount,
      'note': note,
    };
  }

  Budget copyWith({
    String? id,
    String? categoryId,
    int? year,
    int? month,
    double? amount,
    String? note,
  }) {
    return Budget(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      year: year ?? this.year,
      month: month ?? this.month,
      amount: amount ?? this.amount,
      note: note ?? this.note,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is Budget && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// How closely spending is tracking against a planned budget.
enum BudgetStatus { safe, watch, over }

extension BudgetStatusLabel on BudgetStatus {
  String get label {
    return switch (this) {
      BudgetStatus.safe => 'On track',
      BudgetStatus.watch => 'Near limit',
      BudgetStatus.over => 'Over budget',
    };
  }
}

/// Aggregated progress of a single category budget for a month.
class BudgetCategoryProgress {
  const BudgetCategoryProgress({
    required this.budget,
    required this.category,
    required this.spent,
    this.subItems = const [],
  });

  /// The planned budget row.
  final Budget budget;

  /// Resolved category (null when the category was deleted).
  final Category? category;

  /// Amount actually spent in that category for the budget's month.
  final double spent;

  /// Optional breakdown of subcategory budgets and spending under this category.
  final List<BudgetCategoryProgress> subItems;

  bool get hasSubcategories => subItems.isNotEmpty;

  /// Total planned amount across all subcategories.
  double get subcategoriesPlannedTotal =>
      subItems.fold<double>(0, (s, i) => s + i.planned);

  /// Total amount spent across all subcategories.
  double get subcategoriesSpentTotal =>
      subItems.fold<double>(0, (s, i) => s + i.spent);

  double get planned => budget.amount;
  double get remaining => planned - spent;

  /// Fraction of the plan consumed (may exceed 1 when over budget).
  double get ratio => planned > 0 ? spent / planned : 0;

  int get percentUsed => (ratio * 100).round();

  bool get isOver => spent > planned;

  BudgetStatus get status {
    if (ratio > 1) return BudgetStatus.over;
    if (ratio >= 0.8) return BudgetStatus.watch;
    return BudgetStatus.safe;
  }
}

/// Aggregated progress of every budget planned in a given month.
class BudgetMonthSummary {
  const BudgetMonthSummary({
    required this.month,
    required this.items,
    required this.planned,
    required this.spent,
  });

  factory BudgetMonthSummary.empty(DateTime month) {
    return BudgetMonthSummary(
      month: DateTime(month.year, month.month),
      items: const [],
      planned: 0,
      spent: 0,
    );
  }

  /// The month these budgets belong to.
  final DateTime month;

  /// Per-category progress, most urgent first.
  final List<BudgetCategoryProgress> items;

  /// Sum of all planned limits.
  final double planned;

  /// Sum of all spending against those limits.
  final double spent;

  double get remaining => planned - spent;

  double get ratio => planned > 0 ? spent / planned : 0;

  int get percentUsed => (ratio * 100).round();

  bool get isEmpty => items.isEmpty;

  bool get isOver => spent > planned;

  int get daysInMonth => DateTime(month.year, month.month + 1, 0).day;

  BudgetStatus get status {
    if (ratio > 1) return BudgetStatus.over;
    if (ratio >= 0.8) return BudgetStatus.watch;
    return BudgetStatus.safe;
  }
}
