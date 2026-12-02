import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:expense_tracker/data/repositories/budget_repository.dart';
import 'package:expense_tracker/data/repositories/category_repository.dart';
import 'package:expense_tracker/data/repositories/transaction_repository.dart';
import 'package:expense_tracker/data/services/profile_settings_service.dart';
import 'package:expense_tracker/domain/models/budget.dart';
import 'package:expense_tracker/domain/models/category.dart';
import 'package:expense_tracker/domain/models/transaction.dart';
import 'package:expense_tracker/ui/core/shell/app_shell.dart';
import 'package:expense_tracker/ui/core/widgets/glass_bottom_bar.dart';
import 'package:expense_tracker/ui/features/budgets/view_models/budget_view_model.dart';
import 'package:expense_tracker/ui/features/categories/views/categories_view.dart';
import 'package:expense_tracker/ui/features/home/view_models/home_view_model.dart';

/// Canonical 1x1 transparent PNG so the Home avatar resolves from a local
/// file instead of the network (flutter_test blocks HTTP with a 400).
final Uint8List _transparentPng = Uint8List.fromList(<int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, //
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52, //
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, //
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, //
  0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41, //
  0x54, 0x78, 0x9C, 0x62, 0x00, 0x01, 0x00, 0x00, //
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, //
  0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, //
  0x42, 0x60, 0x82,
]);

// ── Fakes (no SQLite in widget tests) ────────────────────────────────────────

class _FakeBudgetRepository extends BudgetRepository {
  @override
  Future<List<Budget>> getAllBudgets() async => const [];
}

class _FakeCategoryRepository extends CategoryRepository {
  @override
  Future<List<Category>> getAllCategories() async {
    return [
      Category(
        id: 'exp_house',
        name: 'House Purpose',
        type: TransactionType.expense,
        iconCodePoint: 0xe0f7,
        colorValue: 0xFFEF5350,
      ),
      Category(
        id: 'exp_office',
        name: 'Office Purpose',
        type: TransactionType.expense,
        iconCodePoint: 0xe2a3,
        colorValue: 0xFF42A5F5,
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
}

class _FakeTransactionRepository extends TransactionRepository {
  @override
  Future<List<Transaction>> getAllTransactions() async {
    final now = DateTime.now();
    return [
      Transaction(
        id: 'tx_1',
        amount: 1200,
        type: TransactionType.expense,
        categoryId: 'exp_house',
        date: DateTime(now.year, now.month, 5),
        note: 'Grocery',
      ),
      Transaction(
        id: 'tx_2',
        amount: 5000,
        type: TransactionType.income,
        categoryId: 'inc_salary',
        date: DateTime(now.year, now.month, 1),
        note: 'Salary',
      ),
    ];
  }

  @override
  Future<List<Transaction>> getTransactionsByType(TransactionType type) async {
    final all = await getAllTransactions();
    return all.where((t) => t.type == type).toList();
  }
}

// ── Helpers ──────────────────────────────────────────────────────────────────

Future<void> _pumpShell(WidgetTester tester) async {
  final categoryRepo = _FakeCategoryRepository();
  final transactionRepo = _FakeTransactionRepository();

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
            budgetRepository: _FakeBudgetRepository(),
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
}

Finder _barLabel(String label) => find.descendant(
      of: find.byType(GlassBottomBar),
      matching: find.text(label),
    );

Finder _barIcon(IconData icon) => find.descendant(
      of: find.byType(GlassBottomBar),
      matching: find.byIcon(icon),
    );

Finder get _stack => find.byType(IndexedStack);

Finder get _contentOpacity => find.ancestor(
      of: find.byType(IndexedStack),
      matching: find.byType(Opacity),
    );

// ── Tests ────────────────────────────────────────────────────────────────────

void main() {
  setUpAll(() async {
    // Local avatar file: keeps the Home header off the network (flutter_test
    // answers HTTP with 400, which would fail every test that builds it).
    final dir = await Directory.systemTemp.createTemp('app_shell_test');
    final avatar = File('${dir.path}/avatar.png');
    await avatar.writeAsBytes(_transparentPng);
    SharedPreferences.setMockInitialValues({'profile_image_path': avatar.path});
    await ProfileSettingsService.instance.init();
    // The shell tests exercise navigation, not the app-root lock overlay.
    ProfileSettingsService.instance.biometricsEnabled = false;
  });

  setUp(() {
    // Reply to platform messages (haptics, system chrome) so nothing hangs.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async => null);
  });

  group('Glass bottom bar', () {
    testWidgets('renders a blurred floating capsule over the body',
        (tester) async {
      await _pumpShell(tester);

      expect(find.byType(GlassBottomBar), findsOneWidget);
      // The bar blurs the page behind it; the Home "Add" button blurs too.
      expect(
        find.descendant(
          of: find.byType(GlassBottomBar),
          matching: find.byType(BackdropFilter),
        ),
        findsOneWidget,
      );

      // Content scrolls underneath the bar.
      final scaffold = tester.widget<Scaffold>(
        find.ancestor(
          of: find.byType(GlassBottomBar),
          matching: find.byType(Scaffold),
        ),
      );
      expect(scaffold.extendBody, isTrue);

      // All four destinations present, Home selected initially.
      for (final label in const [
        'Home',
        'Transactions',
        'Categories',
        'Insights',
      ]) {
        expect(_barLabel(label), findsOneWidget);
      }
      expect(_barIcon(Icons.home), findsOneWidget);
      expect(_barIcon(Icons.home_outlined), findsNothing);

      // Content fully opaque while idle.
      expect(tester.widget<Opacity>(_contentOpacity).opacity, 1.0);
    });

    testWidgets('switching tabs animates content and updates the lens',
        (tester) async {
      await _pumpShell(tester);

      await tester.tap(_barLabel('Transactions'));
      await tester.pump(); // transition frame 1
      await tester.pump(const Duration(milliseconds: 80)); // mid slide-out

      // Still on the old page, mid fade.
      expect(tester.widget<IndexedStack>(_stack).index, 0);
      final midOpacity = tester.widget<Opacity>(_contentOpacity).opacity;
      expect(midOpacity, lessThan(1.0));
      expect(midOpacity, greaterThan(0.0));

      await tester.pumpAndSettle();

      // Landed on Transactions with the lens/icon updated.
      expect(tester.widget<IndexedStack>(_stack).index, 1);
      expect(_barIcon(Icons.swap_horiz), findsOneWidget);
      expect(_barIcon(Icons.swap_horiz_outlined), findsNothing);
      expect(_barIcon(Icons.home), findsNothing);
      expect(_barIcon(Icons.home_outlined), findsOneWidget);
      expect(tester.widget<Opacity>(_contentOpacity).opacity, 1.0);
    });

    testWidgets('rapid tab taps settle on the last selected tab',
        (tester) async {
      await _pumpShell(tester);

      await tester.tap(_barLabel('Transactions'));
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tap(_barLabel('Insights')); // queued mid-transition
      await tester.pumpAndSettle();

      expect(tester.widget<IndexedStack>(_stack).index, 3);
      expect(_barIcon(Icons.bar_chart), findsOneWidget);
      expect(_barIcon(Icons.swap_horiz), findsNothing);
    });

    testWidgets('tab state survives leaving and returning to a tab',
        (tester) async {
      await _pumpShell(tester);

      Finder categoryTabBar() => find.descendant(
            of: find.byType(CategoriesView),
            matching: find.byType(TabBar),
          );

      // Open Categories and switch to its Income sub-tab.
      await tester.tap(_barLabel('Categories'));
      await tester.pumpAndSettle();
      expect(tester.widget<IndexedStack>(_stack).index, 2);

      await tester.tap(
        find.descendant(
          of: find.byType(CategoriesView),
          matching: find.text('Income'),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.widget<TabBar>(categoryTabBar()).controller!.index, 1);

      // Leave to Home, then come back — the sub-tab must be preserved.
      await tester.tap(_barLabel('Home'));
      await tester.pumpAndSettle();
      expect(tester.widget<IndexedStack>(_stack).index, 0);

      await tester.tap(_barLabel('Categories'));
      await tester.pumpAndSettle();
      expect(tester.widget<IndexedStack>(_stack).index, 2);
      expect(tester.widget<TabBar>(categoryTabBar()).controller!.index, 1);
    });
  });
}
