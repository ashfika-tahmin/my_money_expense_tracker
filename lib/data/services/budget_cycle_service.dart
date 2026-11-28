import 'package:intl/intl.dart';

import '../../domain/models/budget_cycle.dart';

/// Pure date-math helpers for the three budget cycle modes.
///
/// No Flutter or database dependencies — fully unit-testable.
class BudgetCycleService {
  BudgetCycleService._();

  // ──────────────────────────────────────────────────────────────────────────
  // Fixed-day mode
  // ──────────────────────────────────────────────────────────────────────────

  /// Returns the actual first day of a fixed-day cycle that *starts* in the
  /// given [year]/[month], clamping [startDay] to the last day of that month.
  ///
  /// Examples (startDay = 31):
  ///   Jan → Jan 31,  Feb → Feb 28/29,  Mar → Mar 31,  Apr → Apr 30 …
  static DateTime clampedCycleStart(int year, int month, int startDay) {
    final lastDay = _lastDayOf(year, month);
    final day = startDay.clamp(1, lastDay);
    return DateTime(year, month, day);
  }

  /// Last day of [year]/[month].
  static int _lastDayOf(int year, int month) =>
      DateTime(year, month + 1, 0).day;

  /// Returns the [CycleDateRange] that contains [date] for a fixed-day
  /// cycle with the given [startDay].
  ///
  /// Algorithm:
  ///   - Tentative start = clampedCycleStart(date.year, date.month, startDay)
  ///   - If tentative start is after [date], go back one month.
  static CycleDateRange fixedDayCycleFor(DateTime date, int startDay) {
    final d = DateTime(date.year, date.month, date.day);

    // Try the cycle that starts in the same calendar month as [date].
    DateTime start = clampedCycleStart(d.year, d.month, startDay);
    if (start.isAfter(d)) {
      // The cycle for this month hasn't started yet — step back one month.
      final prevYear = d.month == 1 ? d.year - 1 : d.year;
      final prevMonth = d.month == 1 ? 12 : d.month - 1;
      start = clampedCycleStart(prevYear, prevMonth, startDay);
    }

    final end = _fixedDayCycleEnd(start, startDay);
    return CycleDateRange(
      start: start,
      end: end,
      label: _formatLabel(start, end),
    );
  }

  /// Computes the end date of a fixed-day cycle whose [start] is known.
  /// End = day before the next cycle's clamped start.
  static DateTime _fixedDayCycleEnd(DateTime start, int startDay) {
    final nextYear = start.month == 12 ? start.year + 1 : start.year;
    final nextMonth = start.month == 12 ? 1 : start.month + 1;
    final nextStart = clampedCycleStart(nextYear, nextMonth, startDay);
    return nextStart.subtract(const Duration(days: 1));
  }

  /// Returns the cycle *before* [current] in fixed-day mode.
  static CycleDateRange fixedDayPrevious(CycleDateRange current, int startDay) {
    final dayBefore = current.start.subtract(const Duration(days: 1));
    return fixedDayCycleFor(dayBefore, startDay);
  }

  /// Returns the cycle *after* [current] in fixed-day mode.
  ///
  /// If [current.end] is null (open cycle) the caller should not call this.
  static CycleDateRange fixedDayNext(CycleDateRange current, int startDay) {
    final dayAfter = current.end!.add(const Duration(days: 1));
    return fixedDayCycleFor(dayAfter, startDay);
  }

  /// Current cycle (the one containing today) in fixed-day mode.
  static CycleDateRange fixedDayCurrent(int startDay) {
    return fixedDayCycleFor(DateTime.now(), startDay);
  }

  // ──────────────────────────────────────────────────────────────────────────
  // Salary-triggered / Custom mode helpers
  // ──────────────────────────────────────────────────────────────────────────

  /// Wraps a persisted [BudgetCycle] into a [CycleDateRange].
  static CycleDateRange fromPersistedCycle(BudgetCycle cycle) {
    return CycleDateRange(
      start: DateTime(
        cycle.startDate.year,
        cycle.startDate.month,
        cycle.startDate.day,
      ),
      end: cycle.endDate != null
          ? DateTime(
              cycle.endDate!.year,
              cycle.endDate!.month,
              cycle.endDate!.day,
            )
          : null,
      label: _formatLabel(cycle.startDate, cycle.endDate),
    );
  }

  /// Builds the pre-filled start for the *next* custom cycle:
  /// = previous end + 1 day.
  static DateTime nextCustomStart(DateTime previousEnd) =>
      previousEnd.add(const Duration(days: 1));

  /// Suggests the end date for a new custom cycle with the same length as
  /// [previousStart]→[previousEnd].
  static DateTime nextCustomEnd(DateTime previousStart, DateTime previousEnd) {
    final len = previousEnd.difference(previousStart).inDays;
    final newStart = nextCustomStart(previousEnd);
    return newStart.add(Duration(days: len));
  }

  /// Whether [date] falls on the same calendar day as any of [existing] cycle
  /// starts (used to guard duplicate salary-triggered starts).
  static bool startsOnSameDay(DateTime date, List<BudgetCycle> existing) {
    final d = DateTime(date.year, date.month, date.day);
    return existing.any((c) {
      final s = DateTime(c.startDate.year, c.startDate.month, c.startDate.day);
      return s == d;
    });
  }

  /// Returns the day before [date] (time zeroed).
  static DateTime dayBefore(DateTime date) =>
      DateTime(date.year, date.month, date.day).subtract(const Duration(days: 1));

  // ──────────────────────────────────────────────────────────────────────────
  // Formatting
  // ──────────────────────────────────────────────────────────────────────────

  static final DateFormat _dayMonth = DateFormat('d MMM');
  static final DateFormat _dayMonthYear = DateFormat('d MMM yyyy');

  /// Returns a human-readable label like "25 Nov – 24 Dec 2026".
  static String _formatLabel(DateTime start, DateTime? end) {
    if (end == null) {
      return '${_dayMonth.format(start)} – present';
    }
    final sameYear = start.year == end.year;
    final startStr =
        sameYear ? _dayMonth.format(start) : _dayMonthYear.format(start);
    return '$startStr – ${_dayMonthYear.format(end)}';
  }

  /// Public label builder (used by UI that only has a [CycleDateRange]).
  static String formatCycleLabel(DateTime start, DateTime? end) =>
      _formatLabel(start, end);

  // ──────────────────────────────────────────────────────────────────────────
  // Validation
  // ──────────────────────────────────────────────────────────────────────────

  /// True when [end] >= [start] (required for custom cycles).
  static bool isValidRange(DateTime start, DateTime end) {
    return !end.isBefore(start);
  }

  /// Returns the list of existing [cycles] whose date range overlaps with
  /// [start]–[end].  Used to prevent double-booking in custom mode.
  static List<BudgetCycle> overlapping(
    DateTime start,
    DateTime end,
    List<BudgetCycle> cycles, {
    String? excludeId,
  }) {
    final s = DateTime(start.year, start.month, start.day);
    final e = DateTime(end.year, end.month, end.day);
    return cycles.where((c) {
      if (c.id == excludeId) return false;
      final cs = DateTime(c.startDate.year, c.startDate.month, c.startDate.day);
      final ce = c.endDate != null
          ? DateTime(c.endDate!.year, c.endDate!.month, c.endDate!.day)
          : DateTime(9999, 12, 31);
      return s.isBefore(ce.add(const Duration(days: 1))) &&
          e.isAfter(cs.subtract(const Duration(days: 1)));
    }).toList();
  }

  /// True when there is a gap between [cycles] (sorted by start date).
  /// Transactions falling in gaps belong to no cycle.
  static bool hasGaps(List<BudgetCycle> cycles) {
    if (cycles.length < 2) return false;
    final sorted = [...cycles]
      ..sort((a, b) => a.startDate.compareTo(b.startDate));
    for (var i = 0; i < sorted.length - 1; i++) {
      final thisEnd = sorted[i].endDate;
      if (thisEnd == null) continue; // open cycle — can't have a gap after it
      final nextStart = DateTime(
        sorted[i + 1].startDate.year,
        sorted[i + 1].startDate.month,
        sorted[i + 1].startDate.day,
      );
      final expectedNext = DateTime(
        thisEnd.year,
        thisEnd.month,
        thisEnd.day,
      ).add(const Duration(days: 1));
      if (nextStart.isAfter(expectedNext)) return true;
    }
    return false;
  }
}
