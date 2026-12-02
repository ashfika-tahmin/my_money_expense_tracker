import 'dart:io';
import 'dart:ui' show Rect;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../domain/models/transaction.dart';
import '../repositories/category_repository.dart';
import '../repositories/transaction_repository.dart';
import 'export_builders.dart';
import 'export_models.dart';
import 'pdf_text_shaper.dart';

/// Creates JSON / Excel / PDF files from the local transaction history.
///
/// Flow: fetch rows from SQLite on the UI isolate (sqflite cannot run in a
/// background isolate) → build the file bytes with `compute()` → write to the
/// app's temp directory. The caller then hands the [File] to the share sheet.
class ExportService {
  ExportService({
    TransactionRepository? transactionRepository,
    CategoryRepository? categoryRepository,
    this.directoryResolver,
  })  : _transactionRepo = transactionRepository ?? TransactionRepository(),
        _categoryRepo = categoryRepository ?? CategoryRepository();

  /// App-wide instance (uses the real repositories and temp directory).
  static final ExportService instance = ExportService();

  /// Overrides where export files are written — used by tests.
  final Future<Directory> Function()? directoryResolver;

  final TransactionRepository _transactionRepo;
  final CategoryRepository _categoryRepo;

  /// Rows pulled per query — keeps peak memory bounded on large histories.
  static const int _batchSize = 1000;

  /// Exports older than this are deleted on the next export or app launch.
  static const Duration _maxFileAge = Duration(hours: 24);

  static const String _regularFontAsset =
      'assets/fonts/NotoSansBengali-Regular.ttf';
  static const String _boldFontAsset = 'assets/fonts/NotoSansBengali-Bold.ttf';
  static const String _latinRegularFontAsset =
      'assets/fonts/Poppins-Regular.ttf';
  static const String _latinBoldFontAsset = 'assets/fonts/Poppins-Bold.ttf';

  // ── Public API ────────────────────────────────────────────────────────────

  /// Exports as UTF-8 JSON (metadata + `transactions` array).
  Future<File> exportJson({ExportFilter? filter}) =>
      _export(ExportFormat.json, filter);

  /// Exports as an `.xlsx` workbook with totals at the end.
  Future<File> exportXlsx({ExportFilter? filter}) =>
      _export(ExportFormat.xlsx, filter);

  /// Exports as a paginated PDF (Bangla-safe, totals at the end).
  Future<File> exportPdf({ExportFilter? filter}) =>
      _export(ExportFormat.pdf, filter);

  /// Opens the system share sheet for [file].
  ///
  /// [sharePositionOrigin] is required on iPad; pass the anchor rectangle.
  /// A dismissed share sheet is *not* an error — check `result.status`.
  Future<ShareResult> shareFile(File file, {Rect? sharePositionOrigin}) {
    return SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: _mimeTypeFor(file.path))],
        sharePositionOrigin: sharePositionOrigin,
      ),
    );
  }

  static String? _mimeTypeFor(String path) => switch (p.extension(path).toLowerCase()) {
        '.json' => 'application/json',
        '.xlsx' =>
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        '.pdf' => 'application/pdf',
        _ => null,
      };

  /// Deletes exports older than [maxAge]. Best-effort: never throws.
  Future<void> cleanupOldExports({Duration maxAge = _maxFileAge}) async {
    try {
      final dir = await exportDirectory();
      if (!await dir.exists()) return;
      final cutoff = DateTime.now().subtract(maxAge);
      await for (final entity in dir.list(followLinks: false)) {
        if (entity is! File) continue;
        try {
          final stat = await entity.stat();
          if (stat.modified.isBefore(cutoff)) {
            await entity.delete();
          }
        } catch (_) {
          // A locked/already-deleted file must not break the next export.
        }
      }
    } catch (_) {
      // Cleanup is opportunistic; never block an export on it.
    }
  }

  /// Directory export files are written into (inside the temp directory).
  Future<Directory> exportDirectory() async {
    final resolver = directoryResolver;
    final base = resolver != null
        ? await resolver()
        : await getTemporaryDirectory();
    return Directory(p.join(base.path, 'exports'));
  }

  // ── Pipeline ──────────────────────────────────────────────────────────────

  Future<File> _export(ExportFormat format, ExportFilter? filter) async {
    final effective = filter ?? const ExportFilter();
    // Throws ExportValidationException when start > end.
    effective.validate();

    try {
      await cleanupOldExports();

      final payload = await _buildPayload(effective, format);
      final bytes = await _buildBytes(format, payload);
      return await _writeFile(bytes, format);
    } on EmptyExportException {
      rethrow;
    } on ExportValidationException {
      rethrow;
    } catch (error) {
      throw ExportException(friendlyExportMessage(error));
    }
  }

  /// Reads the DB and flattens rows that match [filter].
  Future<ExportPayload> _buildPayload(
    ExportFilter filter,
    ExportFormat format,
  ) async {
    final categories = await _categoryRepo.getAllCategories();
    final transactions = await _fetchTransactionsBatched(filter);

    final categoryIds = filter.categoryId == null
        ? null
        : resolveCategoryIds(categories, filter.categoryId!);
    final namesById = {for (final c in categories) c.id: c.name};

    final rows = <ExportRow>[];
    for (final transaction in transactions) {
      // Date window (SQL already applied it; the predicate keeps one source
      // of truth for the inclusive end-of-day boundary).
      if (!filter.contains(transaction.date)) continue;

      // Category filter must also match when the row is filed under a
      // sub-category of the chosen category.
      if (categoryIds != null) {
        final subCategoryId = transaction.subCategoryId;
        final matches = categoryIds.contains(transaction.categoryId) ||
            (subCategoryId != null && categoryIds.contains(subCategoryId));
        if (!matches) continue;
      }

      rows.add(
        ExportRow.fromTransaction(
          transaction,
          category: namesById[transaction.categoryId] ?? '',
          subCategory: transaction.subCategoryId == null
              ? ''
              : namesById[transaction.subCategoryId!] ?? '',
        ),
      );
    }

    if (rows.isEmpty) {
      throw const EmptyExportException();
    }

    final totals = ExportTotals.fromRows(rows);
    final start = filter.startInclusive;
    final end = filter.endInclusive;
    final metadata = ExportMetadata(
      exportedAt: DateTime.now(),
      recordCount: rows.length,
      totals: totals,
      rangeStart: start == null ? null : formatExportDate(start),
      rangeEnd: end == null ? null : formatExportDate(end),
      categoryName: filter.categoryName,
    );

    Uint8List? bengaliRegular;
    Uint8List? bengaliBold;
    Uint8List? latinRegular;
    Uint8List? latinBold;
    var shapedTexts = const <String, PdfShapedText>{};

    if (format == ExportFormat.pdf) {
      final loaded = await Future.wait([
        _loadAsset(_regularFontAsset),
        _loadAsset(_boldFontAsset),
        _loadAsset(_latinRegularFontAsset),
        _loadAsset(_latinBoldFontAsset),
      ]);
      bengaliRegular = loaded[0];
      bengaliBold = loaded[1];
      latinRegular = loaded[2];
      latinBold = loaded[3];

      shapedTexts = await PdfTextShaper.shapeForExport(
        rows: rows,
        metadata: metadata,
        latinRegular: latinRegular,
        latinBold: latinBold,
        bengaliRegular: bengaliRegular,
        bengaliBold: bengaliBold,
      );
    }

    return ExportPayload(
      rows: rows,
      totals: totals,
      metadata: metadata,
      fontRegular: bengaliRegular,
      fontBold: bengaliBold,
      latinFontRegular: latinRegular,
      latinFontBold: latinBold,
      shapedTexts: shapedTexts,
    );
  }

  /// Paged read: SQLite stays on this isolate (it cannot cross isolates).
  Future<List<Transaction>> _fetchTransactionsBatched(
    ExportFilter filter,
  ) async {
    final all = <Transaction>[];
    var offset = 0;
    while (true) {
      final batch = await _transactionRepo.getTransactionsBatched(
        startInclusive: filter.startInclusive,
        endInclusive: filter.endInclusive,
        limit: _batchSize,
        offset: offset,
      );
      all.addAll(batch);
      if (batch.length < _batchSize) break;
      offset += _batchSize;
    }
    return all;
  }

  Future<Uint8List> _buildBytes(
    ExportFormat format,
    ExportPayload payload,
  ) {
    switch (format) {
      case ExportFormat.json:
        return compute(buildExportJson, payload);
      case ExportFormat.xlsx:
        return compute(buildExportXlsx, payload);
      case ExportFormat.pdf:
        // Fonts were already loaded in _buildPayload.
        return compute(buildExportPdf, payload);
    }
  }

  Future<Uint8List?> _loadAsset(String asset) async {
    try {
      final data = await rootBundle.load(asset);
      return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    } catch (_) {
      // Missing font → PDF falls back to Helvetica (Latin only).
      return null;
    }
  }

  Future<File> _writeFile(Uint8List bytes, ExportFormat format) async {
    final dir = await exportDirectory();
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }

    final now = DateTime.now();
    var attempt = 0;
    var file = File(p.join(dir.path, buildExportFileName(now, format.extension)));
    while (await file.exists()) {
      attempt++;
      file = File(
        p.join(dir.path, buildExportFileName(now, format.extension, attempt: attempt)),
      );
    }

    return file.writeAsBytes(bytes, flush: true);
  }
}
