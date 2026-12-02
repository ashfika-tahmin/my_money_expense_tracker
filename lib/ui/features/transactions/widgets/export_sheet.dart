import 'dart:io';

import 'package:expense_tracker/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../data/services/export_models.dart';
import '../../../../data/services/export_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../home/view_models/home_view_model.dart';

/// Bottom sheet that exports transactions as JSON, Excel or PDF.
///
/// Returns the written [File] on success — the caller opens the share sheet —
/// or `null` when the user dismisses it. Filter problems (no matching rows,
/// invalid range, write failures) keep the sheet open and show a message
/// instead of failing silently.
class ExportSheet extends StatefulWidget {
  const ExportSheet({super.key, this.service});

  /// Injectable for tests; defaults to the app-wide instance.
  final ExportService? service;

  @override
  State<ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends State<ExportSheet> {
  ExportFormat _format = ExportFormat.xlsx;
  DateTimeRange? _range;
  String? _categoryId;
  String? _categoryName;

  /// True while an export runs — also disables the button (no double taps).
  bool _exporting = false;
  String? _message;

  ExportService get _service => widget.service ?? ExportService.instance;

  Future<void> _pickRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000, 1, 1),
      lastDate: DateTime.now(),
      initialDateRange: _range,
      helpText: 'EXPORT RANGE'.tr(context),
      fieldStartLabelText: 'Start date'.tr(context),
      fieldEndLabelText: 'End date'.tr(context),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _range = picked;
      _message = null;
    });
  }

  Future<void> _runExport() async {
    if (_exporting) return;
    setState(() {
      _exporting = true;
      _message = null;
    });

    File? file;
    Object? failure;
    try {
      final filter = ExportFilter(
        start: _range?.start,
        end: _range?.end,
        categoryId: _categoryId,
        categoryName: _categoryName,
      );
      file = switch (_format) {
        ExportFormat.json => await _service.exportJson(filter: filter),
        ExportFormat.xlsx => await _service.exportXlsx(filter: filter),
        ExportFormat.pdf => await _service.exportPdf(filter: filter),
      };
    } catch (error) {
      failure = error;
    } finally {
      // Always clear the loading state, whatever happened.
      if (mounted) setState(() => _exporting = false);
    }

    if (!mounted) return;
    if (failure != null) {
      // Friendly text for "no rows", validation, disk-full, DB errors, …
      setState(() => _message = friendlyExportMessage(failure!));
      return;
    }
    Navigator.pop(context, file);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HomeViewModel>();
    // Top-level categories only: picking a parent also exports its
    // sub-categories (resolveCategoryIds expands the selection).
    final categories =
        vm.categories.where((c) => c.parentId == null).toList(growable: false);
    final namesById = {for (final c in categories) c.id: c.name};

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardOf(context),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            10,
            20,
            20 + MediaQuery.of(context).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            // ── Drag handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // ── Header
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppTheme.softSurfaceOf(context),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.ios_share,
                    color: AppTheme.accentOf(context),
                    size: 21,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Export transactions'.tr(context),
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Save your data as a file to share'.tr(context),
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // ── Format
            _sectionLabel('FORMAT'.tr(context)),
            const SizedBox(height: 8),
            Row(
              children: [
                _formatTile(ExportFormat.json, Icons.data_object),
                const SizedBox(width: 10),
                _formatTile(ExportFormat.xlsx, Icons.table_chart_outlined),
                const SizedBox(width: 10),
                _formatTile(ExportFormat.pdf, Icons.picture_as_pdf_outlined),
              ],
            ),
            const SizedBox(height: 18),

            // ── Date range
            _sectionLabel('DATE RANGE'.tr(context)),
            const SizedBox(height: 8),
            InkWell(
              onTap: _exporting ? null : _pickRange,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.softSurfaceOf(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.borderOf(context)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.date_range_outlined,
                      size: 20,
                      color: AppTheme.fieldIcon,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _range == null
                                ? 'All time'.tr(context)
                                : '${formatExportDate(_range!.start)} → '
                                      '${formatExportDate(_range!.end)}',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary(context),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _range == null
                                ? 'Tap to choose dates'.tr(context)
                                : 'Tap to change'.tr(context),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: AppTheme.textSecondary(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_range != null)
                      IconButton(
                        tooltip: 'Clear dates'.tr(context),
                        visualDensity: VisualDensity.compact,
                        onPressed: _exporting
                            ? null
                            : () => setState(() {
                                  _range = null;
                                  _message = null;
                                }),
                        icon: const Icon(Icons.close, size: 18),
                        color: AppTheme.textSecondary(context),
                      )
                    else
                      Icon(
                        Icons.edit_calendar_outlined,
                        size: 19,
                        color: AppTheme.accentOf(context),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            // ── Category
            _sectionLabel('CATEGORY'.tr(context)),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _categoryId,
              isExpanded: true,
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: AppTheme.textPrimary(context),
              ),
              iconEnabledColor: AppTheme.accentOf(context),
              iconSize: 22,
              elevation: 6,
              dropdownColor: AppTheme.cardOf(context),
              borderRadius: BorderRadius.circular(16),
              menuMaxHeight: 300,
              decoration: InputDecoration(
                labelText: 'Category'.tr(context),
                prefixIcon: const Icon(Icons.category_outlined),
              ),
              items: [
                DropdownMenuItem(
                  value: null,
                  child: Text(
                    'All categories'.tr(context),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                ...categories.map(
                  (c) => DropdownMenuItem(
                    value: c.id,
                    child: Text(c.name, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ],
              onChanged: _exporting
                  ? null
                  : (id) => setState(() {
                        _categoryId = id;
                        _categoryName =
                            id == null ? null : namesById[id];
                        _message = null;
                      }),
            ),
            const SizedBox(height: 16),

            // ── Message (empty result / error)
            if (_message != null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.expenseColor.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppTheme.expenseColor.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.info_outline,
                      size: 18,
                      color: AppTheme.expenseColor,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _message!.tr(context),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFFB3261E),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // ── Export action
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _exporting ? null : _runExport,
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: AppTheme.primary.withValues(alpha: 0.5),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _exporting
                    ? const SizedBox(
                        width: 21,
                        height: 21,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        'Export ${_format.label}'.tr(context),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    ),
  ),
);
  }

  Widget _sectionLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        fontFamily: AppTheme.fontFamily,
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.8,
        color: AppTheme.textSecondary(context),
      ),
    );
  }

  Widget _formatTile(ExportFormat format, IconData icon) {
    final selected = _format == format;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: format.label,
        child: InkWell(
          onTap: _exporting ? null : () => setState(() => _format = format),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 13),
            decoration: BoxDecoration(
              color: selected
                  ? AppTheme.accentOf(context).withValues(alpha: 0.12)
                  : AppTheme.softSurfaceOf(context),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected
                    ? AppTheme.accentOf(context)
                    : AppTheme.borderOf(context),
                width: selected ? 1.6 : 1,
              ),
            ),
            child: Column(
              children: [
                Icon(
                  icon,
                  size: 23,
                  color: selected
                      ? AppTheme.accentOf(context)
                      : AppTheme.textSecondary(context),
                ),
                const SizedBox(height: 6),
                Text(
                  format.label,
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: selected
                        ? AppTheme.accentOf(context)
                        : AppTheme.textSecondary(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
