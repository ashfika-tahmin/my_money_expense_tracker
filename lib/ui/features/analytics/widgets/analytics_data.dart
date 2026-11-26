import '../../../../domain/models/category.dart';
import '../../../../domain/models/transaction.dart';

/// Pure helpers that turn raw transactions into chart-ready series.
class AnalyticsData {
  AnalyticsData._();

  /// Number of days to show for [month]. For the current month we stop at
  /// today so the chart isn't dominated by empty future days.
  static int maxDay(DateTime month) {
    final now = DateTime.now();
    final daysInMonth =
        DateTime(month.year, month.month + 1, 0).day;
    final isCurrentMonth =
        month.year == now.year && month.month == now.month;
    return isCurrentMonth ? now.day : daysInMonth;
  }

  /// Daily totals indexed by day - 1. Only transactions in [month] are used.
  static List<double> dailyTotals(
    List<Transaction> transactions,
    DateTime month, {
    required TransactionType type,
  }) {
    final max = maxDay(month);
    final totals = List<double>.filled(max, 0);
    for (final t in transactions) {
      if (t.type != type) continue;
      if (t.date.year != month.year || t.date.month != month.month) continue;
      final day = t.date.day;
      if (day >= 1 && day <= max) {
        totals[day - 1] += t.amount;
      }
    }
    return totals;
  }

  /// Running total across [totals] (index 0 = day 1).
  static List<double> cumulative(List<double> totals) {
    var running = 0.0;
    return totals.map((value) {
      running += value;
      return running;
    }).toList();
  }

  /// The [count] months ending at [end], oldest first.
  static List<DateTime> monthsEndingAt(DateTime end, int count) {
    return List.generate(count, (i) {
      return DateTime(end.year, end.month - (count - 1 - i));
    });
  }

  /// Total for a given type within one calendar month.
  static double monthTotal(
    List<Transaction> transactions,
    DateTime month, {
    required TransactionType type,
  }) {
    return transactions
        .where((t) =>
            t.type == type &&
            t.date.year == month.year &&
            t.date.month == month.month)
        .fold(0.0, (sum, t) => sum + t.amount);
  }
}
