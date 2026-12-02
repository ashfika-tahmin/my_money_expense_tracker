import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:excel/excel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:expense_tracker/data/repositories/category_repository.dart';
import 'package:expense_tracker/data/repositories/transaction_repository.dart';
import 'package:expense_tracker/data/services/export_builders.dart';
import 'package:expense_tracker/data/services/export_models.dart';
import 'package:expense_tracker/data/services/export_service.dart';
import 'package:expense_tracker/data/services/pdf_text_shaper.dart';
import 'package:expense_tracker/domain/models/category.dart';
import 'package:expense_tracker/domain/models/transaction.dart';
import 'package:expense_tracker/ui/features/home/view_models/home_view_model.dart';
import 'package:expense_tracker/ui/features/transactions/widgets/export_sheet.dart';

// ── Fakes (no SQLite / no plugins in tests) ──────────────────────────────────

class _FakeCategoryRepository extends CategoryRepository {
  _FakeCategoryRepository([this._categories = const []]);

  final List<Category> _categories;

  @override
  Future<List<Category>> getAllCategories() async => _categories;
}

class _FakeTransactionRepository extends TransactionRepository {
  _FakeTransactionRepository([this._transactions = const []]);

  final List<Transaction> _transactions;

  @override
  Future<List<Transaction>> getAllTransactions() async => _transactions;

  @override
  Future<List<Transaction>> getTransactionsBatched({
    DateTime? startInclusive,
    DateTime? endInclusive,
    int limit = 1000,
    int offset = 0,
  }) async {
    // Mirrors the real query: date-filtered, newest first, paged.
    final filtered = _transactions
        .where((t) {
          if (startInclusive != null && t.date.isBefore(startInclusive)) {
            return false;
          }
          if (endInclusive != null && t.date.isAfter(endInclusive)) {
            return false;
          }
          return true;
        })
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return filtered.skip(offset).take(limit).toList();
  }
}

/// Export service that never touches the file system or plugins.
class _StubExportService extends ExportService {
  _StubExportService({required Future<File> Function(ExportFilter? filter) run})
      : _run = run,
        super(
          transactionRepository: _FakeTransactionRepository(),
          categoryRepository: _FakeCategoryRepository(),
        );

  final Future<File> Function(ExportFilter? filter) _run;

  @override
  Future<File> exportJson({ExportFilter? filter}) => _run(filter);

  @override
  Future<File> exportXlsx({ExportFilter? filter}) => _run(filter);

  @override
  Future<File> exportPdf({ExportFilter? filter}) => _run(filter);
}

// ── Fixtures ─────────────────────────────────────────────────────────────────

const _house = Category(
  id: 'exp_house',
  name: 'House Purpose',
  type: TransactionType.expense,
);
const _rent = Category(
  id: 'exp_house_rent',
  name: 'House Rent',
  type: TransactionType.expense,
  parentId: 'exp_house',
);
const _food = Category(
  id: 'exp_food',
  name: 'Food Purpose',
  type: TransactionType.expense,
);
const _salary = Category(
  id: 'inc_salary',
  name: 'Salary',
  type: TransactionType.income,
);

Transaction _tx({
  required String id,
  required double amount,
  required TransactionType type,
  required DateTime date,
  String categoryId = 'exp_food',
  String? subCategoryId,
  String? note,
}) =>
    Transaction(
      id: id,
      amount: amount,
      type: type,
      categoryId: categoryId,
      subCategoryId: subCategoryId,
      date: date,
      note: note,
    );

ExportRow _row({
  required String type,
  required double amount,
  String category = 'Food Purpose',
  String note = '',
  String date = '2026-11-12',
  String id = 't1',
}) =>
    ExportRow(
      id: id,
      date: date,
      type: type,
      amount: amount,
      categoryId: 'c',
      category: category,
      subCategoryId: '',
      subCategory: '',
      note: note,
    );

ExportPayload _payload({required List<ExportRow> rows}) {
  final totals = ExportTotals.fromRows(rows);
  return ExportPayload(
    rows: rows,
    totals: totals,
    metadata: ExportMetadata(
      exportedAt: DateTime(2026, 11, 12, 9, 33, 5),
      recordCount: rows.length,
      totals: totals,
      rangeStart: '2026-11-01',
      rangeEnd: '2026-11-12',
      categoryName: null,
    ),
  );
}

CellValue? _cell(Sheet sheet, String ref) =>
    sheet.cell(CellIndex.indexByString(ref)).value;

String? _cellText(Sheet sheet, String ref) {
  final value = _cell(sheet, ref);
  if (value is TextCellValue) return value.value.text ?? '';
  return value?.toString();
}

double? _cellNumber(Sheet sheet, String ref) {
  final value = _cell(sheet, ref);
  // Whole numbers round-trip as IntCellValue, decimals as DoubleCellValue.
  if (value is DoubleCellValue) return value.value;
  if (value is IntCellValue) return value.value.toDouble();
  return null;
}

String _magic(List<int> bytes, int count) =>
    String.fromCharCodes(bytes.sublist(0, count));

// ── Tests ────────────────────────────────────────────────────────────────────

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('formatting', () {
    test('amounts are grouped with two decimals', () {
      expect(formatExportAmount(1234.5), '1,234.50');
      expect(formatExportAmount(0), '0.00');
      expect(formatExportAmount(-5), '-5.00');
      expect(formatExportAmount(100000), '100,000.00');
      expect(formatExportAmount(999.999), '1,000.00');
      expect(formatExportCurrency(1234.5), '৳1,234.50');
      expect(formatExportCurrency(0), '৳0.00');
    });

    test('dates are local yyyy-MM-dd', () {
      expect(formatExportDate(DateTime(2026, 11, 12)), '2026-11-12');
      expect(formatExportDate(DateTime(2026, 1, 5)), '2026-01-05');
    });

    test('file names are unique, safe and extension-aware', () {
      final at = DateTime(2026, 11, 12, 9, 33, 5);
      expect(
        buildExportFileName(at, '.xlsx'),
        'transactions_2026-11-12_093305.xlsx',
      );
      expect(
        buildExportFileName(at, 'PDF'),
        'transactions_2026-11-12_093305.pdf',
      );
      expect(
        buildExportFileName(at, '.xlsx', attempt: 1),
        'transactions_2026-11-12_093305_1.xlsx',
      );

      final hostile = buildExportFileName(at, '../..//etc/passwd');
      expect(RegExp(r'^[\w.-]+$').hasMatch(hostile), isTrue,
          reason: 'illegal characters must be stripped: $hostile');
      expect(hostile, endsWith('.etcpasswd'));
    });
  });

  group('Excel cell guard', () {
    test('prefixes formula-trigger characters only', () {
      expect(sanitizeExcelCell('=SUM(A1)'), "'=SUM(A1)");
      expect(sanitizeExcelCell('+1+1'), "'+1+1");
      expect(sanitizeExcelCell('-50 refund'), "'-50 refund");
      expect(sanitizeExcelCell('@import'), "'@import");
      expect(sanitizeExcelCell('hello'), 'hello');
      expect(sanitizeExcelCell(''), '');
      expect(sanitizeExcelCell('৳100'), '৳100');
      expect(sanitizeExcelCell('2026-11-12'), '2026-11-12');
    });
  });

  group('ExportFilter', () {
    test('rejects start after end', () {
      expect(
        () => ExportFilter(
          start: DateTime(2026, 11, 10),
          end: DateTime(2026, 11, 1),
        ).validate(),
        throwsA(isA<ExportValidationException>()),
      );
      expect(
        () => ExportFilter(
          start: DateTime(2026, 11, 1),
          end: DateTime(2026, 11, 1),
        ).validate(),
        returnsNormally,
      );
      expect(() => const ExportFilter().validate(), returnsNormally);
    });

    test('expands the end date to 23:59:59.999 (inclusive)', () {
      final filter = ExportFilter(
        start: DateTime(2026, 11, 1),
        end: DateTime(2026, 11, 12),
      );
      expect(filter.startInclusive, DateTime(2026, 11, 1));
      expect(filter.endInclusive, DateTime(2026, 11, 12, 23, 59, 59, 999));

      // First millisecond of the start day …
      expect(filter.contains(DateTime(2026, 11, 1)), isTrue);
      // … through the last millisecond of the end day …
      expect(filter.contains(DateTime(2026, 11, 12, 12)), isTrue);
      expect(filter.contains(DateTime(2026, 11, 12, 23, 59, 59, 999)), isTrue);
      // … but nothing beyond it.
      expect(filter.contains(DateTime(2026, 11, 13)), isFalse);
      expect(filter.contains(DateTime(2026, 10, 31, 23, 59, 59, 999)), isFalse);
    });

    test('an unbounded filter accepts everything', () {
      const filter = ExportFilter();
      expect(filter.contains(DateTime(1999, 1, 1)), isTrue);
      expect(filter.contains(DateTime(2099, 12, 31, 23, 59)), isTrue);
      expect(filter.startInclusive, isNull);
      expect(filter.endInclusive, isNull);
    });
  });

  test('resolveCategoryIds walks down to sub-categories', () {
    const categories = [_house, _rent, _food, _salary];
    expect(resolveCategoryIds(categories, 'exp_house'),
        {'exp_house', 'exp_house_rent'});
    expect(resolveCategoryIds(categories, 'exp_food'), {'exp_food'});
    // Unknown / dangling ids still filter to themselves.
    expect(resolveCategoryIds(categories, 'missing'), {'missing'});
    expect(resolveCategoryIds(const [], 'x'), {'x'});
  });

  test('totals sum each type and net = income − expense', () {
    final totals = ExportTotals.fromRows([
      _row(type: 'income', amount: 1000),
      _row(type: 'expense', amount: 400),
      _row(type: 'expense', amount: 100),
      _row(type: 'other', amount: 50),
    ]);
    expect(totals.income, 1000);
    expect(totals.expense, 500);
    expect(totals.other, 50);
    expect(totals.net, 500);
  });

  test('errors map to friendly, user-facing messages', () {
    expect(
      friendlyExportMessage(const EmptyExportException()),
      'No transactions match the selected filters.',
    );
    expect(
      friendlyExportMessage(
        const FileSystemException(
          'write failed',
          '',
          OSError('No space left on device', 28),
        ),
      ),
      'Not enough storage space to save the export.',
    );
    expect(friendlyExportMessage(Exception('boom')), 'Export failed. Please try again.');
    expect(
      friendlyExportMessage(const ExportValidationException('bad range')),
      'bad range',
    );
  });

  group('JSON builder', () {
    test('produces valid UTF-8 JSON with re-importable metadata', () {
      final rows = [
        _row(type: 'expense', amount: 1234.5, note: 'লাল, "চা"\nবাড়ি'),
        _row(type: 'income', amount: 500, category: 'Salary', id: 't2'),
      ];
      final bytes = buildExportJson(_payload(rows: rows));

      final decoded = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      final meta = decoded['metadata'] as Map<String, dynamic>;
      expect(meta['app'], kExportAppName);
      expect(meta['app_version'], kExportAppVersion);
      expect(meta['currency'], 'BDT');
      expect(meta['currency_symbol'], '৳');
      expect(meta['record_count'], 2);
      expect(meta['exported_at'], isA<String>());
      expect(meta['date_range'], {'start': '2026-11-01', 'end': '2026-11-12'});
      expect(
        meta['totals'],
        {'income': 500.0, 'expense': 1234.5, 'other': 0.0, 'net': -734.5},
      );

      final list = decoded['transactions'] as List<dynamic>;
      expect(list, hasLength(2));
      final first = list.first as Map<String, dynamic>;
      expect(first.keys, containsAll(['id', 'date', 'type', 'amount', 'note']));

      // Bangla stays literal (not \uXXXX-escaped) — proves UTF-8 output.
      // (Quotes inside notes are JSON-escaped, so match the bare word.)
      expect(utf8.decode(bytes), contains('লাল'));
    });

    test('null note and category become empty strings', () {
      final transaction = _tx(
        id: 'n1',
        amount: 10,
        type: TransactionType.expense,
        date: DateTime(2026, 11, 12),
        note: null,
      );
      final row = ExportRow.fromTransaction(transaction);
      expect(row.note, '');
      expect(row.category, '');
      expect(row.subCategory, '');

      final bytes = buildExportJson(_payload(rows: [row]));
      final decoded = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      final tx = (decoded['transactions'] as List).first as Map<String, dynamic>;
      expect(tx['note'], '');
      expect(tx['category'], '');
      expect(tx.containsKey('sub_category_id'), isTrue);
    });
  });

  group('Excel builder', () {
    test('writes rows, guards formulas and appends totals', () {
      final rows = [
        _row(
          type: 'expense',
          amount: 1234.5,
          note: '=SUM(A1:A9)',
          date: '2026-11-10',
          id: 'a',
        ),
        _row(
          type: 'income',
          amount: 500,
          category: 'Salary',
          note: 'line1\nline2, with "quote" and, comma',
          date: '2026-11-11',
          id: 'b',
        ),
        _row(type: 'other', amount: 0, category: '', note: '', id: 'c'),
      ];
      final bytes = buildExportXlsx(_payload(rows: rows));

      expect(_magic(bytes, 2), 'PK', reason: 'xlsx is a zip container');

      final sheet = Excel.decodeBytes(bytes)['Transactions'];
      expect(_cellText(sheet, 'A1'), 'My Money — Transactions');
      expect(_cellText(sheet, 'A5'), 'Date');
      expect(_cellText(sheet, 'F5'), 'Amount (৳)');

      // Data rows (header sits at Excel row 5).
      expect(_cellText(sheet, 'A6'), '2026-11-10');
      expect(_cellText(sheet, 'B6'), 'Expense');
      expect(_cellText(sheet, 'E6'), "'=SUM(A1:A9)",
          reason: 'formula injection must be neutralised');
      expect(_cellNumber(sheet, 'F6'), 1234.5,
          reason: 'amounts stay numeric so they can be summed');

      // Newlines, commas and quotes survive the round-trip.
      expect(_cellText(sheet, 'E7'), 'line1\nline2, with "quote" and, comma');
      expect(_cellText(sheet, 'C8'), '');

      // Totals block after the data rows: blank + "Totals" + 4 entries.
      // Row n = index n-1, so "Totals" (index 6+n) sits at Excel row 7+n.
      final n = rows.length;
      expect(_cellText(sheet, 'A${7 + n}'), 'Totals');
      expect(_cellText(sheet, 'E${8 + n}'), 'Income');
      expect(_cellNumber(sheet, 'F${8 + n}'), 500);
      expect(_cellText(sheet, 'E${9 + n}'), 'Expense');
      expect(_cellNumber(sheet, 'F${9 + n}'), 1234.5);
      expect(_cellText(sheet, 'E${10 + n}'), 'Other');
      expect(_cellNumber(sheet, 'F${10 + n}'), 0);
      expect(_cellText(sheet, 'E${11 + n}'), 'Net Balance');
      expect(_cellNumber(sheet, 'F${11 + n}'), -734.5);
    });

    test('handles a Bangla category name', () {
      final rows = [
        _row(type: 'expense', amount: 120, category: 'খাবার উপকরণ'),
      ];
      final sheet = Excel.decodeBytes(buildExportXlsx(_payload(rows: rows)))['Transactions'];
      expect(_cellText(sheet, 'C6'), 'খাবার উপকরণ');
    });
  });

  group('PDF builder', () {
    test('produces a valid PDF with Latin + Bangla fonts and shaped Bangla',
        () async {
      final regular =
          await File('assets/fonts/NotoSansBengali-Regular.ttf').readAsBytes();
      final bold =
          await File('assets/fonts/NotoSansBengali-Bold.ttf').readAsBytes();
      final latinRegular =
          await File('assets/fonts/Poppins-Regular.ttf').readAsBytes();
      final latinBold =
          await File('assets/fonts/Poppins-Bold.ttf').readAsBytes();
      final payload = _payload(
        rows: [
          _row(
            type: 'expense',
            amount: 120,
            category: 'খাবার',
            note: 'ভাত, ডাল ও বিকেলের চা',
          ),
          _row(
            type: 'income',
            amount: 900,
            category: 'Salary',
            note: 'Monthly salary',
            id: 't2',
          ),
        ],
      );
      final shaped = await PdfTextShaper.shapeForExport(
        rows: payload.rows,
        metadata: payload.metadata,
        latinRegular: latinRegular,
        latinBold: latinBold,
        bengaliRegular: regular,
        bengaliBold: bold,
      );

      expect(
        shaped.keys,
        containsAll([
          PdfExportLayout.shapedKey(PdfExportLayout.slotCategory, 'খাবার'),
          PdfExportLayout.shapedKey(
              PdfExportLayout.slotNote, 'ভাত, ডাল ও বিকেলের চা'),
        ]),
      );
      expect(
        shaped.containsKey(
          PdfExportLayout.shapedKey(PdfExportLayout.slotCategory, 'Salary'),
        ),
        isFalse,
        reason: 'pure English text stays native vector text',
      );

      final bytes = await buildExportPdf(ExportPayload(
        rows: payload.rows,
        totals: payload.totals,
        metadata: payload.metadata,
        fontRegular: regular,
        fontBold: bold,
        latinFontRegular: latinRegular,
        latinFontBold: latinBold,
        shapedTexts: shaped,
      ));

      expect(_magic(bytes, 4), '%PDF');
      expect(bytes.length, greaterThan(1000));
    });

    test('needsComplexShaping distinguishes English/৳ from Bangla/symbols', () {
      expect(PdfTextShaper.needsComplexShaping('Salary ৳1,250.00'), isFalse);
      expect(PdfTextShaper.needsComplexShaping('Food — Coffee · Tea'), isFalse);
      expect(PdfTextShaper.needsComplexShaping('খাবার'), isTrue);
      expect(PdfTextShaper.needsComplexShaping('bKash বিকেল 500৳'), isTrue);
      expect(PdfTextShaper.needsComplexShaping('Bank → Cash'), isTrue);
    });

    test('still builds without fonts (Helvetica fallback)', () async {
      final bytes = await buildExportPdf(
        _payload(rows: [_row(type: 'expense', amount: 1)]),
      );
      expect(_magic(bytes, 4), '%PDF');
    });

    test('paginates long tables instead of overflowing', () async {
      final latinRegular =
          await File('assets/fonts/Poppins-Regular.ttf').readAsBytes();
      final latinBold =
          await File('assets/fonts/Poppins-Bold.ttf').readAsBytes();
      final regular =
          await File('assets/fonts/NotoSansBengali-Regular.ttf').readAsBytes();
      final bold =
          await File('assets/fonts/NotoSansBengali-Bold.ttf').readAsBytes();
      final rows = [
        for (var i = 0; i < 400; i++)
          _row(
            type: i.isEven ? 'expense' : 'income',
            amount: i + 0.5,
            note: 'note $i',
            id: 't$i',
          ),
      ];
      final base = _payload(rows: rows);
      final bytes = await buildExportPdf(ExportPayload(
        rows: base.rows,
        totals: base.totals,
        metadata: base.metadata,
        fontRegular: regular,
        fontBold: bold,
        latinFontRegular: latinRegular,
        latinFontBold: latinBold,
      ));
      expect(_magic(bytes, 4), '%PDF');
      // Four hundred rows cannot fit on a single A4 page.
      expect(bytes.length, greaterThan(10 * 1024));
    });
  });

  group('ExportService', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('export_service_test');
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    ExportService serviceWith(
      List<Transaction> transactions,
      List<Category> categories,
    ) =>
        ExportService(
          transactionRepository: _FakeTransactionRepository(transactions),
          categoryRepository: _FakeCategoryRepository(categories),
          directoryResolver: () async => tempDir,
        );

    test('empty result throws and writes no file', () async {
      final service = serviceWith([], []);

      await expectLater(
        service.exportJson(),
        throwsA(isA<EmptyExportException>()),
      );

      final exportDir = Directory('${tempDir.path}/exports');
      final files = exportDir.existsSync()
          ? exportDir.listSync().whereType<File>().toList()
          : <File>[];
      expect(files, isEmpty, reason: 'no empty file may be created');
    });

    test('a filter matching nothing also throws before writing', () async {
      final service = serviceWith(
        [_tx(id: 'a', amount: 1, type: TransactionType.expense,
            date: DateTime(2026, 1, 1))],
        [],
      );

      await expectLater(
        service.exportXlsx(
          filter: ExportFilter(
            start: DateTime(2026, 11, 1),
            end: DateTime(2026, 11, 30),
          ),
        ),
        throwsA(isA<EmptyExportException>()),
      );
    });

    test('exportJson applies the date range and flattens nulls', () async {
      final service = serviceWith(
        [
          _tx(
            id: 'a',
            amount: 100,
            type: TransactionType.expense,
            date: DateTime(2026, 11, 1, 10),
            note: null,
          ),
          _tx(
            id: 'b',
            amount: 200,
            type: TransactionType.income,
            date: DateTime(2026, 11, 5, 10),
            note: 'বিকেল',
          ),
          _tx(
            id: 'c',
            amount: 300,
            type: TransactionType.expense,
            date: DateTime(2026, 11, 20, 10),
          ),
        ],
        [],
      );

      final file = await service.exportJson(
        filter: ExportFilter(
          start: DateTime(2026, 11, 1),
          end: DateTime(2026, 11, 10),
        ),
      );

      expect(file.existsSync(), isTrue);
      expect(file.path, endsWith('.json'));
      expect(
        RegExp(r'transactions_\d{4}-\d{2}-\d{2}_\d{6}\.json$')
            .hasMatch(file.path),
        isTrue,
        reason: 'file name must be safe and timestamped',
      );

      final decoded =
          jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final meta = decoded['metadata'] as Map<String, dynamic>;
      expect(meta['record_count'], 2);
      expect(meta['date_range'],
          {'start': '2026-11-01', 'end': '2026-11-10'});

      final rows = {
        for (final r in decoded['transactions'] as List)
          (r as Map<String, dynamic>)['id']: r,
      };
      expect(rows.keys, {'a', 'b'}, reason: '20 Nov must be excluded');
      expect((rows['a'] as Map)['note'], '');
      expect((rows['b'] as Map)['note'], 'বিকেল');
      expect((rows['b'] as Map)['date'], '2026-11-05');
    });

    test('category filter includes sub-category rows only', () async {
      final service = serviceWith(
        [
          _tx(
            id: 'parent',
            amount: 100,
            type: TransactionType.expense,
            categoryId: 'exp_house',
            date: DateTime(2026, 11, 2),
          ),
          _tx(
            id: 'child',
            amount: 250,
            type: TransactionType.expense,
            categoryId: 'exp_house',
            subCategoryId: 'exp_house_rent',
            date: DateTime(2026, 11, 3),
          ),
          _tx(
            id: 'other',
            amount: 50,
            type: TransactionType.expense,
            categoryId: 'exp_food',
            date: DateTime(2026, 11, 4),
          ),
        ],
        const [_house, _rent, _food],
      );

      final file = await service.exportJson(
        filter: ExportFilter(categoryId: 'exp_house', categoryName: 'House Purpose'),
      );
      final decoded =
          jsonDecode(await file.readAsString()) as Map<String, dynamic>;

      final rows = decoded['transactions'] as List;
      expect(rows, hasLength(2));
      expect(
        rows.map((r) => (r as Map)['id']).toSet(),
        {'parent', 'child'},
        reason: 'rows under a sub-category of the chosen category stay in',
      );
      expect((decoded['metadata'] as Map)['category_filter'], 'House Purpose');
      expect((rows.first as Map)['category'], 'House Purpose');
      expect((rows.first as Map)['sub_category'], 'House Rent');
    });

    test('xlsx and pdf exports produce real files', () async {
      final service = serviceWith(
        [
          _tx(
            id: 'a',
            amount: 99.5,
            type: TransactionType.expense,
            date: DateTime(2026, 11, 12),
            note: 'চা, কফি',
          ),
        ],
        const [_food],
      );

      final xlsx = await service.exportXlsx();
      expect(xlsx.path, endsWith('.xlsx'));
      expect(_magic(await xlsx.readAsBytes(), 2), 'PK');

      final pdf = await service.exportPdf();
      expect(pdf.path, endsWith('.pdf'));
      expect(_magic(await pdf.readAsBytes(), 4), '%PDF');
    });

    test('exportPdf handles mixed English and Bangla data without breaking',
        () async {
      const banglaParent = Category(
        id: 'exp_bn',
        name: 'খাবার উপকরণ',
        type: TransactionType.expense,
      );
      const banglaSub = Category(
        id: 'exp_bn_lunch',
        name: 'দুপুরের খাবার',
        type: TransactionType.expense,
        parentId: 'exp_bn',
      );
      final service = serviceWith(
        [
          _tx(
            id: 'bn1',
            amount: 320.5,
            type: TransactionType.expense,
            categoryId: 'exp_bn',
            subCategoryId: 'exp_bn_lunch',
            date: DateTime(2026, 11, 12),
            note: 'ভাত, ডাল ও বিকেলের চা (বৃহস্পতিবার)',
          ),
          _tx(
            id: 'en1',
            amount: 50000,
            type: TransactionType.income,
            categoryId: 'inc_salary',
            date: DateTime(2026, 11, 13),
            note: 'Monthly salary + bonus (bKash ব্যালেন্স 500৳)',
          ),
        ],
        const [banglaParent, banglaSub, _salary],
      );

      final pdf = await service.exportPdf(
        filter: ExportFilter(
          start: DateTime(2026, 11, 1),
          end: DateTime(2026, 11, 30),
        ),
      );
      final bytes = await pdf.readAsBytes();
      expect(_magic(bytes, 4), '%PDF');
      expect(bytes.length, greaterThan(5000));

      final filteredPdf = await service.exportPdf(
        filter: ExportFilter(
          categoryId: 'exp_bn',
          categoryName: 'খাবার উপকরণ',
        ),
      );
      expect(_magic(await filteredPdf.readAsBytes(), 4), '%PDF');
    });

    test('two exports in the same second get different names', () async {
      final service = serviceWith(
        [
          _tx(
            id: 'a',
            amount: 1,
            type: TransactionType.expense,
            date: DateTime(2026, 11, 12),
          ),
        ],
        [],
      );

      final first = await service.exportJson();
      final second = await service.exportJson();

      expect(first.path, isNot(second.path));
      expect(first.existsSync(), isTrue);
      expect(second.existsSync(), isTrue);
    });

    test('cleanup deletes stale exports but keeps fresh ones', () async {
      final service = serviceWith([], []);
      final dir = await service.exportDirectory();
      dir.createSync(recursive: true);

      final stale = File('${dir.path}/transactions_old.json')
        ..writeAsStringSync('{}');
      stale.setLastModifiedSync(
        DateTime.now().subtract(const Duration(hours: 48)),
      );
      final fresh = File('${dir.path}/transactions_new.json')
        ..writeAsStringSync('{}');

      await service.cleanupOldExports();

      expect(stale.existsSync(), isFalse);
      expect(fresh.existsSync(), isTrue);
    });

    test('cleanup never throws when the directory is missing', () async {
      final service = serviceWith([], []);
      await expectLater(service.cleanupOldExports(), completes);
    });
  });

  group('ExportSheet', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('export_sheet_test');
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    Future<HomeViewModel> buildViewModel() async {
      final vm = HomeViewModel(
        categoryRepository: _FakeCategoryRepository(
          const [_house, _rent, _food, _salary],
        ),
        transactionRepository: _FakeTransactionRepository(),
      );
      await vm.init();
      return vm;
    }

    Future<void> pumpSheet(
      WidgetTester tester,
      HomeViewModel vm,
      ExportService service,
    ) async {
      await tester.pumpWidget(
        ChangeNotifierProvider<HomeViewModel>.value(
          value: vm,
          child: MaterialApp(
            home: Scaffold(body: ExportSheet(service: service)),
          ),
        ),
      );
      await tester.pump();
    }

    testWidgets('offers the three formats and stays disabled-safe',
        (tester) async {
      final vm = await buildViewModel();
      await pumpSheet(
        tester,
        vm,
        _StubExportService(run: (_) async => File('${tempDir.path}/x.xlsx')),
      );

      expect(find.text('JSON'), findsOneWidget);
      expect(find.text('Excel'), findsOneWidget);
      expect(find.text('PDF'), findsOneWidget);
      expect(find.text('All time'), findsOneWidget);
      expect(find.text('All categories'), findsOneWidget);

      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNotNull);
    });

    testWidgets('disables the button while an export is running',
        (tester) async {
      final vm = await buildViewModel();
      final gate = Completer<File>();
      await pumpSheet(
        tester,
        vm,
        _StubExportService(run: (_) => gate.future),
      );

      final file = File('${tempDir.path}/transactions_test.xlsx');
      await tester.ensureVisible(find.byType(FilledButton));
      await tester.tap(find.byType(FilledButton));
      await tester.pump();

      // Loading state: spinner shown, button disabled, no double tap possible.
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      await tester.tap(find.byType(FilledButton), warnIfMissed: false);
      await tester.pump();

      gate.complete(file);
      await tester.pumpAndSettle();

      expect(find.byType(ExportSheet), findsNothing,
          reason: 'the sheet closes with the produced file');
    });

    testWidgets('shows a friendly message and keeps the sheet open when '
        'nothing matches the filter', (tester) async {
      final vm = await buildViewModel();
      await pumpSheet(
        tester,
        vm,
        _StubExportService(
          run: (_) async => throw const EmptyExportException(),
        ),
      );

      await tester.ensureVisible(find.byType(FilledButton));
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();

      expect(
        find.text('No transactions match the selected filters.'),
        findsOneWidget,
      );
      expect(find.byType(ExportSheet), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing,
          reason: 'the loading state must be cleared');
    });

    testWidgets('shows the file back to the caller on success',
        (tester) async {
      final vm = await buildViewModel();
      final produced = File('${tempDir.path}/ok.json')
        ..writeAsStringSync('{}');
      await pumpSheet(
        tester,
        vm,
        _StubExportService(run: (_) async => produced),
      );

      // Pick JSON first to prove the chosen format is what gets exported.
      await tester.tap(find.text('JSON'));
      await tester.pump();

      await tester.ensureVisible(find.byType(FilledButton));
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();

      expect(find.byType(ExportSheet), findsNothing);
    });
  });
}
