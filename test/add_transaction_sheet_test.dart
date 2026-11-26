import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:expense_tracker/data/repositories/category_repository.dart';
import 'package:expense_tracker/data/repositories/transaction_repository.dart';
import 'package:expense_tracker/domain/models/category.dart';
import 'package:expense_tracker/domain/models/transaction.dart';
import 'package:expense_tracker/ui/core/theme/app_theme.dart';
import 'package:expense_tracker/ui/core/widgets/add_transaction_sheet.dart';
import 'package:expense_tracker/ui/features/home/view_models/home_view_model.dart';

class _FakeCategoryRepository extends CategoryRepository {
  @override
  Future<List<Category>> getAllCategories() async => [
        Category(
          id: 'exp_house',
          name: 'House Purpose',
          type: TransactionType.expense,
        ),
      ];
}

class _FakeTransactionRepository extends TransactionRepository {
  @override
  Future<List<Transaction>> getAllTransactions() async => const [];
}

InputDecoration _decorationFor(WidgetTester tester, String hint) {
  return tester
      .widget<TextField>(
        find.byWidgetPredicate(
          (widget) =>
              widget is TextField && widget.decoration?.hintText == hint,
        ),
      )
      .decoration!;
}

void main() {
  Future<void> pumpSheet(WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<HomeViewModel>(
            create: (_) => HomeViewModel(
              categoryRepository: _FakeCategoryRepository(),
              transactionRepository: _FakeTransactionRepository(),
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.theme,
          home: const Scaffold(body: AddTransactionSheet()),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('amount and note fields render without any outline chrome',
      (tester) async {
    await pumpSheet(tester);

    for (final hint in ['Amount (৳)', 'Note (optional)']) {
      final decoration = _decorationFor(tester, hint);

      expect(decoration.border, InputBorder.none);
      expect(decoration.enabledBorder, InputBorder.none);
      expect(decoration.focusedBorder, InputBorder.none);
      expect(decoration.errorBorder, InputBorder.none);
      expect(decoration.focusedErrorBorder, InputBorder.none);
      expect(decoration.disabledBorder, InputBorder.none);
      expect(decoration.filled, isFalse);
      expect(decoration.contentPadding, EdgeInsets.zero);
    }
  });

  testWidgets('validation error is displayed without clipping', (tester) async {
    await pumpSheet(tester);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Add Transaction'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Enter amount'), findsOneWidget);

    // The cards grow to fit messages instead of clipping them.
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.constraints == const BoxConstraints(minHeight: 52),
      ),
      findsNWidgets(2),
    );
  });
}
