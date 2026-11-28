import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:expense_tracker/data/repositories/category_repository.dart';
import 'package:expense_tracker/data/repositories/transaction_repository.dart';
import 'package:expense_tracker/domain/models/category.dart';
import 'package:expense_tracker/domain/models/transaction.dart';
import 'package:expense_tracker/ui/core/shell/app_shell.dart';
import 'package:expense_tracker/ui/core/widgets/glass_bottom_bar.dart';
import 'package:expense_tracker/ui/features/budgets/view_models/budget_view_model.dart';
import 'package:expense_tracker/data/repositories/budget_repository.dart';
import 'package:expense_tracker/domain/models/budget.dart';
import 'package:expense_tracker/ui/features/home/view_models/home_view_model.dart';
import 'package:expense_tracker/ui/features/home/views/home_view.dart';
import 'package:expense_tracker/ui/features/transactions/views/transactions_view.dart';

class _MockCategoryRepo extends CategoryRepository {
  @override
  Future<List<Category>> getAllCategories() async {
    return [
      Category(
        id: 'cat_food',
        name: 'Food',
        type: TransactionType.expense,
        iconCodePoint: 0xe0f7,
        colorValue: 0xFFEF5350,
      ),
      Category(
        id: 'cat_salary',
        name: 'Salary',
        type: TransactionType.income,
        iconCodePoint: 0xe227,
        colorValue: 0xFF66BB6A,
      ),
    ];
  }
}

class _MockTransactionRepo extends TransactionRepository {
  _MockTransactionRepo(this._transactions);

  final List<Transaction> _transactions;

  @override
  Future<List<Transaction>> getAllTransactions() async => _transactions;

  @override
  Future<List<Transaction>> getTransactionsByType(TransactionType type) async =>
      _transactions.where((t) => t.type == type).toList();
}

class _MockBudgetRepo extends BudgetRepository {
  @override
  Future<List<Budget>> getAllBudgets() async => const [];
}

void main() {
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async => null);
  });

  group('Recent Transactions (Today & Previous Day)', () {
    test('HomeViewModel filters only today and previous day transactions', () async {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day, 10);
      final yesterday = DateTime(now.year, now.month, now.day - 1, 14);
      final twoDaysAgo = DateTime(now.year, now.month, now.day - 2, 9);
      final lastMonth = DateTime(now.year, now.month - 1, 15, 12);

      final txToday = Transaction(
        id: 't_today',
        amount: 50,
        type: TransactionType.expense,
        categoryId: 'cat_food',
        date: today,
        note: 'Today lunch',
      );
      final txYesterday = Transaction(
        id: 't_yesterday',
        amount: 100,
        type: TransactionType.expense,
        categoryId: 'cat_food',
        date: yesterday,
        note: 'Yesterday dinner',
      );
      final txOld = Transaction(
        id: 't_old',
        amount: 200,
        type: TransactionType.expense,
        categoryId: 'cat_food',
        date: twoDaysAgo,
        note: 'Old expense',
      );
      final txLastMonth = Transaction(
        id: 't_last_month',
        amount: 3000,
        type: TransactionType.income,
        categoryId: 'cat_salary',
        date: lastMonth,
        note: 'Last month salary',
      );

      final vm = HomeViewModel(
        categoryRepository: _MockCategoryRepo(),
        transactionRepository: _MockTransactionRepo([
          txToday,
          txYesterday,
          txOld,
          txLastMonth,
        ]),
      );

      await vm.init();

      // Only today and yesterday should be in recentTransactions
      expect(vm.recentTransactions.length, 2);
      expect(vm.recentTransactions.map((t) => t.id), containsAll(['t_today', 't_yesterday']));
      expect(vm.recentTransactions.map((t) => t.id), isNot(contains('t_old')));
      expect(vm.recentTransactions.map((t) => t.id), isNot(contains('t_last_month')));

      // Grouped by day should have 2 keys
      expect(vm.sortedRecentDays.length, 2);
    });

    testWidgets('HomeView renders Recent Transactions header and View all transactions link',
        (tester) async {
      bool viewAllClicked = false;
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day, 11);

      final txToday = Transaction(
        id: 't1',
        amount: 45,
        type: TransactionType.expense,
        categoryId: 'cat_food',
        date: today,
        note: 'Coffee',
      );

      final categoryRepo = _MockCategoryRepo();
      final transactionRepo = _MockTransactionRepo([txToday]);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<HomeViewModel>(
              create: (_) => HomeViewModel(
                categoryRepository: categoryRepo,
                transactionRepository: transactionRepo,
              ),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: HomeView(
                onViewAllTransactions: () {
                  viewAllClicked = true;
                },
              ),
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Header is "Recent Transactions"
      expect(find.text('Recent Transactions'), findsOneWidget);

      // Link "View all transactions" is present
      final viewAllFinder = find.text('View all transactions');
      expect(viewAllFinder, findsOneWidget);

      // Tapping View all transactions triggers callback
      await tester.tap(viewAllFinder);
      await tester.pumpAndSettle();
      expect(viewAllClicked, isTrue);

      // Today's transaction item is shown with "Today · " header
      expect(find.text('Coffee'), findsOneWidget);
      expect(find.textContaining('Today ·'), findsOneWidget);
    });

    testWidgets('Empty state has no Add button, only friendly message',
        (tester) async {
      final now = DateTime.now();
      // Only an old transaction, nothing today or yesterday
      final oldTx = Transaction(
        id: 't_old',
        amount: 200,
        type: TransactionType.expense,
        categoryId: 'cat_food',
        date: DateTime(now.year, now.month, now.day - 5),
        note: 'Past item',
      );

      final categoryRepo = _MockCategoryRepo();
      final transactionRepo = _MockTransactionRepo([oldTx]);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<HomeViewModel>(
              create: (_) => HomeViewModel(
                categoryRepository: categoryRepo,
                transactionRepository: transactionRepo,
              ),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: HomeView(),
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // "View all transactions" link still present so user can access past data
      expect(find.text('View all transactions'), findsOneWidget);

      // Empty state message is shown
      expect(find.text('No recent transactions'), findsOneWidget);
      expect(
        find.text('Transactions from today & previous day will appear here'),
        findsOneWidget,
      );

      // There is the floating Add button on the scaffold, but NO button inside the empty state
      // Specifically "Add Transaction" button in empty state is gone
      expect(find.text('Add Transaction'), findsNothing);
      expect(find.text('Add New Entry'), findsNothing);
    });

    testWidgets('Tapping View all transactions in AppShell navigates to Transactions tab',
        (tester) async {
      final categoryRepo = _MockCategoryRepo();
      final transactionRepo = _MockTransactionRepo([]);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<HomeViewModel>(
              create: (_) => HomeViewModel(
                categoryRepository: categoryRepo,
                transactionRepository: transactionRepo,
              ),
            ),
            ChangeNotifierProvider<BudgetViewModel>(
              create: (_) => BudgetViewModel(
                budgetRepository: _MockBudgetRepo(),
                categoryRepository: categoryRepo,
                transactionRepository: transactionRepo,
              ),
            ),
          ],
          child: const MaterialApp(home: AppShell()),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Start on Home tab
      final indexedStack = tester.widget<IndexedStack>(find.byType(IndexedStack));
      expect(indexedStack.index, 0);

      // Tap "View all transactions"
      await tester.tap(find.text('View all transactions'));
      await tester.pumpAndSettle();

      // Navigated to Transactions tab (index 1)
      final afterStack = tester.widget<IndexedStack>(find.byType(IndexedStack));
      expect(afterStack.index, 1);
      expect(find.byType(TransactionsView), findsOneWidget);
    });

    testWidgets('GlassBottomBar handles Button Navigation bottom padding properly',
        (tester) async {
      // Simulate Android 3-button navigation bar with 48dp bottom view padding
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              viewPadding: EdgeInsets.only(bottom: 48),
              padding: EdgeInsets.only(bottom: 0), // stripped by Scaffold
            ),
            child: Scaffold(
              bottomNavigationBar: GlassBottomBar(
                items: const [
                  GlassNavItem(icon: Icons.home_outlined, activeIcon: Icons.home, label: 'Home'),
                  GlassNavItem(icon: Icons.list_alt_outlined, activeIcon: Icons.list_alt, label: 'Transactions'),
                ],
                selectedIndex: 0,
                onItemSelected: (_) {},
                onAddPressed: () {},
              ),
            ),
          ),
        ),
      );

      await tester.pump();

      // Verify the bar rendered and has proper bottom margin matching viewPadding
      final paddingWidget = tester.widget<Padding>(
        find.descendant(
          of: find.byType(GlassBottomBar),
          matching: find.byType(Padding).first,
        ),
      );
      final insets = paddingWidget.padding as EdgeInsets;
      // Bottom padding must be 48dp to stay completely clear of the 3-button navigation
      expect(insets.bottom, 48.0);
    });
  });
}
