import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:expense_tracker/data/repositories/budget_repository.dart';
import 'package:expense_tracker/data/repositories/category_repository.dart';
import 'package:expense_tracker/data/repositories/transaction_repository.dart';
import 'package:expense_tracker/domain/models/budget.dart';
import 'package:expense_tracker/domain/models/category.dart';
import 'package:expense_tracker/domain/models/transaction.dart';
import 'package:expense_tracker/ui/features/budgets/view_models/budget_view_model.dart';
import 'package:expense_tracker/ui/core/widgets/glass_add_button.dart';
import 'package:expense_tracker/ui/features/budgets/views/budgets_view.dart';
import 'package:expense_tracker/ui/features/budgets/widgets/add_budget_sheet.dart';
import 'package:expense_tracker/ui/features/budgets/widgets/budget_overview_card.dart';

// ── Fakes (avoid touching SQLite in widget tests) ────────────────────────────

class _FakeBudgetRepository extends BudgetRepository {
  _FakeBudgetRepository([List<Budget>? budgets]) : _budgets = [...?budgets];

  final List<Budget> _budgets;

  @override
  Future<List<Budget>> getAllBudgets() async => List.of(_budgets);

  @override
  Future<void> insertBudget(Budget budget) async => _budgets.add(budget);

  @override
  Future<void> updateBudget(Budget budget) async {
    final i = _budgets.indexWhere((b) => b.id == budget.id);
    if (i != -1) _budgets[i] = budget;
  }

  @override
  Future<void> deleteBudget(String id) async {
    _budgets.removeWhere((b) => b.id == id);
  }
}

class _FakeCategoryRepository extends CategoryRepository {
  _FakeCategoryRepository(this._categories);

  final List<Category> _categories;

  @override
  Future<List<Category>> getAllCategories() async => List.of(_categories);
}

class _FakeTransactionRepository extends TransactionRepository {
  _FakeTransactionRepository(this._transactions);

  final List<Transaction> _transactions;

  @override
  Future<List<Transaction>> getTransactionsByType(TransactionType type) async =>
      _transactions.where((t) => t.type == type).toList();
}

// ── Fixtures ─────────────────────────────────────────────────────────────────

Category _cat(
  String id,
  String name, {
  String? parentId,
  int color = 0xFFEF5350,
  int icon = 0xe318,
}) {
  return Category(
    id: id,
    name: name,
    type: TransactionType.expense,
    parentId: parentId,
    iconCodePoint: icon,
    colorValue: color,
  );
}

BudgetViewModel _buildViewModel({List<Budget>? budgets}) {
  final now = DateTime.now();
  return BudgetViewModel(
    budgetRepository: _FakeBudgetRepository(budgets),
    categoryRepository: _FakeCategoryRepository([
      _cat('exp_house', 'House Purpose'),
      _cat('exp_office', 'Office Purpose', color: 0xFF42A5F5, icon: 0xe0f7),
      _cat('exp_house_rent', 'House Rent', parentId: 'exp_house'),
    ]),
    transactionRepository: _FakeTransactionRepository([
      Transaction(
        id: 'tx_1',
        amount: 10000,
        type: TransactionType.expense,
        categoryId: 'exp_house',
        date: DateTime(now.year, now.month, 5),
      ),
      Transaction(
        id: 'tx_2',
        amount: 4000,
        type: TransactionType.expense,
        categoryId: 'exp_house_rent',
        date: DateTime(now.year, now.month, 6),
      ),
      Transaction(
        id: 'tx_3',
        amount: 6000,
        type: TransactionType.expense,
        categoryId: 'exp_office',
        date: DateTime(now.year, now.month, 7),
      ),
    ]),
  );
}

Budget _houseBudget() {
  final now = DateTime.now();
  return Budget(
    id: 'bgt_house',
    categoryId: 'exp_house',
    year: now.year,
    month: now.month,
    amount: 20000,
    note: 'House plan',
  );
}

const List<String> _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

Future<BudgetViewModel> _pumpBudgetsView(WidgetTester tester) async {
  final vm = _buildViewModel(budgets: [_houseBudget()]);
  await tester.pumpWidget(
    // Provider must sit above MaterialApp so pushed sheets can read it
    // (mirrors the real app wiring in main.dart).
    ChangeNotifierProvider<BudgetViewModel>.value(
      value: vm,
      child: const MaterialApp(home: BudgetsView()),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  return vm;
}

Future<void> _pumpCard(
  WidgetTester tester,
  BudgetViewModel vm, {
  required VoidCallback onOpenPlan,
}) async {
  await vm.refresh();
  await tester.pumpWidget(
    ChangeNotifierProvider<BudgetViewModel>.value(
      value: vm,
      child: MaterialApp(
        home: Scaffold(body: BudgetOverviewCard(onOpenPlan: onOpenPlan)),
      ),
    ),
  );
  await tester.pump();
}

// ── Tests ────────────────────────────────────────────────────────────────────

void main() {
  group('Budget Planning page', () {
    testWidgets('renders planner with month selector and summary',
        (tester) async {
      await _pumpBudgetsView(tester);

      expect(find.text('Budget Planner'), findsOneWidget);
      expect(find.text('This Month'), findsOneWidget);
      expect(find.text('Next Month'), findsOneWidget);
      expect(find.textContaining('Planning for'), findsOneWidget);

      // Hero summary: planned 20,000, spent 14,000 (own + sub-category
      // roll-up), left 6,000 → 70% used.
      expect(find.text('৳20,000'), findsWidgets);
      expect(find.text('৳14,000'), findsNWidgets(2)); // hero + tile
      expect(find.text('৳6,000'), findsWidgets);
      expect(find.text('70%'), findsNWidgets(2)); // hero gauge + tile

      // Budget tile for the planned category.
      expect(find.text('House Purpose'), findsOneWidget);
      expect(find.text('House plan'), findsOneWidget);

      // Office has spending but no plan yet.
      expect(find.text('Spending without a budget'), findsOneWidget);
      expect(find.text('Office Purpose'), findsOneWidget);
      expect(find.text('৳6,000 spent, no limit'), findsOneWidget);
    });

    testWidgets('switching to Next Month shows the empty planning state',
        (tester) async {
      await _pumpBudgetsView(tester);

      await tester.tap(find.text('Next Month'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final nextMonth =
          DateTime(DateTime.now().year, DateTime.now().month + 1);
      final label = '${_months[nextMonth.month - 1]} ${nextMonth.year}';

      expect(
        find.textContaining('No budgets planned for $label'),
        findsOneWidget,
      );
      expect(find.textContaining('Planning for'), findsOneWidget);
      // A future month has no spending yet.
      expect(find.text('Spending without a budget'), findsNothing);
      expect(find.text('Add First Budget'), findsOneWidget);
    });

    testWidgets('Add Budget sheet validates and saves a new plan',
        (tester) async {
      final vm = await _pumpBudgetsView(tester);

      await tester.tap(find.widgetWithText(GlassAddButton, 'Add Budget'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Title (sheet) + floating button label both say "Add Budget".
      expect(find.text('Add Budget'), findsNWidgets(2));
      expect(find.text('MONTHLY LIMIT'), findsOneWidget);
      expect(find.text('Quick fill'), findsOneWidget);

      // Enter an amount first, then submit without a category → inline error.
      await tester.enterText(find.byType(TextFormField).first, '9000');
      await tester.pump();
      await tester.tap(find.text('Save Budget'));
      await tester.pump();
      expect(find.text('Select a category'), findsOneWidget);

      // Pick "Office Purpose" inside the sheet (page behind shows it too).
      await tester.tap(
        find.descendant(
          of: find.byType(AddBudgetSheet),
          matching: find.text('Office Purpose'),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('Save Budget'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Sheet closed, budget saved, office no longer "unbudgeted".
      expect(find.text('Save Budget'), findsNothing);
      expect(vm.budgets.length, 2);
      expect(find.text('Spending without a budget'), findsNothing);
      expect(find.text('৳9,000'), findsWidgets); // hero "Left"
    });

    testWidgets('tapping a budget tile opens the Edit sheet',
        (tester) async {
      await _pumpBudgetsView(tester);

      await tester.tap(find.text('House Purpose'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Edit Budget'), findsOneWidget);
      expect(find.text('Update Budget'), findsOneWidget);
      expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField).first)
            .controller
            ?.text,
        '20000',
      );
    });

    testWidgets('expandable card shows and hides subcategory breakdown',
        (tester) async {
      final now = DateTime.now();
      final houseBudget = _houseBudget();
      final rentBudget = Budget(
        id: 'bgt_rent',
        categoryId: 'exp_house_rent',
        year: now.year,
        month: now.month,
        amount: 5000,
      );

      final vm = _buildViewModel(budgets: [houseBudget, rentBudget]);
      await tester.pumpWidget(
        ChangeNotifierProvider<BudgetViewModel>.value(
          value: vm,
          child: const MaterialApp(home: BudgetsView()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Subcategories breakdown toggle is visible
      expect(find.text('1 Subcategories'), findsOneWidget);
      expect(find.text('View breakdown'), findsOneWidget);

      // Subcategory details not visible initially
      expect(find.text('House Rent'), findsNothing);

      // Tap to expand
      await tester.tap(find.text('View breakdown'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Hide breakdown'), findsOneWidget);
      expect(find.text('House Rent'), findsOneWidget);
      expect(find.text('৳4,000 / ৳5,000'), findsOneWidget);

      // Tap to collapse
      await tester.tap(find.text('Hide breakdown'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('View breakdown'), findsOneWidget);
      expect(find.text('House Rent'), findsNothing);
    });
  });

  group('Home budget overview card', () {
    testWidgets('shows plan vs spent and reacts to taps', (tester) async {
      final vm = _buildViewModel(budgets: [_houseBudget()]);
      var opened = false;

      await _pumpCard(tester, vm, onOpenPlan: () => opened = true);

      expect(find.text('Monthly Budget'), findsOneWidget);
      expect(find.text('৳20,000'), findsOneWidget); // planned
      expect(find.text('৳14,000'), findsOneWidget); // spent
      expect(find.text('On track'), findsOneWidget); // status chip

      await tester.tap(find.text('Monthly Budget'));
      await tester.pump();
      expect(opened, isTrue);
    });

    testWidgets('shows the plan prompt when nothing is planned',
        (tester) async {
      final vm = _buildViewModel(budgets: []);

      await _pumpCard(tester, vm, onOpenPlan: () {});

      expect(find.text('No budget planned yet'), findsOneWidget);
      expect(find.text('Plan'), findsOneWidget);
    });
  });
}
