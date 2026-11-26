import 'package:flutter_test/flutter_test.dart';
import 'package:expense_tracker/domain/models/budget.dart';
import 'package:expense_tracker/domain/models/category.dart';
import 'package:expense_tracker/domain/models/transaction.dart';

void main() {
  group('Domain Models Test', () {
    test('Category model creation and serialization', () {
      final category = Category(
        id: 'cat_1',
        name: 'House Purpose',
        type: TransactionType.expense,
      );

      expect(category.id, 'cat_1');
      expect(category.name, 'House Purpose');
      expect(category.type, TransactionType.expense);
      expect(category.isSubCategory, isFalse);

      final map = category.toMap();
      final fromMap = Category.fromMap(map);
      expect(fromMap.id, category.id);
      expect(fromMap.name, category.name);
      expect(fromMap.type, category.type);
    });

    test('Sub-category correctly identifies parent', () {
      final subCat = Category(
        id: 'sub_1',
        name: 'House Rent',
        type: TransactionType.expense,
        parentId: 'cat_1',
      );

      expect(subCat.isSubCategory, isTrue);
      expect(subCat.parentId, 'cat_1');
    });

    test('Transaction model creation and serialization', () {
      final now = DateTime.now();
      final tx = Transaction(
        id: 'tx_1',
        amount: 5000.0,
        type: TransactionType.expense,
        categoryId: 'cat_1',
        subCategoryId: 'sub_1',
        date: now,
        note: 'Monthly Rent',
      );

      expect(tx.id, 'tx_1');
      expect(tx.amount, 5000.0);
      expect(tx.type, TransactionType.expense);
      expect(tx.note, 'Monthly Rent');

      final map = tx.toMap();
      final fromMap = Transaction.fromMap(map);
      expect(fromMap.id, tx.id);
      expect(fromMap.amount, tx.amount);
      expect(fromMap.type, tx.type);
      expect(fromMap.categoryId, tx.categoryId);
      expect(fromMap.subCategoryId, tx.subCategoryId);
      expect(fromMap.note, tx.note);
    });

    test('Budget model creation and serialization', () {
      final budget = Budget(
        id: 'bgt_1',
        categoryId: 'exp_house',
        year: 2026,
        month: 11,
        amount: 25000,
        note: 'Monthly house plan',
      );

      expect(budget.monthDate, DateTime(2026, 11));
      expect(
        budget.appliesTo('exp_house', DateTime(2026, 11)),
        isTrue,
      );
      expect(
        budget.appliesTo('exp_house', DateTime(2026, 12)),
        isFalse,
      );

      final map = budget.toMap();
      final fromMap = Budget.fromMap(map);
      expect(fromMap.id, budget.id);
      expect(fromMap.categoryId, budget.categoryId);
      expect(fromMap.year, budget.year);
      expect(fromMap.month, budget.month);
      expect(fromMap.amount, budget.amount);
      expect(fromMap.note, budget.note);
    });

    test('BudgetCategoryProgress reports correct status thresholds', () {
      const budget = Budget(
        id: 'bgt_1',
        categoryId: 'exp_house',
        year: 2026,
        month: 11,
        amount: 10000,
      );

      BudgetStatus statusFor(double spent) {
        return BudgetCategoryProgress(
          budget: budget,
          category: null,
          spent: spent,
        ).status;
      }

      final safe = BudgetCategoryProgress(
        budget: budget,
        category: null,
        spent: 5000,
      );
      expect(safe.status, BudgetStatus.safe);
      expect(safe.remaining, 5000);
      expect(safe.percentUsed, 50);

      final watch = BudgetCategoryProgress(
        budget: budget,
        category: null,
        spent: 8500,
      );
      expect(watch.status, BudgetStatus.watch);

      final over = BudgetCategoryProgress(
        budget: budget,
        category: null,
        spent: 12000,
      );
      expect(over.status, BudgetStatus.over);
      expect(over.isOver, isTrue);
      expect(over.remaining, -2000);
      expect(over.percentUsed, 120);

      // Guard: 80% exactly is still "watch", below it is "safe".
      expect(statusFor(7999), BudgetStatus.safe);
      expect(statusFor(8000), BudgetStatus.watch);
      expect(statusFor(10000), BudgetStatus.watch);
      expect(statusFor(10001), BudgetStatus.over);
    });

    test('BudgetMonthSummary aggregates planned and spent totals', () {
      const budgetA = Budget(
        id: 'b1',
        categoryId: 'exp_house',
        year: 2026,
        month: 11,
        amount: 20000,
      );
      const budgetB = Budget(
        id: 'b2',
        categoryId: 'exp_office',
        year: 2026,
        month: 11,
        amount: 10000,
      );

      final summary = BudgetMonthSummary(
        month: DateTime(2026, 11),
        items: [
          BudgetCategoryProgress(budget: budgetA, category: null, spent: 25000),
          BudgetCategoryProgress(budget: budgetB, category: null, spent: 5000),
        ],
        planned: 30000,
        spent: 30000,
      );

      expect(summary.isEmpty, isFalse);
      expect(summary.planned, 30000);
      expect(summary.spent, 30000);
      expect(summary.remaining, 0);
      expect(summary.percentUsed, 100);
      expect(summary.status, BudgetStatus.watch);
      expect(summary.daysInMonth, 30);
      expect(BudgetMonthSummary.empty(DateTime(2026, 11)).isEmpty, isTrue);
    });
  });
}
