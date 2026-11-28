import 'category.dart';

/// Domain model representing a planned budget for a category within a cycle.
///
/// Legacy rows (created before the budget-cycle feature) carry [year] and
/// [month]; rows created after the feature launch also carry [cycleId] which
/// links them to a row in `budget_cycles`.  Both look-ups are supported.
class Budget {
  const Budget({
    required this.id,
    required this.categoryId,
    required this.year,
    required this.month,
    required this.amount,
    this.note,
    this.cycleId,
  });

  factory Budget.fromMap(Map<String, dynamic> map) {
    return Budget(
      id: map['id'] as String,
      categoryId: map['category_id'] as String,
      year: map['year'] as int,
      month: map['month'] as int,
      amount: (map['amount'] as num).toDouble(),
      note: map['note'] as String?,
      cycleId: map['cycle_id'] as String?,
    );
  }

  /// Unique row id.
  final String id;

  /// Top-level expense category the budget applies to.
  final String categoryId;

  /// Four-digit year of the planned period (kept for backward compat).
  final int year;

  /// Planned month, 1-12 (kept for backward compat).
  final int month;

  /// Planned spending limit for the cycle.
  final double amount;

  /// Optional planning note.
  final String? note;

  /// Foreign key into `budget_cycles`.  Null for legacy rows that pre-date
  /// the cycle feature.
  final String? cycleId;

  /// First instant of the planned month (legacy helper).
  DateTime get monthDate => DateTime(year, month);

  /// Whether this budget belongs to [categoryId] within [month].
  bool appliesTo(String categoryId, DateTime month) =>
      this.categoryId == categoryId &&
      year == month.year &&
      this.month == month.month;

  /// Whether this budget belongs to [categoryId] within the given [cycleId].
  bool appliesToCycle(String categoryId, String cycleId) =>
      this.categoryId == categoryId && this.cycleId == cycleId;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'category_id': categoryId,
      'year': year,
      'month': month,
      'amount': amount,
      'note': note,
      'cycle_id': cycleId,
    };
  }

  Budget copyWith({
    String? id,
    String? categoryId,
    int? year,
    int? month,
    double? amount,
    String? note,
    String? cycleId,
  }) {
    return Budget(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      year: year ?? this.year,
      month: month ?? this.month,
      amount: amount ?? this.amount,
      note: note ?? this.note,
      cycleId: cycleId ?? this.cycleId,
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

/// Aggregated progress of every budget planned in a given cycle.
///
/// [cycleStart] and [cycleEnd] define the date range; [cycleLabel] is the
/// human-readable string shown in the UI (e.g. "25 Nov – 24 Dec 2026").
/// For backward compatibility the old [month] getter is kept as an alias for
/// [cycleStart].
class BudgetMonthSummary {
  BudgetMonthSummary({
    DateTime? cycleStart,
    DateTime? month,
    String? cycleLabel,
    this.cycleEnd,
    required this.items,
    required this.planned,
    required this.spent,
  })  : cycleStart = cycleStart ?? month ?? DateTime.now(),
        cycleLabel = cycleLabel ??
            _defaultLabel(
              cycleStart ?? month ?? DateTime.now(),
              cycleEnd,
            );

  factory BudgetMonthSummary.empty(
    DateTime cycleStart, {
    DateTime? cycleEnd,
    String? label,
  }) {
    return BudgetMonthSummary(
      cycleStart: DateTime(cycleStart.year, cycleStart.month, cycleStart.day),
      cycleEnd: cycleEnd,
      cycleLabel: label ?? _defaultLabel(cycleStart, cycleEnd),
      items: const [],
      planned: 0,
      spent: 0,
    );
  }

  static String _defaultLabel(DateTime start, DateTime? end) {
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final s = '${start.day} ${months[start.month - 1]}';
    if (end == null) return '$s – present';
    final e = '${end.day} ${months[end.month - 1]} ${end.year}';
    return start.year == end.year ? '$s – $e' : '$s ${start.year} – $e';
  }

  /// First day of the cycle (00:00:00 local).
  final DateTime cycleStart;

  /// Last day of the cycle (00:00:00 local). Null for an open cycle.
  final DateTime? cycleEnd;

  /// Human-readable label for the cycle.
  final String cycleLabel;

  /// Backward-compat alias for [cycleStart].
  DateTime get month => cycleStart;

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

  /// Number of days in this cycle.
  int get daysInCycle {
    if (cycleEnd == null) return 0;
    return cycleEnd!.difference(cycleStart).inDays + 1;
  }

  /// Legacy helper used by older widgets that query calendar-month length.
  int get daysInMonth => daysInCycle > 0
      ? daysInCycle
      : DateTime(cycleStart.year, cycleStart.month + 1, 0).day;

  BudgetStatus get status {
    if (ratio > 1) return BudgetStatus.over;
    if (ratio >= 0.8) return BudgetStatus.watch;
    return BudgetStatus.safe;
  }
}
