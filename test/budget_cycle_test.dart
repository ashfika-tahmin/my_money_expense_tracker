import 'package:expense_tracker/data/repositories/budget_cycle_repository.dart';
import 'package:expense_tracker/data/repositories/budget_repository.dart';
import 'package:expense_tracker/data/repositories/category_repository.dart';
import 'package:expense_tracker/data/repositories/transaction_repository.dart';
import 'package:expense_tracker/data/services/budget_cycle_service.dart';
import 'package:expense_tracker/data/services/profile_settings_service.dart';
import 'package:expense_tracker/domain/models/budget.dart';
import 'package:expense_tracker/domain/models/budget_cycle.dart';
import 'package:expense_tracker/domain/models/category.dart';
import 'package:expense_tracker/domain/models/transaction.dart';
import 'package:expense_tracker/ui/features/budgets/view_models/budget_view_model.dart';
import 'package:expense_tracker/ui/features/home/view_models/home_view_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeBudgetRepo extends BudgetRepository {
  List<Budget> storage = [];

  @override
  Future<List<Budget>> getAllBudgets() async => storage;

  @override
  Future<void> insertBudget(Budget budget) async {
    storage.removeWhere((b) =>
        b.id == budget.id ||
        (budget.cycleId != null &&
            b.categoryId == budget.categoryId &&
            b.cycleId == budget.cycleId));
    storage.add(budget);
  }
}

class FakeCategoryRepo extends CategoryRepository {
  @override
  Future<List<Category>> getAllCategories() async => [
        const Category(
          id: 'inc_salary',
          name: 'Salary',
          type: TransactionType.income,
        ),
        const Category(
          id: 'exp_food',
          name: 'Food',
          type: TransactionType.expense,
        ),
      ];
}

class FakeTransactionRepo extends TransactionRepository {
  List<Transaction> storage = [];

  @override
  Future<List<Transaction>> getAllTransactions() async => storage;

  @override
  Future<void> insertTransaction(Transaction transaction) async {
    storage.add(transaction);
  }
}

class FakeCycleRepo extends BudgetCycleRepository {
  List<BudgetCycle> cycles = [];

  @override
  Future<List<BudgetCycle>> getAllCycles() async => cycles;

  @override
  Future<BudgetCycle?> getActiveCycle() async {
    try {
      return cycles.firstWhere((c) => c.isActive);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<String> openNewCycle({
    required CycleMode mode,
    required DateTime startDate,
    String? previousId,
    DateTime? previousEndDate,
  }) async {
    if (previousId != null && previousEndDate != null) {
      final idx = cycles.indexWhere((c) => c.id == previousId);
      if (idx != -1) {
        cycles[idx] = cycles[idx].copyWith(
          endDate: previousEndDate,
          isActive: false,
        );
      }
    } else {
      for (var i = 0; i < cycles.length; i++) {
        cycles[i] = cycles[i].copyWith(isActive: false);
      }
    }

    final newCycle = BudgetCycle(
      id: 'cycle_${cycles.length + 1}',
      mode: mode,
      startDate: startDate,
      isActive: true,
    );
    cycles.add(newCycle);
    return newCycle.id;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('BudgetCycleService - Fixed Day Mode', () {
    test('Clamps start day to month length correctly', () {
      // Jan 31 -> Jan 31
      expect(
        BudgetCycleService.clampedCycleStart(2026, 1, 31),
        DateTime(2026, 1, 31),
      );
      // Feb in common year (2025) -> Feb 28
      expect(
        BudgetCycleService.clampedCycleStart(2025, 2, 31),
        DateTime(2025, 2, 28),
      );
      // Feb in leap year (2024) -> Feb 29
      expect(
        BudgetCycleService.clampedCycleStart(2024, 2, 31),
        DateTime(2024, 2, 29),
      );
      // Apr 31 -> Apr 30
      expect(
        BudgetCycleService.clampedCycleStart(2026, 4, 31),
        DateTime(2026, 4, 30),
      );
    });

    test('Cycle date boundaries with startDay = 25', () {
      // Date in November (e.g. 26 Nov 2026) -> 25 Nov 2026 to 24 Dec 2026
      final novCycle =
          BudgetCycleService.fixedDayCycleFor(DateTime(2026, 11, 26), 25);
      expect(novCycle.start, DateTime(2026, 11, 25));
      expect(novCycle.end, DateTime(2026, 12, 24));

      // Date before the start day (e.g. 10 Nov 2026) -> 25 Oct 2026 to 24 Nov 2026
      final prevCycle =
          BudgetCycleService.fixedDayCycleFor(DateTime(2026, 11, 10), 25);
      expect(prevCycle.start, DateTime(2026, 10, 25));
      expect(prevCycle.end, DateTime(2026, 11, 24));
    });

    test('Cycle handles year boundaries (Dec -> Jan)', () {
      // 28 Dec 2026 with startDay = 25 -> 25 Dec 2026 to 24 Jan 2027
      final cycle =
          BudgetCycleService.fixedDayCycleFor(DateTime(2026, 12, 28), 25);
      expect(cycle.start, DateTime(2026, 12, 25));
      expect(cycle.end, DateTime(2027, 1, 24));
    });

    test('Cycle with startDay = 31 clamps to Feb 28 and ends day before March 31', () {
      // Cycle starting in Jan 31, 2026
      final janCycle =
          BudgetCycleService.fixedDayCycleFor(DateTime(2026, 1, 31), 31);
      expect(janCycle.start, DateTime(2026, 1, 31));
      // Next cycle starts on clamped Feb (Feb 28). End date is day before -> Feb 27.
      expect(janCycle.end, DateTime(2026, 2, 27));

      // Next cycle
      final febCycle = BudgetCycleService.fixedDayNext(janCycle, 31);
      expect(febCycle.start, DateTime(2026, 2, 28));
      // March has 31 days, so next cycle starts Mar 31. End date is day before -> Mar 30.
      expect(febCycle.end, DateTime(2026, 3, 30));
    });

    test('Previous and next cycle navigation in fixed day mode', () {
      final current =
          BudgetCycleService.fixedDayCycleFor(DateTime(2026, 6, 15), 10);
      expect(current.start, DateTime(2026, 6, 10));
      expect(current.end, DateTime(2026, 7, 9));

      final prev = BudgetCycleService.fixedDayPrevious(current, 10);
      expect(prev.start, DateTime(2026, 5, 10));
      expect(prev.end, DateTime(2026, 6, 9));

      final next = BudgetCycleService.fixedDayNext(current, 10);
      expect(next.start, DateTime(2026, 7, 10));
      expect(next.end, DateTime(2026, 8, 9));
    });
  });

  group('BudgetCycleService - Salary-Triggered Mode', () {
    test('Guards against double start on the same day', () {
      final existingCycles = [
        BudgetCycle(
          id: 'c1',
          mode: CycleMode.salaryTriggered,
          startDate: DateTime(2026, 11, 20),
          isActive: true,
        ),
      ];

      expect(
        BudgetCycleService.startsOnSameDay(
          DateTime(2026, 11, 20, 14, 30),
          existingCycles,
        ),
        isTrue,
      );

      expect(
        BudgetCycleService.startsOnSameDay(
          DateTime(2026, 11, 21),
          existingCycles,
        ),
        isFalse,
      );
    });

    test('dayBefore helper returns midnight of previous day', () {
      final prev = BudgetCycleService.dayBefore(DateTime(2026, 11, 25, 18, 0));
      expect(prev, DateTime(2026, 11, 24));
    });
  });

  group('BudgetCycleService - Custom Range Mode', () {
    test('Validates end >= start', () {
      expect(
        BudgetCycleService.isValidRange(
          DateTime(2026, 11, 1),
          DateTime(2026, 11, 30),
        ),
        isTrue,
      );
      expect(
        BudgetCycleService.isValidRange(
          DateTime(2026, 11, 30),
          DateTime(2026, 11, 1),
        ),
        isFalse,
      );
    });

    test('Detects overlapping custom cycles', () {
      final existing = [
        BudgetCycle(
          id: 'c1',
          mode: CycleMode.custom,
          startDate: DateTime(2026, 11, 1),
          endDate: DateTime(2026, 11, 30),
          isActive: false,
        ),
      ];

      // Overlapping
      expect(
        BudgetCycleService.overlapping(
          DateTime(2026, 11, 15),
          DateTime(2026, 12, 15),
          existing,
        ),
        isNotEmpty,
      );

      // Non-overlapping
      expect(
        BudgetCycleService.overlapping(
          DateTime(2026, 12, 1),
          DateTime(2026, 12, 31),
          existing,
        ),
        isEmpty,
      );
    });

    test('Pre-fills next custom cycle start as previous end + 1 day', () {
      final prevEnd = DateTime(2026, 11, 20);
      final nextStart = BudgetCycleService.nextCustomStart(prevEnd);
      expect(nextStart, DateTime(2026, 11, 21));

      final prevStart = DateTime(2026, 10, 21); // 30 days duration
      final nextEnd = BudgetCycleService.nextCustomEnd(prevStart, prevEnd);
      expect(nextEnd, DateTime(2026, 12, 21));
    });

    test('Detects gaps between custom cycles', () {
      // Gap between 10 Nov and 15 Nov
      final cyclesWithGap = [
        BudgetCycle(
          id: 'c1',
          mode: CycleMode.custom,
          startDate: DateTime(2026, 10, 1),
          endDate: DateTime(2026, 10, 31),
          isActive: false,
        ),
        BudgetCycle(
          id: 'c2',
          mode: CycleMode.custom,
          startDate: DateTime(2026, 11, 5), // gap 1 Nov - 4 Nov
          endDate: DateTime(2026, 11, 30),
          isActive: false,
        ),
      ];
      expect(BudgetCycleService.hasGaps(cyclesWithGap), isTrue);

      // Seamless
      final seamlessCycles = [
        BudgetCycle(
          id: 'c1',
          mode: CycleMode.custom,
          startDate: DateTime(2026, 10, 1),
          endDate: DateTime(2026, 10, 31),
          isActive: false,
        ),
        BudgetCycle(
          id: 'c2',
          mode: CycleMode.custom,
          startDate: DateTime(2026, 11, 1),
          endDate: DateTime(2026, 11, 30),
          isActive: false,
        ),
      ];
      expect(BudgetCycleService.hasGaps(seamlessCycles), isFalse);
    });
  });

  group('HomeViewModel - Cycle Integration', () {
    test('Groups and filters transactions by selected cycle', () async {
      final fakeTxRepo = FakeTransactionRepo();
      final fakeCycleRepo = FakeCycleRepo();
      final fakeCatRepo = FakeCategoryRepo();

      // Configure Fixed Day mode with startDay = 25
      final settings = ProfileSettingsService.instance;
      await settings.init();
      await settings.setCycleMode(CycleMode.fixedDay);
      await settings.setFixedCycleStartDay(25);

      // Transactions
      fakeTxRepo.storage = [
        // Inside cycle (25 Nov - 24 Dec 2026)
        Transaction(
          id: 't1',
          amount: 500,
          type: TransactionType.expense,
          categoryId: 'exp_food',
          date: DateTime(2026, 11, 26),
        ),
        Transaction(
          id: 't2',
          amount: 1000,
          type: TransactionType.income,
          categoryId: 'inc_salary',
          date: DateTime(2026, 12, 1),
        ),
        // Outside cycle (before 25 Nov 2026)
        Transaction(
          id: 't3',
          amount: 300,
          type: TransactionType.expense,
          categoryId: 'exp_food',
          date: DateTime(2026, 11, 20),
        ),
      ];

      final vm = HomeViewModel(
        categoryRepository: fakeCatRepo,
        transactionRepository: fakeTxRepo,
        budgetCycleRepository: fakeCycleRepo,
      );

      await vm.init();

      // Explicitly set cycle to 25 Nov - 24 Dec 2026
      vm.setSelectedCycle(
        BudgetCycleService.fixedDayCycleFor(DateTime(2026, 11, 26), 25),
      );

      expect(vm.currentTransactions.length, 2);
      expect(vm.totalExpense, 500);
      expect(vm.totalIncome, 1000);
      expect(vm.balance, 500);
    });

    test('copyBudgetsToNewCycle copies previous cycle budget to new cycle', () async {
      final fakeBudgetRepo = FakeBudgetRepo();
      final fakeCatRepo = FakeCategoryRepo();
      final fakeTxRepo = FakeTransactionRepo();
      final fakeCycleRepo = FakeCycleRepo();

      fakeBudgetRepo.storage = [
        const Budget(
          id: 'b1',
          categoryId: 'exp_food',
          year: 2026,
          month: 11,
          amount: 5000,
          cycleId: 'cycle_1',
        ),
      ];

      final budgetVm = BudgetViewModel(
        budgetRepository: fakeBudgetRepo,
        categoryRepository: fakeCatRepo,
        transactionRepository: fakeTxRepo,
        budgetCycleRepository: fakeCycleRepo,
      );

      await budgetVm.init();

      // Copy to new cycle in the same year and month
      await budgetVm.copyBudgetsToNewCycle(
        previousCycleId: 'cycle_1',
        newCycleId: 'cycle_2',
        toYear: 2026,
        toMonth: 11,
      );

      expect(budgetVm.budgets.length, 2);
      final newBudget = budgetVm.budgets.firstWhere((b) => b.cycleId == 'cycle_2');
      expect(newBudget.amount, 5000);
      expect(newBudget.categoryId, 'exp_food');
    });
  });
}
