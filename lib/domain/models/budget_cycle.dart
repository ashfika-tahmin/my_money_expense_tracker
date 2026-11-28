/// The strategy the user has chosen for grouping their budget periods.
enum CycleMode {
  /// A cycle begins on a fixed day each month (e.g. every 25th).
  fixedDay,

  /// A new cycle is started manually whenever salary arrives.
  salaryTriggered,

  /// The user defines start and end dates manually.
  custom,
}

extension CycleModeLabel on CycleMode {
  String get label => switch (this) {
        CycleMode.fixedDay => 'Fixed Day of Month',
        CycleMode.salaryTriggered => 'Starts When Salary Arrives',
        CycleMode.custom => 'Fully Custom Range',
      };

  String get shortLabel => switch (this) {
        CycleMode.fixedDay => 'Fixed Day',
        CycleMode.salaryTriggered => 'Salary Triggered',
        CycleMode.custom => 'Custom',
      };
}

/// A single budget period (pay cycle / pay period).
///
/// For [CycleMode.fixedDay], cycle boundaries are computed on the fly from
/// the user's [fixedStartDay] setting — no row is stored.
///
/// For [CycleMode.salaryTriggered] and [CycleMode.custom], each cycle is
/// a persisted row in the `budget_cycles` table.
class BudgetCycle {
  const BudgetCycle({
    required this.id,
    required this.mode,
    required this.startDate,
    this.endDate,
    this.fixedStartDay,
    this.isActive = true,
  });

  factory BudgetCycle.fromMap(Map<String, dynamic> map) {
    return BudgetCycle(
      id: map['id'] as String,
      mode: CycleMode.values.byName(map['mode'] as String),
      startDate: DateTime.fromMillisecondsSinceEpoch(map['start_date'] as int),
      endDate: map['end_date'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['end_date'] as int)
          : null,
      fixedStartDay: map['fixed_start_day'] as int?,
      isActive: (map['is_active'] as int) == 1,
    );
  }

  /// Unique row identifier (UUID v4).
  final String id;

  /// Which cycle strategy this record was created under.
  final CycleMode mode;

  /// First day of the cycle (time zeroed to 00:00:00 local).
  final DateTime startDate;

  /// Last day of the cycle (inclusive, time zeroed to 00:00:00 local).
  /// Null for the currently-open cycle.
  final DateTime? endDate;

  /// Only meaningful for [CycleMode.fixedDay] rows (1–31).
  final int? fixedStartDay;

  /// True while this is the current open / ongoing cycle.
  final bool isActive;

  /// Whether this cycle has no end date yet (still running).
  bool get isOpen => endDate == null;

  /// True when [date] falls within this cycle (inclusive on both ends).
  bool contains(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    if (d.isBefore(start)) return false;
    if (endDate == null) return true; // open cycle
    final end = DateTime(endDate!.year, endDate!.month, endDate!.day);
    return !d.isAfter(end);
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'mode': mode.name,
      'start_date': startDate.millisecondsSinceEpoch,
      'end_date': endDate?.millisecondsSinceEpoch,
      'fixed_start_day': fixedStartDay,
      'is_active': isActive ? 1 : 0,
    };
  }

  BudgetCycle copyWith({
    String? id,
    CycleMode? mode,
    DateTime? startDate,
    DateTime? endDate,
    int? fixedStartDay,
    bool? isActive,
    bool clearEndDate = false,
  }) {
    return BudgetCycle(
      id: id ?? this.id,
      mode: mode ?? this.mode,
      startDate: startDate ?? this.startDate,
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      fixedStartDay: fixedStartDay ?? this.fixedStartDay,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is BudgetCycle && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// A lightweight value object representing just the start and end of a cycle,
/// used for filtering transactions and budgets without requiring a full [BudgetCycle].
class CycleDateRange {
  const CycleDateRange({
    required this.start,
    this.end,
    required this.label,
  });

  /// Inclusive start date (time = 00:00:00).
  final DateTime start;

  /// Inclusive end date (time = 00:00:00). Null means "open / ongoing".
  final DateTime? end;

  /// Human-readable label shown in the UI (e.g. "25 Nov – 24 Dec 2026").
  final String label;

  /// True when [date] falls inside this range.
  bool contains(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    final s = DateTime(start.year, start.month, start.day);
    if (d.isBefore(s)) return false;
    if (end == null) return true;
    final e = DateTime(end!.year, end!.month, end!.day);
    return !d.isAfter(e);
  }

  @override
  String toString() => label;
}
