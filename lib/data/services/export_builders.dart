import 'dart:convert';
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'export_models.dart';

// ─────────────────────────────────────────────────────────────────────────────
// File builders.
//
// Every function here is top-level (required by `compute()`), takes a single
// [ExportPayload] of plain data, and touches no plugins — so the heavy work
// (JSON encoding, sheet building, PDF layout) runs off the UI thread.
// ─────────────────────────────────────────────────────────────────────────────

/// UTF-8 JSON with a metadata block, suitable for re-import.
Uint8List buildExportJson(ExportPayload payload) {
  final document = <String, dynamic>{
    'metadata': payload.metadata.toJson(),
    'transactions': [
      for (final row in payload.rows)
        {
          'id': row.id,
          'date': row.date,
          'type': row.type,
          'amount': row.amount,
          'category_id': row.categoryId,
          'category': row.category,
          'sub_category_id': row.subCategoryId.isEmpty ? null : row.subCategoryId,
          'sub_category': row.subCategory,
          'note': row.note,
        },
    ],
  };
  // jsonEncode keeps Bangla characters literal (no \uXXXX escapes) and
  // utf8.encode produces the actual multi-byte UTF-8 payload.
  return Uint8List.fromList(utf8.encode(jsonEncode(document)));
}

/// `.xlsx` workbook with a header block, rows and a totals section.
Uint8List buildExportXlsx(ExportPayload payload) {
  final excel = Excel.createExcel();
  final defaultSheet = excel.getDefaultSheet() ?? 'Sheet1';
  if (defaultSheet != 'Transactions') {
    excel.rename(defaultSheet, 'Transactions');
  }
  final sheet = excel['Transactions'];

  final meta = payload.metadata;

  // Column widths (spreadsheet units).
  sheet.setColumnWidth(0, 14); // Date
  sheet.setColumnWidth(1, 10); // Type
  sheet.setColumnWidth(2, 22); // Category
  sheet.setColumnWidth(3, 20); // Sub-category
  sheet.setColumnWidth(4, 44); // Note
  sheet.setColumnWidth(5, 16); // Amount

  final titleStyle = CellStyle(
    fontSize: 16,
    bold: true,
    fontColorHex: ExcelColor.fromHexString('FF1F2937'),
  );
  final metaStyle = CellStyle(
    fontSize: 10,
    fontColorHex: ExcelColor.grey,
  );
  final headerStyle = CellStyle(
    fontSize: 11,
    bold: true,
    fontColorHex: ExcelColor.white,
    backgroundColorHex: ExcelColor.fromHexString('FF2E7D32'),
    horizontalAlign: HorizontalAlign.Center,
  );
  final cellStyle = CellStyle(
    fontSize: 11,
    verticalAlign: VerticalAlign.Top,
    textWrapping: TextWrapping.WrapText,
  );
  final amountStyle = CellStyle(
    fontSize: 11,
    horizontalAlign: HorizontalAlign.Right,
    numberFormat: NumFormat.custom(formatCode: '#,##0.00'),
  );
  final totalsHeadingStyle = CellStyle(
    fontSize: 11,
    bold: true,
    horizontalAlign: HorizontalAlign.Left,
    backgroundColorHex: ExcelColor.fromHexString('FFF3F4F6'),
  );
  final totalsLabelStyle = CellStyle(
    fontSize: 11,
    bold: true,
    horizontalAlign: HorizontalAlign.Right,
    backgroundColorHex: ExcelColor.fromHexString('FFF3F4F6'),
  );
  final totalsValueStyle = CellStyle(
    fontSize: 11,
    bold: true,
    horizontalAlign: HorizontalAlign.Right,
    backgroundColorHex: ExcelColor.fromHexString('FFF3F4F6'),
    numberFormat: NumFormat.custom(formatCode: '#,##0.00'),
  );

  void styleColumn(int column, int row, CellStyle style) {
    final index =
        CellIndex.indexByColumnRow(columnIndex: column, rowIndex: row);
    // updateCell() writes the value it is given, so the current value must be
    // handed back or styling would blank the cell.
    sheet.updateCell(index, sheet.cell(index).value, cellStyle: style);
  }

  var row = 0;

  // ── Header block
  sheet.appendRow([_text('My Money — Transactions')]);
  styleColumn(0, row, titleStyle);
  row++;

  sheet.appendRow([
    _text(
      'Exported ${formatExportDate(meta.exportedAt)} '
      '${formatExportTime(meta.exportedAt)} · ${meta.recordCount} records · '
      'Currency: $kExportCurrency ($kExportCurrencySymbol)',
    ),
  ]);
  styleColumn(0, row, metaStyle);
  row++;

  sheet.appendRow([
    _text(
      'Range: ${meta.rangeStart ?? 'All time'}'
      '${meta.rangeEnd != null ? ' → ${meta.rangeEnd}' : ''} · '
      'Category: ${meta.categoryName ?? 'All categories'}',
    ),
  ]);
  styleColumn(0, row, metaStyle);
  row++;

  // Blank spacer row (a row needs at least one cell to advance the index).
  sheet.appendRow([_text('')]);
  row++;

  // ── Column headers
  sheet.appendRow([
    _text('Date'),
    _text('Type'),
    _text('Category'),
    _text('Sub-Category'),
    _text('Note'),
    _text('Amount ($kExportCurrencySymbol)'),
  ]);
  for (var c = 0; c < 6; c++) {
    styleColumn(c, row, headerStyle);
  }
  row++;

  // ── Data rows
  for (final data in payload.rows) {
    sheet.appendRow([
      _text(data.date),
      _text(transactionTypeLabel(data.type)),
      _text(data.category),
      _text(data.subCategory),
      _text(data.note),
      // Numeric cell: real numbers stay summable in Excel, and a number can
      // never be a formula, so no injection guard is needed here.
      DoubleCellValue(data.amount),
    ]);
    styleColumn(0, row, cellStyle);
    styleColumn(1, row, cellStyle);
    styleColumn(2, row, cellStyle);
    styleColumn(3, row, cellStyle);
    styleColumn(4, row, cellStyle);
    styleColumn(5, row, amountStyle);
    row++;
  }

  // ── Totals
  sheet.appendRow([_text('')]);
  row++;

  sheet.appendRow([_text('Totals')]);
  styleColumn(0, row, totalsHeadingStyle);
  row++;

  final totals = payload.totals;
  for (final entry in <MapEntry<String, double>>[
    MapEntry('Income', totals.income),
    MapEntry('Expense', totals.expense),
    MapEntry('Other', totals.other),
    MapEntry('Net Balance', totals.net),
  ]) {
    sheet.appendRow([
      _text(''),
      _text(''),
      _text(''),
      _text(''),
      _text(entry.key),
      DoubleCellValue(entry.value),
    ]);
    styleColumn(4, row, totalsLabelStyle);
    styleColumn(5, row, totalsValueStyle);
    row++;
  }

  final bytes = excel.save();
  if (bytes == null) {
    throw StateError('excel.save() returned no bytes');
  }
  return Uint8List.fromList(bytes);
}

/// Paginated A4 PDF using Poppins for Latin and Noto Sans Bengali for `৳`
/// and Bangla text (with pre-shaped rasters when provided).
Future<Uint8List> buildExportPdf(ExportPayload payload) async {
  final bengaliRegular = _font(payload.fontRegular);
  final bengaliBold = _font(payload.fontBold) ?? bengaliRegular;
  final latinRegular = _font(payload.latinFontRegular);
  final latinBold = _font(payload.latinFontBold) ?? latinRegular;

  // Use Poppins (or Helvetica fallback) as the primary font so Latin letters
  // always render, with Noto Sans Bengali as fallback for `৳` and Bangla.
  final baseFont = latinRegular ?? pw.Font.helvetica();
  final boldFont = latinBold ?? pw.Font.helveticaBold();
  final regularFallback = <pw.Font>[
    ?bengaliRegular,
    ?bengaliBold,
  ];
  final boldFallback = <pw.Font>[
    ?bengaliBold,
    ?bengaliRegular,
  ];

  final theme = pw.ThemeData.withFont(
    base: baseFont,
    bold: boldFont,
    fontFallback: regularFallback,
  );

  final meta = payload.metadata;
  final totals = payload.totals;

  final small = pw.TextStyle(
    font: baseFont,
    fontFallback: regularFallback,
    fontSize: 8.5,
    color: PdfColors.grey600,
  );
  final headingStyle = pw.TextStyle(
    font: boldFont,
    fontFallback: boldFallback,
    fontSize: 20,
    color: PdfColor.fromInt(0xFF1F2937),
  );
  final headerCell = pw.TextStyle(
    font: boldFont,
    fontFallback: boldFallback,
    fontSize: 9,
    color: PdfColors.white,
  );
  final bodyCell = pw.TextStyle(
    font: baseFont,
    fontFallback: regularFallback,
    fontSize: 8.5,
  );
  final totalsLabel = pw.TextStyle(
    font: boldFont,
    fontFallback: boldFallback,
    fontSize: 10,
    color: PdfColor.fromInt(0xFF1F2937),
  );

  // Reuse one MemoryImage per unique shaped string so repeated Bangla
  // categories/notes do not duplicate XObjects in the PDF.
  final imageCache = <String, pw.MemoryImage>{
    for (final entry in payload.shapedTexts.entries)
      entry.key: pw.MemoryImage(entry.value.pngBytes),
  };

  pw.Widget textOrShaped(String slot, String text, pw.TextStyle style) {
    final key = PdfExportLayout.shapedKey(slot, text);
    final shaped = payload.shapedTexts[key];
    final image = imageCache[key];
    if (shaped != null && image != null) {
      return pw.Image(image, width: shaped.width, height: shaped.height);
    }
    return pw.Text(text, style: style);
  }

  final rangeLine = formatPdfMetadataRange(meta);

  final document = pw.Document(
    title: 'My Money — Transactions',
    author: kExportAppName,
    creator: kExportAppName,
  );

  document.addPage(
    pw.MultiPage(
      // Not checked in release builds, but tests/debug builds enforce it.
      maxPages: 2000,
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(PdfExportLayout.pageMargin),
      theme: theme,
      header: (context) => pw.Container(
        alignment: pw.Alignment.centerRight,
        child: pw.Text('My Money — Transactions', style: small),
      ),
      footer: (context) => pw.Container(
        alignment: pw.Alignment.center,
        child: pw.Text(
          'Page ${context.pageNumber} of ${context.pagesCount}',
          style: small,
        ),
      ),
      build: (context) => [
        pw.Text('Transactions', style: headingStyle),
        pw.SizedBox(height: 4),
        pw.Text(
          'Exported ${formatExportDate(meta.exportedAt)} '
          '${formatExportTime(meta.exportedAt)} · ${meta.recordCount} records · '
          'Currency: $kExportCurrency ($kExportCurrencySymbol)',
          style: small,
        ),
        textOrShaped(PdfExportLayout.slotMetaRange, rangeLine, small),
        pw.SizedBox(height: 12),
        pw.TableHelper.fromTextArray(
          headers: [
            'Date',
            'Type',
            'Category',
            'Sub-Category',
            'Note',
            'Amount ($kExportCurrencySymbol)',
          ],
          data: [
            for (final row in payload.rows)
              [
                row.date,
                textOrShaped(
                  PdfExportLayout.slotType,
                  transactionTypeLabel(row.type),
                  bodyCell,
                ),
                textOrShaped(
                  PdfExportLayout.slotCategory,
                  row.category,
                  bodyCell,
                ),
                textOrShaped(
                  PdfExportLayout.slotSubCategory,
                  row.subCategory,
                  bodyCell,
                ),
                textOrShaped(
                  PdfExportLayout.slotNote,
                  row.note,
                  bodyCell,
                ),
                formatExportAmount(row.amount),
              ],
          ],
          headerStyle: headerCell,
          headerAlignment: pw.Alignment.center,
          headerDecoration:
              pw.BoxDecoration(color: PdfColor.fromInt(0xFF2E7D32)),
          cellStyle: bodyCell,
          cellPadding: const pw.EdgeInsets.symmetric(
            horizontal: PdfExportLayout.cellHorizontalPadding,
            vertical: 3,
          ),
          cellAlignments: {
            0: pw.Alignment.centerLeft,
            5: pw.Alignment.centerRight,
          },
          columnWidths: {
            0: pw.FixedColumnWidth(PdfExportLayout.dateColWidth),
            1: pw.FixedColumnWidth(PdfExportLayout.typeColWidth),
            2: pw.FixedColumnWidth(PdfExportLayout.categoryColWidth),
            3: pw.FixedColumnWidth(PdfExportLayout.subCategoryColWidth),
            4: pw.FlexColumnWidth(),
            5: pw.FixedColumnWidth(PdfExportLayout.amountColWidth),
          },
        ),
        pw.SizedBox(height: 16),
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
            color: PdfColor.fromInt(0xFFF3F4F6),
            border: pw.Border.all(color: PdfColors.grey400, width: 0.5),
            borderRadius: pw.BorderRadius.circular(6),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('Totals', style: totalsLabel),
              pw.SizedBox(height: 6),
              _totalRow(totalsLabel, 'Income', formatExportCurrency(totals.income)),
              _totalRow(totalsLabel, 'Expense', formatExportCurrency(totals.expense)),
              _totalRow(totalsLabel, 'Other', formatExportCurrency(totals.other)),
              pw.Divider(color: PdfColors.grey500, thickness: 0.5),
              _totalRow(
                totalsLabel,
                'Net Balance',
                formatExportCurrency(totals.net),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  return document.save();
}

// ─────────────────────────────────────────────────────────────────────────────
// Internals
// ─────────────────────────────────────────────────────────────────────────────

/// Text cell, guarded against spreadsheet formula injection.
TextCellValue _text(String value) => TextCellValue(sanitizeExcelCell(value));

pw.Font? _font(List<int>? bytes) {
  if (bytes == null || bytes.isEmpty) return null;
  final Uint8List list = bytes is Uint8List ? bytes : Uint8List.fromList(bytes);
  return pw.Font.ttf(ByteData.view(list.buffer, list.offsetInBytes, list.length));
}

pw.Widget _totalRow(pw.TextStyle style, String label, String value) {
  return pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 3),
    child: pw.Row(
      children: [
        pw.Expanded(child: pw.Text(label, style: style)),
        pw.SizedBox(
          width: 110,
          child: pw.Text(value, style: style, textAlign: pw.TextAlign.right),
        ),
      ],
    ),
  );
}
