import 'dart:typed_data';

import '../../domain/models/category.dart';
import '../../domain/models/transaction.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Constants
// ─────────────────────────────────────────────────────────────────────────────

/// Currency used across the app (Bangladeshi Taka).
const String kExportCurrency = 'BDT';

/// Symbol shown next to amounts in exports.
const String kExportCurrencySymbol = '৳';

/// App name written into export metadata.
const String kExportAppName = 'My Money';

/// App version written into export metadata.
///
/// Kept in sync with `version:` in pubspec.yaml (no runtime package-info
/// dependency is needed just for an export header).
const String kExportAppVersion = '1.0.8+8';

// ─────────────────────────────────────────────────────────────────────────────
// Enums & DTOs (plain fields only → safely sendable across isolates)
// ─────────────────────────────────────────────────────────────────────────────

/// Supported export formats.
enum ExportFormat {
  json('JSON', '.json'),
  xlsx('Excel', '.xlsx'),
  pdf('PDF', '.pdf');

  const ExportFormat(this.label, this.extension);

  final String label;
  final String extension;
}

/// Optional narrowing of an export: date window + category.
///
/// Dates are plain local dates (time-of-day is ignored): [start] is expanded
/// to 00:00:00.000 and [end] to 23:59:59.999 so the whole end day is
/// inclusive.
class ExportFilter {
  const ExportFilter({this.start, this.end, this.categoryId, this.categoryName});

  /// First day to include (inclusive, local time). `null` → no lower bound.
  final DateTime? start;

  /// Last day to include (inclusive, local time). `null` → no upper bound.
  final DateTime? end;

  /// Category id to export; sub-categories of it are included too.
  final String? categoryId;

  /// Display name of [categoryId] (for metadata / UI messages).
  final String? categoryName;

  bool get hasDateRange => start != null || end != null;

  /// Throws [ExportValidationException] when the range is impossible.
  void validate() {
    final s = start;
    final e = end;
    if (s != null && e != null && s.isAfter(e)) {
      throw const ExportValidationException(
        'Start date must be on or before the end date.',
      );
    }
  }

  /// [start] normalised to the first millisecond of that local day.
  DateTime? get startInclusive {
    final s = start;
    return s == null ? null : DateTime(s.year, s.month, s.day);
  }

  /// [end] normalised to the last millisecond of that local day (23:59:59.999)
  /// so transactions made during the whole end day are kept.
  DateTime? get endInclusive {
    final e = end;
    return e == null ? null : DateTime(e.year, e.month, e.day, 23, 59, 59, 999);
  }

  /// Whether a local [date] falls inside this filter.
  bool contains(DateTime date) {
    final s = startInclusive;
    final e = endInclusive;
    if (s != null && date.isBefore(s)) return false;
    if (e != null && date.isAfter(e)) return false;
    return true;
  }
}

/// One flattened transaction row, ready to be written to any format.
///
/// Only primitive fields so instances can cross isolate boundaries.
class ExportRow {
  const ExportRow({
    required this.id,
    required this.date,
    required this.type,
    required this.amount,
    required this.categoryId,
    required this.category,
    required this.subCategoryId,
    required this.subCategory,
    required this.note,
  });

  factory ExportRow.fromTransaction(
    Transaction transaction, {
    String category = '',
    String subCategory = '',
  }) {
    return ExportRow(
      id: transaction.id,
      date: formatExportDate(transaction.date),
      type: transaction.type.name,
      amount: transaction.amount,
      categoryId: transaction.categoryId,
      category: category,
      subCategoryId: transaction.subCategoryId ?? '',
      subCategory: subCategory,
      // Never emit null: an empty string keeps every format consistent.
      note: transaction.note ?? '',
    );
  }

  final String id;

  /// `yyyy-MM-dd` in the device's local time zone.
  final String date;

  /// [TransactionType] name: `income` | `expense` | `other`.
  final String type;

  /// Amount in major units (৳) — the raw `REAL` column value.
  final double amount;

  final String categoryId;
  final String category;
  final String subCategoryId;
  final String subCategory;
  final String note;
}

/// Income / expense / other totals plus the net balance.
class ExportTotals {
  const ExportTotals({
    required this.income,
    required this.expense,
    required this.other,
    required this.net,
  });

  factory ExportTotals.fromRows(List<ExportRow> rows) {
    var income = 0.0;
    var expense = 0.0;
    var other = 0.0;
    for (final row in rows) {
      switch (row.type) {
        case 'income':
          income += row.amount;
        case 'expense':
          expense += row.amount;
        default:
          other += row.amount;
      }
    }
    return ExportTotals(
      income: income,
      expense: expense,
      other: other,
      // Matches HomeViewModel.balance: income − expense.
      net: income - expense,
    );
  }

  final double income;
  final double expense;
  final double other;
  final double net;
}

/// Header block written into every export (and into the JSON metadata).
class ExportMetadata {
  const ExportMetadata({
    required this.exportedAt,
    required this.recordCount,
    required this.totals,
    this.rangeStart,
    this.rangeEnd,
    this.categoryName,
  });

  final DateTime exportedAt;
  final int recordCount;
  final ExportTotals totals;

  /// `yyyy-MM-dd` bounds (null when unbounded).
  final String? rangeStart;
  final String? rangeEnd;

  /// Category filter name, null when exporting everything.
  final String? categoryName;

  Map<String, dynamic> toJson() => {
        'app': kExportAppName,
        'app_version': kExportAppVersion,
        'exported_at': exportedAt.toIso8601String(),
        'record_count': recordCount,
        'currency': kExportCurrency,
        'currency_symbol': kExportCurrencySymbol,
        'date_range': (rangeStart == null && rangeEnd == null)
            ? null
            : {'start': rangeStart, 'end': rangeEnd},
        'category_filter': categoryName,
        'totals': {
          'income': totals.income,
          'expense': totals.expense,
          'other': totals.other,
          'net': totals.net,
        },
      };
}

/// Pre-rendered raster of text containing complex script (e.g. Bangla) so
/// `package:pdf` embeds properly shaped conjuncts and vowel signs.
class PdfShapedText {
  const PdfShapedText({
    required this.pngBytes,
    required this.width,
    required this.height,
  });

  final Uint8List pngBytes;
  final double width;
  final double height;
}

/// Shared layout geometry for PDF table cells and pre-shaped text blocks.
abstract final class PdfExportLayout {
  static const double pageMargin = 36.0;
  static const double pageContentWidth = 523.0;
  static const double cellHorizontalPadding = 4.0;

  static const double dateColWidth = 66.0;
  static const double typeColWidth = 52.0;
  static const double categoryColWidth = 90.0;
  static const double subCategoryColWidth = 84.0;
  static const double amountColWidth = 78.0;
  static const double noteColWidth = pageContentWidth -
      (dateColWidth +
          typeColWidth +
          categoryColWidth +
          subCategoryColWidth +
          amountColWidth);

  static double cellContentWidth(double colWidth) =>
      colWidth - (cellHorizontalPadding * 2) - 1.0;

  static const String slotMetaRange = 'meta_range';
  static const String slotType = 'type';
  static const String slotCategory = 'category';
  static const String slotSubCategory = 'sub_category';
  static const String slotNote = 'note';

  static String shapedKey(String slot, String text) => '$slot\u0000$text';
}

/// Builds the PDF range/category metadata line (ASCII-safe `to` instead of `→`).
String formatPdfMetadataRange(ExportMetadata meta) =>
    'Range: ${meta.rangeStart ?? 'All time'}'
    '${meta.rangeEnd != null ? ' to ${meta.rangeEnd}' : ''} · '
    'Category: ${meta.categoryName ?? 'All categories'}';

/// Everything the isolate-side builders need to produce a file.
class ExportPayload {
  const ExportPayload({
    required this.rows,
    required this.totals,
    required this.metadata,
    this.fontRegular,
    this.fontBold,
    this.latinFontRegular,
    this.latinFontBold,
    this.shapedTexts = const {},
  });

  final List<ExportRow> rows;
  final ExportTotals totals;
  final ExportMetadata metadata;

  /// Noto Sans Bengali bytes for PDF output (covers Bangla + `৳`).
  final List<int>? fontRegular;
  final List<int>? fontBold;

  /// Poppins bytes for PDF Latin text (`A-Z`, `a-z`, punctuation, symbols).
  final List<int>? latinFontRegular;
  final List<int>? latinFontBold;

  /// Pre-shaped text images keyed by [PdfExportLayout.shapedKey].
  final Map<String, PdfShapedText> shapedTexts;
}

// ─────────────────────────────────────────────────────────────────────────────
// Exceptions (each carries a message that is safe to show to the user)
// ─────────────────────────────────────────────────────────────────────────────

/// Base class for export failures with a user-friendly message.
class ExportException implements Exception {
  const ExportException(this.message);

  final String message;

  @override
  String toString() => 'ExportException: $message';
}

/// The filter matched nothing — no file should be created.
class EmptyExportException extends ExportException {
  const EmptyExportException([
    super.message = 'No transactions match the selected filters.',
  ]);
}

/// The supplied filter itself is invalid (e.g. start after end).
class ExportValidationException extends ExportException {
  const ExportValidationException(super.message);
}

/// Translates a raw error into something worth showing in a SnackBar.
String friendlyExportMessage(Object error) {
  if (error is ExportException) return error.message;

  final text = error.toString().toLowerCase();
  if (text.contains('errno 28') ||
      text.contains('no space') ||
      text.contains('disk full') ||
      text.contains('space left')) {
    return 'Not enough storage space to save the export.';
  }
  if (text.contains('permission') || text.contains('denied')) {
    return 'Could not write the file. Please try again.';
  }
  if (text.contains('database') || text.contains('sqlite') || text.contains('sqflite')) {
    return 'Could not read your transactions. Please try again.';
  }
  return 'Export failed. Please try again.';
}

// ─────────────────────────────────────────────────────────────────────────────
// Pure helpers (unit-tested, isolate-safe)
// ─────────────────────────────────────────────────────────────────────────────

/// `2026-11-12` — formatted from a local [date], never ISO-with-time.
String formatExportDate(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

/// `093305` — used to stamp file names.
String formatExportTime(DateTime date) {
  final h = date.hour.toString().padLeft(2, '0');
  final m = date.minute.toString().padLeft(2, '0');
  final s = date.second.toString().padLeft(2, '0');
  return '$h$m$s';
}

/// Grouped decimal amount, always 2 places: `1,234.50`, `-5.00`.
///
/// The DB stores major units (৳) as `REAL`, so no minor-unit conversion is
/// applied here.
String formatExportAmount(double value, {int decimalPlaces = 2}) {
  final fixed = value.toStringAsFixed(decimalPlaces);
  final negative = fixed.startsWith('-');
  final body = negative ? fixed.substring(1) : fixed;
  final parts = body.split('.');
  final grouped = _groupThousands(parts[0]);
  final decimals = parts.length > 1 ? '.${parts[1]}' : '';
  return '${negative ? '-' : ''}$grouped$decimals';
}

/// Same as [formatExportAmount] but with the ৳ symbol: `৳1,234.50`.
String formatExportCurrency(double value, {int decimalPlaces = 2}) =>
    '$kExportCurrencySymbol${formatExportAmount(value, decimalPlaces: decimalPlaces)}';

String _groupThousands(String digits) {
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

/// Guards a text cell against CSV/formula injection.
///
/// Cells starting with `=`, `+`, `-` or `@` get a leading apostrophe so
/// spreadsheets keep them as text instead of evaluating them.
String sanitizeExcelCell(String value) {
  if (value.isEmpty) return value;
  final first = value.codeUnitAt(0);
  final dangerous = first == 0x3D /* = */ ||
      first == 0x2B /* + */ ||
      first == 0x2D /* - */ ||
      first == 0x40 /* @ */;
  return dangerous ? "'$value" : value;
}

/// `transactions_2026-11-12_093305.xlsx` — safe on every platform.
///
/// Built only from `[a-z0-9_.-]`, so no illegal characters can appear.
/// [attempt] > 0 appends a counter so two exports in the same second never
/// overwrite each other.
String buildExportFileName(DateTime localNow, String extension,
    {int attempt = 0}) {
  final ext = extension.toLowerCase().replaceAll(RegExp('[^a-z0-9]'), '');
  final stamp = '${formatExportDate(localNow)}_${formatExportTime(localNow)}';
  final suffix = attempt == 0 ? '' : '_$attempt';
  return 'transactions_$stamp$suffix.$ext';
}

/// Display label for a stored [TransactionType] name.
String transactionTypeLabel(String typeName) => switch (typeName) {
      'income' => 'Income',
      'expense' => 'Expense',
      'other' => 'Other',
      _ => typeName,
    };

/// A category id plus every descendant id beneath it.
///
/// Exporting "House Purpose" must also include rows tagged with its
/// sub-categories ("House Rent", "Grocery", …). Unknown ids are kept so a
/// dangling reference still filters to itself.
Set<String> resolveCategoryIds(List<Category> categories, String rootId) {
  final ids = <String>{rootId};
  var changed = true;
  while (changed) {
    changed = false;
    for (final category in categories) {
      final parentId = category.parentId;
      if (parentId != null && ids.contains(parentId) && ids.add(category.id)) {
        changed = true;
      }
    }
  }
  return ids;
}
