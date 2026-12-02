import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show FontLoader;

import 'export_models.dart';

/// Pre-renders Bangla (and non-Latin) text into crisp high-DPI PNG images using
/// Flutter's HarfBuzz/Skia text shaper on the UI isolate.
///
/// `package:pdf` writes TTF glyphs 1-to-1 by Unicode codepoint without OpenType
/// `GSUB`/`GPOS` shaping, which misorders Bangla pre-base vowel signs (`ি`,
/// `ে`, `ৈ`, `ো`, `ৌ`) and breaks conjuncts (`ক্ত`, `ব্য`, `ল্প`, etc.).
/// Rasterizing only strings that need complex shaping keeps English text as
/// crisp selectable vector glyphs while rendering Bangla identically to the UI.
class PdfTextShaper {
  PdfTextShaper._();

  static const String _latinFamily = 'PdfExportPoppins';
  static const String _bengaliFamily = 'PdfExportNotoSansBengali';

  /// 4x supersampling (288 DPI equivalent) so small 8.5pt Bangla glyphs stay
  /// sharp when zoomed in a PDF viewer.
  static const double _scale = 4.0;

  static Future<void>? _fontsRegistered;

  /// Characters supported natively by Poppins + NotoSansBengali fallback in
  /// `package:pdf` without complex OpenType shaping.
  static const Set<int> _extraSupportedRunes = {
    0x00B7, // · middle dot
    0x09F3, // ৳ taka sign (handled by NotoSansBengali fallback)
    0x2013, // – en dash
    0x2014, // — em dash
    0x2018, // ‘
    0x2019, // ’
    0x201C, // “
    0x201D, // ”
    0x2022, // • bullet
    0x2026, // … ellipsis
    0x20AC, // € euro
  };

  /// Returns `true` when [text] contains Bangla script (other than `৳`) or any
  /// rune outside Latin/common typography that needs Skia shaping/fallback.
  static bool needsComplexShaping(String text) {
    if (text.trim().isEmpty) return false;
    for (final rune in text.runes) {
      if (rune == 0x09F3) continue; // ৳ renders cleanly via fontFallback.
      // Bengali Unicode block (U+0980..U+09FF).
      if (rune >= 0x0980 && rune <= 0x09FF) return true;
      // Outside Latin Extended-B and not in our safe typography allowlist.
      if (rune > 0x024F && !_extraSupportedRunes.contains(rune)) {
        return true;
      }
    }
    return false;
  }

  /// Registers the bundled Poppins and Noto Sans Bengali fonts with Skia once
  /// so shaping works identically in production and in `flutter test`.
  static Future<void> ensureFontsLoaded({
    Uint8List? latinRegular,
    Uint8List? latinBold,
    Uint8List? bengaliRegular,
    Uint8List? bengaliBold,
  }) {
    if (_fontsRegistered != null) return _fontsRegistered!;
    final future = _loadFonts(
      latinRegular: latinRegular,
      latinBold: latinBold,
      bengaliRegular: bengaliRegular,
      bengaliBold: bengaliBold,
    );
    _fontsRegistered = future.catchError((Object _) {
      // Allow retry if an isolated test failed before fonts were available.
      _fontsRegistered = null;
    });
    return _fontsRegistered!;
  }

  static Future<void> _loadFonts({
    Uint8List? latinRegular,
    Uint8List? latinBold,
    Uint8List? bengaliRegular,
    Uint8List? bengaliBold,
  }) async {
    if (latinRegular != null || latinBold != null) {
      final latinLoader = FontLoader(_latinFamily);
      if (latinRegular != null) {
        latinLoader.addFont(Future.value(ByteData.sublistView(latinRegular)));
      }
      if (latinBold != null) {
        latinLoader.addFont(Future.value(ByteData.sublistView(latinBold)));
      }
      await latinLoader.load();
    }

    if (bengaliRegular != null || bengaliBold != null) {
      final bengaliLoader = FontLoader(_bengaliFamily);
      if (bengaliRegular != null) {
        bengaliLoader.addFont(Future.value(ByteData.sublistView(bengaliRegular)));
      }
      if (bengaliBold != null) {
        bengaliLoader.addFont(Future.value(ByteData.sublistView(bengaliBold)));
      }
      await bengaliLoader.load();
    }
  }

  /// Pre-renders every unique string requiring complex shaping across [rows]
  /// and [metadata]. Must be called on the root/UI isolate.
  static Future<Map<String, PdfShapedText>> shapeForExport({
    required List<ExportRow> rows,
    required ExportMetadata metadata,
    Uint8List? latinRegular,
    Uint8List? latinBold,
    Uint8List? bengaliRegular,
    Uint8List? bengaliBold,
  }) async {
    final pending = <String, _ShapeRequest>{};

    void addIfNeeded(
      String slot,
      String text, {
      required double maxWidth,
      int colorValue = 0xFF000000,
    }) {
      if (!needsComplexShaping(text)) return;
      final key = PdfExportLayout.shapedKey(slot, text);
      pending.putIfAbsent(
        key,
        () => _ShapeRequest(
          text: text,
          maxWidth: maxWidth,
          fontSize: 8.5,
          colorValue: colorValue,
        ),
      );
    }

    final rangeLine = formatPdfMetadataRange(metadata);
    addIfNeeded(
      PdfExportLayout.slotMetaRange,
      rangeLine,
      maxWidth: PdfExportLayout.pageContentWidth,
      colorValue: 0xFF757575,
    );

    final typeMaxWidth =
        PdfExportLayout.cellContentWidth(PdfExportLayout.typeColWidth);
    final categoryMaxWidth =
        PdfExportLayout.cellContentWidth(PdfExportLayout.categoryColWidth);
    final subCategoryMaxWidth =
        PdfExportLayout.cellContentWidth(PdfExportLayout.subCategoryColWidth);
    final noteMaxWidth =
        PdfExportLayout.cellContentWidth(PdfExportLayout.noteColWidth);

    for (final row in rows) {
      final typeLabel = transactionTypeLabel(row.type);
      addIfNeeded(
        PdfExportLayout.slotType,
        typeLabel,
        maxWidth: typeMaxWidth,
      );
      addIfNeeded(
        PdfExportLayout.slotCategory,
        row.category,
        maxWidth: categoryMaxWidth,
      );
      addIfNeeded(
        PdfExportLayout.slotSubCategory,
        row.subCategory,
        maxWidth: subCategoryMaxWidth,
      );
      addIfNeeded(
        PdfExportLayout.slotNote,
        row.note,
        maxWidth: noteMaxWidth,
      );
    }

    if (pending.isEmpty) return const {};

    await ensureFontsLoaded(
      latinRegular: latinRegular,
      latinBold: latinBold,
      bengaliRegular: bengaliRegular,
      bengaliBold: bengaliBold,
    );

    final shaped = <String, PdfShapedText>{};
    for (final entry in pending.entries) {
      final rendered = await _rasterize(entry.value);
      if (rendered != null) {
        shaped[entry.key] = rendered;
      }
    }
    return shaped;
  }

  static Future<PdfShapedText?> _rasterize(_ShapeRequest request) async {
    final builder = ui.ParagraphBuilder(
      ui.ParagraphStyle(
        fontFamily: _latinFamily,
        fontSize: request.fontSize * _scale,
        fontWeight: ui.FontWeight.w400,
        textDirection: ui.TextDirection.ltr,
      ),
    )
      ..pushStyle(
        ui.TextStyle(
          color: ui.Color(request.colorValue),
          fontFamily: _latinFamily,
          fontFamilyFallback: const [_bengaliFamily, 'NotoSansBengali', 'Poppins'],
          fontSize: request.fontSize * _scale,
          fontWeight: ui.FontWeight.w400,
        ),
      )
      ..addText(request.text);

    final paragraph = builder.build();
    try {
      final scaledMaxWidth = request.maxWidth * _scale;
      paragraph.layout(ui.ParagraphConstraints(width: scaledMaxWidth));
      final widthPx =
          paragraph.maxIntrinsicWidth.clamp(1.0, scaledMaxWidth).ceil();
      final heightPx = paragraph.height.clamp(1.0, 12000.0).ceil();

      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      canvas.drawParagraph(paragraph, ui.Offset.zero);
      final picture = recorder.endRecording();
      try {
        final image = await picture.toImage(widthPx, heightPx);
        try {
          final byteData =
              await image.toByteData(format: ui.ImageByteFormat.png);
          if (byteData == null) return null;
          return PdfShapedText(
            pngBytes: byteData.buffer.asUint8List(),
            width: widthPx / _scale,
            height: heightPx / _scale,
          );
        } finally {
          image.dispose();
        }
      } finally {
        picture.dispose();
      }
    } finally {
      paragraph.dispose();
    }
  }
}

class _ShapeRequest {
  const _ShapeRequest({
    required this.text,
    required this.maxWidth,
    required this.fontSize,
    required this.colorValue,
  });

  final String text;
  final double maxWidth;
  final double fontSize;
  final int colorValue;
}
