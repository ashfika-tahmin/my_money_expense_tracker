import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:expense_tracker/domain/models/category.dart';
import 'package:expense_tracker/domain/models/transaction.dart';
import 'package:expense_tracker/ui/features/analytics/widgets/analytics_chart_card.dart';
import 'package:expense_tracker/ui/features/analytics/widgets/analytics_data.dart';
import 'package:expense_tracker/ui/features/analytics/widgets/category_donut_chart.dart';
import 'package:expense_tracker/ui/features/analytics/widgets/cumulative_line_chart.dart';
import 'package:expense_tracker/ui/features/analytics/widgets/daily_bar_chart.dart';
import 'package:expense_tracker/ui/features/analytics/widgets/monthly_comparison_chart.dart';

Transaction _tx(double amount, DateTime date, TransactionType type) {
  return Transaction(
    id: '$amount-${date.millisecondsSinceEpoch}-${type.name}',
    amount: amount,
    type: type,
    categoryId: 'cat',
    date: date,
  );
}

void main() {
  group('AnalyticsData', () {
    final month = DateTime(2026, 10);
    final tx = [
      _tx(100, DateTime(2026, 10, 1), TransactionType.expense),
      _tx(50, DateTime(2026, 10, 1), TransactionType.expense),
      _tx(200, DateTime(2026, 10, 5), TransactionType.expense),
      _tx(1000, DateTime(2026, 10, 5), TransactionType.income),
      _tx(80, DateTime(2026, 9, 30), TransactionType.expense),
    ];

    test('dailyTotals groups by day and filters type and month', () {
      final totals = AnalyticsData.dailyTotals(
        tx,
        month,
        type: TransactionType.expense,
      );
      expect(totals.length, 31);
      expect(totals[0], 150); // day 1
      expect(totals[4], 200); // day 5
      expect(totals[29], 0); // September transaction excluded
    });

    test('cumulative produces a running total', () {
      expect(
        AnalyticsData.cumulative([10, 20, 5]),
        [10, 30, 35],
      );
    });

    test('monthsEndingAt returns the requested months oldest first', () {
      final months = AnalyticsData.monthsEndingAt(DateTime(2026, 1), 3);
      expect(
        months.map((m) => '${m.year}-${m.month}'),
        ['2025-11', '2025-12', '2026-1'],
      );
    });

    test('monthTotal filters by type and month', () {
      expect(
        AnalyticsData.monthTotal(tx, month, type: TransactionType.income),
        1000,
      );
    });
  });

  group('chart widgets', () {
    testWidgets('bar, line, donut and comparison charts render', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  DailyBarChart(
                    totals: [10, 20, 0, 35],
                    color: Colors.green,
                  ),
                  CumulativeLineChart(
                    cumulative: [10, 30, 30, 65],
                    color: Colors.green,
                  ),
                  CategoryDonutChart(
                    slices: const [
                      CategorySlice(
                        id: 'a',
                        name: 'Food',
                        value: 60,
                        color: Colors.orange,
                      ),
                      CategorySlice(
                        id: 'b',
                        name: 'Rent',
                        value: 40,
                        color: Colors.blue,
                      ),
                    ],
                    grandTotal: 100,
                  ),
                  MonthlyComparisonChart(
                    months: [
                      DateTime(2026, 9),
                      DateTime(2026, 10),
                    ],
                    transactions: [
                      _tx(100, DateTime(2026, 9, 2), TransactionType.income),
                      _tx(50, DateTime(2026, 10, 2), TransactionType.expense),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Category breakdown'), findsNothing);
      expect(find.byType(CategoryDonutChart), findsOneWidget);
      expect(find.byType(DailyBarChart), findsOneWidget);
      expect(find.byType(CumulativeLineChart), findsOneWidget);
      expect(find.byType(MonthlyComparisonChart), findsOneWidget);
    });
  });
}
