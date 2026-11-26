import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'package:expense_tracker/data/repositories/category_repository.dart';
import 'package:expense_tracker/data/repositories/transaction_repository.dart';
import 'package:expense_tracker/domain/models/category.dart';
import 'package:expense_tracker/domain/models/transaction.dart';
import 'package:expense_tracker/ui/features/home/view_models/home_view_model.dart';
import 'package:expense_tracker/ui/features/transactions/views/transactions_view.dart';

// ── Fakes (no SQLite in widget tests) ────────────────────────────────────────

class _FakeCategoryRepository extends CategoryRepository {
  @override
  Future<List<Category>> getAllCategories() async => [
        Category(
          id: 'exp_food',
          name: 'Food Purpose',
          type: TransactionType.expense,
          iconCodePoint: 0xe0f7,
          colorValue: 0xFFEF5350,
        ),
        Category(
          id: 'inc_salary',
          name: 'Salary',
          type: TransactionType.income,
          iconCodePoint: 0xe227,
          colorValue: 0xFF66BB6A,
        ),
      ];
}

class _FakeTransactionRepository extends TransactionRepository {
  _FakeTransactionRepository(this._transactions);

  final List<Transaction> _transactions;

  @override
  Future<List<Transaction>> getAllTransactions() async => _transactions;

  @override
  Future<List<Transaction>> getTransactionsByType(TransactionType type) async =>
      _transactions.where((t) => t.type == type).toList();
}

// ── Helpers ──────────────────────────────────────────────────────────────────

/// Normalised date [days] before today.
DateTime _daysAgo(int days) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  return DateTime(today.year, today.month, today.day - days);
}

List<Transaction> _fixtureTransactions() => [
      Transaction(
        id: 't1',
        amount: 100,
        type: TransactionType.expense,
        categoryId: 'exp_food',
        date: _daysAgo(0),
        note: 'Today tx',
      ),
      Transaction(
        id: 't2',
        amount: 200,
        type: TransactionType.expense,
        categoryId: 'exp_food',
        date: _daysAgo(3),
        note: 'Three days ago',
      ),
      Transaction(
        id: 't3',
        amount: 300,
        type: TransactionType.expense,
        categoryId: 'exp_food',
        date: _daysAgo(10),
        note: 'Ten days ago',
      ),
      Transaction(
        id: 't4',
        amount: 400,
        type: TransactionType.expense,
        categoryId: 'exp_food',
        date: _daysAgo(20),
        note: 'Twenty days ago',
      ),
      Transaction(
        id: 't5',
        amount: 500,
        type: TransactionType.expense,
        categoryId: 'exp_food',
        date: _daysAgo(45),
        note: 'Forty five ago',
      ),
    ];

Future<HomeViewModel> _buildViewModel() async {
  final vm = HomeViewModel(
    categoryRepository: _FakeCategoryRepository(),
    transactionRepository: _FakeTransactionRepository(_fixtureTransactions()),
  );
  await vm.init();
  // Unfiltered view = full history so assertions never depend on the
  // calendar month the tests happen to run in.
  vm.toggleMonthFilter(false);
  return vm;
}

Future<void> _pumpView(WidgetTester tester, HomeViewModel vm) async {
  await tester.pumpWidget(
    ChangeNotifierProvider<HomeViewModel>.value(
      value: vm,
      child: const MaterialApp(home: TransactionsView()),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> _openFilterMenu(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.filter_alt_outlined));
  await tester.pumpAndSettle();
}

Future<void> _openPeriodCard(WidgetTester tester) async {
  await _openFilterMenu(tester);
  await tester.tap(find.text('Period'));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    // Reply to platform messages so nothing ever hangs.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async => null);
  });

  testWidgets('filter button offers Week, Month and Period', (tester) async {
    await _pumpView(tester, await _buildViewModel());

    await _openFilterMenu(tester);

    expect(find.text('Week'), findsOneWidget);
    expect(find.text('Month'), findsOneWidget);
    expect(find.text('Period'), findsOneWidget);
  });

  testWidgets('Week shows only the last week of data', (tester) async {
    await _pumpView(tester, await _buildViewModel());

    await _openFilterMenu(tester);
    await tester.tap(find.text('Week'));
    await tester.pumpAndSettle();

    expect(find.text('Today tx'), findsOneWidget);
    expect(find.text('Three days ago'), findsOneWidget);
    expect(find.text('Ten days ago'), findsNothing);
    expect(find.text('Twenty days ago'), findsNothing);
    expect(find.text('Forty five ago'), findsNothing);

    // Active filter indicator.
    expect(find.byIcon(Icons.filter_alt), findsOneWidget);
    expect(find.byIcon(Icons.filter_alt_outlined), findsNothing);
  });

  testWidgets('Month shows only the last month of data', (tester) async {
    await _pumpView(tester, await _buildViewModel());

    await _openFilterMenu(tester);
    await tester.tap(find.text('Month'));
    await tester.pumpAndSettle();

    expect(find.text('Today tx'), findsOneWidget);
    expect(find.text('Three days ago'), findsOneWidget);
    expect(find.text('Ten days ago'), findsOneWidget);
    expect(find.text('Twenty days ago'), findsOneWidget);
    expect(find.text('Forty five ago'), findsNothing);
    expect(find.byIcon(Icons.filter_alt), findsOneWidget);
  });

  testWidgets('Period card defaults to today → 15 days ago; Cancel '
      'applies nothing', (tester) async {
    await _pumpView(tester, await _buildViewModel());

    await _openPeriodCard(tester);

    // Card shown with default dates.
    expect(find.text('Custom period'), findsOneWidget);
    final format = DateFormat('EEE, d MMM yyyy');
    expect(find.text(format.format(_daysAgo(15))), findsOneWidget);
    expect(find.text(format.format(_daysAgo(0))), findsOneWidget);

    // Cancel → nothing changes.
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Custom period'), findsNothing);
    expect(find.text('Today tx'), findsOneWidget);
    expect(find.text('Twenty days ago'), findsOneWidget);
    expect(find.text('Forty five ago'), findsOneWidget);
    expect(find.byIcon(Icons.filter_alt_outlined), findsOneWidget);
  });

  testWidgets('Period card Apply filters to the chosen range', (tester) async {
    await _pumpView(tester, await _buildViewModel());

    await _openPeriodCard(tester);
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    // Default range = today → 15 days ago.
    expect(find.text('Today tx'), findsOneWidget);
    expect(find.text('Three days ago'), findsOneWidget);
    expect(find.text('Ten days ago'), findsOneWidget);
    expect(find.text('Twenty days ago'), findsNothing);
    expect(find.text('Forty five ago'), findsNothing);
    expect(find.text('Custom period'), findsNothing);
    expect(find.byIcon(Icons.filter_alt), findsOneWidget);
  });
}
