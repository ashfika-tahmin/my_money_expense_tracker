import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:expense_tracker/l10n/app_localizations.dart';
import '../../../../domain/models/budget.dart';
import '../../../../domain/models/budget_cycle.dart';
import '../../../../domain/models/category.dart';
import '../../../../data/services/budget_cycle_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/icon_utils.dart';
import '../view_models/budget_view_model.dart';

/// Bottom sheet to add or edit a budget plan tied to a selected budget cycle / period.
class AddBudgetSheet extends StatefulWidget {
  const AddBudgetSheet({
    super.key,
    this.existing,
    this.initialCategoryId,
    this.initialCycle,
  });

  /// Budget being edited (null when creating).
  final Budget? existing;

  /// Pre-selects a category (used by the "Plan" shortcuts).
  final String? initialCategoryId;

  /// Pre-selects a planning cycle.
  final CycleDateRange? initialCycle;

  @override
  State<AddBudgetSheet> createState() => _AddBudgetSheetState();
}

class _AddBudgetSheetState extends State<AddBudgetSheet> {
  static const _quickAmounts = [1000, 5000, 10000, 25000, 50000];

  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  final Map<String, TextEditingController> _subControllers = {};

  late CycleDateRange _selectedCycle;
  String? _selectedCategoryId;
  bool _categoryError = false;

  @override
  void initState() {
    super.initState();
    final vm = context.read<BudgetViewModel>();
    final existing = widget.existing;

    if (existing != null) {
      _selectedCycle = widget.initialCycle ?? vm.selectedCycle;
      _selectedCategoryId = existing.categoryId;
      _amountController.text = _trimAmount(existing.amount);
      _noteController.text = existing.note ?? '';
    } else {
      _selectedCycle = widget.initialCycle ?? vm.selectedCycle;
      _selectedCategoryId = widget.initialCategoryId;
    }

    _initSubControllers(vm);
  }

  @override
  void dispose() {
    for (final c in _subControllers.values) {
      c.dispose();
    }
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _initSubControllers(BudgetViewModel vm) {
    for (final c in _subControllers.values) {
      c.dispose();
    }
    _subControllers.clear();

    if (_selectedCategoryId == null) return;
    final subCats = vm.subCategoriesFor(_selectedCategoryId!);
    if (subCats.isEmpty) return;

    final existingSubs =
        vm.subBudgetsForParent(_selectedCategoryId!, _selectedCycle.start);

    for (final sub in subCats) {
      Budget? existing;
      try {
        existing = existingSubs.firstWhere((b) => b.categoryId == sub.id);
      } catch (_) {}

      final controller = TextEditingController(
        text: existing != null && existing.amount > 0
            ? _trimAmount(existing.amount)
            : '',
      );
      controller.addListener(_onSubAmountChanged);
      _subControllers[sub.id] = controller;
    }
    _recalculateTotalFromSubs();
  }

  void _onSubAmountChanged() {
    _recalculateTotalFromSubs();
  }

  void _recalculateTotalFromSubs() {
    double total = 0;
    for (final c in _subControllers.values) {
      final v = double.tryParse(c.text.trim());
      if (v != null && v > 0) total += v;
    }
    if (total > 0) {
      _amountController.text = _trimAmount(total);
    }
    setState(() {});
  }

  double get _totalSubcategoriesAmount {
    double total = 0;
    for (final c in _subControllers.values) {
      final v = double.tryParse(c.text.trim());
      if (v != null && v > 0) total += v;
    }
    return total;
  }

  Color _selectedCategoryColor(BudgetViewModel vm) {
    if (_selectedCategoryId == null) return AppTheme.accentOf(context);
    final cat = vm.categoryById(_selectedCategoryId!);
    return cat?.colorValue != null
        ? Color(cat!.colorValue!)
        : AppTheme.accentOf(context);
  }

  bool get _isEditing => widget.existing != null;

  @override
  Widget build(BuildContext context) {
    final vm = context.read<BudgetViewModel>();

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.cardOf(context),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Handle bar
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
                    const SizedBox(height: 12),

                    // ── Title
                    Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: AppTheme.primary,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.savings,
                              color: Colors.white, size: 19),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _isEditing
                                    ? 'Edit Budget'.tr(context)
                                    : 'Add Budget'.tr(context),
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.textPrimary(context),
                                ),
                              ),
                              Text(
                                '${'Planning for'.tr(context)} ${_selectedCycle.label}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textSecondary(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: Icon(Icons.close,
                              color: AppTheme.textSecondary(context), size: 22),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // ── Period / Cycle Chooser
                    _sectionLabel('PLAN PERIOD / CYCLE'.tr(context)),
                    const SizedBox(height: 6),
                    _buildCycleChips(vm),
                    const SizedBox(height: 12),

                    // ── Category chooser
                    _sectionLabel('CATEGORY'.tr(context)),
                    const SizedBox(height: 6),
                    _buildCategoryPicker(vm),
                    if (_categoryError) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Select a category'.tr(context),
                        style: const TextStyle(fontSize: 12, color: Colors.red),
                      ),
                    ],
                    const SizedBox(height: 12),

                    // ── Amount
                    _sectionLabel('PERIOD LIMIT'.tr(context)),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _amountController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                      ],
                      decoration: InputDecoration(
                        labelText: 'Amount (৳)'.tr(context),
                        prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
                        helperText: _selectedCategoryId != null &&
                                vm.subCategoriesFor(_selectedCategoryId!).isNotEmpty
                            ? 'Auto-calculates from subcategories below, or enter directly'
                                .tr(context)
                            : null,
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) {
                          return 'Enter an amount'.tr(context);
                        }
                        final amount = double.tryParse(v);
                        if (amount == null) return 'Invalid number'.tr(context);
                        if (amount <= 0) {
                          return 'Must be greater than 0'.tr(context);
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 8),
                    _buildQuickAmounts(),
                    const SizedBox(height: 12),

                    // ── Subcategories breakdown if any
                    if (_selectedCategoryId != null &&
                        vm.subCategoriesFor(_selectedCategoryId!).isNotEmpty) ...[
                      _buildSubcategoriesSection(
                        vm.subCategoriesFor(_selectedCategoryId!),
                        vm,
                      ),
                      const SizedBox(height: 12),
                    ],

                    // ── Planning hints
                    if (_hintLines(vm, context).isNotEmpty) ...[
                      _buildHints(vm, context),
                      const SizedBox(height: 12),
                    ],

                    // ── Note
                    TextFormField(
                      controller: _noteController,
                      decoration: InputDecoration(
                        labelText: 'Note (optional)'.tr(context),
                        prefixIcon: const Icon(Icons.note_outlined),
                      ),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 20),

                    // ── Submit
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _submit,
                        child: Text(_isEditing
                            ? 'Update Budget'.tr(context)
                            : 'Save Budget'.tr(context)),
                      ),
                    ),
                  ],
                ),
              ),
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
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.1,
        color: AppTheme.textSecondary(context),
      ),
    );
  }

  // ── Cycle chips for selected period planning
  Widget _buildCycleChips(BudgetViewModel vm) {
    final cycles = vm.persistedCycles.isNotEmpty
        ? vm.persistedCycles
            .map((c) => BudgetCycleService.fromPersistedCycle(c))
            .toList()
        : [vm.selectedCycle];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: cycles.map((cycle) {
        final isSelected = _sameCycle(_selectedCycle, cycle);
        return InkWell(
          onTap: () => _changeCycle(cycle, vm),
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected ? AppTheme.primary : AppTheme.softSurfaceOf(context),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected ? AppTheme.primary : AppTheme.borderOf(context),
              ),
            ),
            child: Text(
              cycle.label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                color: isSelected ? Colors.white : AppTheme.textPrimary(context),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  bool _sameCycle(CycleDateRange a, CycleDateRange b) =>
      a.start == b.start && a.end == b.end;

  void _changeCycle(CycleDateRange cycle, BudgetViewModel vm) {
    setState(() {
      _selectedCycle = cycle;
      if (_selectedCategoryId != null &&
          vm.isPlannedForCycle(
            _selectedCategoryId!,
            _selectedCycle,
            exceptBudgetId: widget.existing?.id,
          )) {
        _selectedCategoryId = null;
      }
      _categoryError = false;
      _initSubControllers(vm);
    });
  }

  // ── Category chips
  Widget _buildCategoryPicker(BudgetViewModel vm) {
    final all = vm.categories
        .where((c) => c.type == TransactionType.expense && !c.isSubCategory)
        .toList();

    if (all.isEmpty) {
      return Text(
        'Create an expense category first'.tr(context),
        style: TextStyle(fontSize: 13, color: AppTheme.textSecondary(context)),
      );
    }

    final allPlanned = all.every(
      (c) =>
          c.id == _selectedCategoryId ||
          vm.isPlannedForCycle(
            c.id,
            _selectedCycle,
            exceptBudgetId: widget.existing?.id,
          ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: all.map((c) => _categoryChip(c, vm)).toList(),
        ),
        if (allPlanned && _selectedCategoryId == null) ...[
          const SizedBox(height: 8),
          Text(
            '${'Every category already has a plan for'.tr(context)} ${_selectedCycle.label}',
            style: TextStyle(fontSize: 12, color: AppTheme.textSecondary(context)),
          ),
        ],
      ],
    );
  }

  Widget _categoryChip(Category c, BudgetViewModel vm) {
    final planned = vm.isPlannedForCycle(
      c.id,
      _selectedCycle,
      exceptBudgetId: widget.existing?.id,
    );
    final selected = _selectedCategoryId == c.id;
    final disabled = planned && !selected;

    final color = c.colorValue != null
        ? Color(c.colorValue!)
        : AppTheme.accentOf(context);
    final icon = c.iconCodePoint != null
        ? iconDataFromCodePoint(c.iconCodePoint!)
        : Icons.label;

    return InkWell(
      onTap: disabled
          ? null
          : () => setState(() {
                _selectedCategoryId = c.id;
                _categoryError = false;
                _initSubControllers(vm);
              }),
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? color : AppTheme.softSurfaceOf(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? color : AppTheme.borderOf(context),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected
                  ? Colors.white
                  : disabled
                      ? AppTheme.textSecondary(context)
                      : color,
            ),
            const SizedBox(width: 6),
            Text(
              c.name,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.bold : FontWeight.w600,
                color: selected
                    ? Colors.white
                    : disabled
                        ? AppTheme.textSecondary(context)
                        : AppTheme.textPrimary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickAmounts() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _quickAmounts.map((amt) {
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: OutlinedButton(
              onPressed: () {
                _amountController.text = amt.toString();
                _recalculateTotalFromSubs();
              },
              style: OutlinedButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                side: BorderSide(color: AppTheme.borderOf(context)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                '৳${formatAmount(amt.toDouble())}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary(context),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSubcategoriesSection(List<Category> subCats, BudgetViewModel vm) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _sectionLabel('SUBCATEGORY BREAKDOWN'.tr(context)),
            Text(
              'Total: ৳${formatAmount(_totalSubcategoriesAmount)}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppTheme.accentOf(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppTheme.softSurfaceOf(context),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.borderOf(context)),
          ),
          child: Column(
            children: subCats.map((sub) {
              final ctrl = _subControllers[sub.id];
              if (ctrl == null) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        sub.name,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.textPrimary(context),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 110,
                      child: TextFormField(
                        controller: ctrl,
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                        ],
                        style: const TextStyle(fontSize: 13),
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 8),
                          hintText: '0',
                          prefixText: '৳ ',
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  List<String> _hintLines(BudgetViewModel vm, context) {
    if (_selectedCategoryId == null) return [];
    final lines = <String>[];
    final cat = vm.categoryById(_selectedCategoryId!);
    final prev = vm.spentPreviousMonth(_selectedCategoryId!, _selectedCycle.start);
    if (prev > 0) {
      lines.add(
          '${cat?.name ?? 'Category'} spent ৳${formatAmount(prev)} in previous cycle');
    }
    return lines;
  }

  Widget _buildHints(BudgetViewModel vm, context) {
    final lines = _hintLines(vm, context);
    if (lines.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.primary.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: lines
            .map((l) => Row(
                  children: [
                    const Icon(Icons.info_outline, size: 14, color: AppTheme.primary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        l,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.primary,
                        ),
                      ),
                    ),
                  ],
                ))
            .toList(),
      ),
    );
  }

  String _trimAmount(double val) {
    if (val == val.roundToDouble()) {
      return val.toInt().toString();
    }
    return val.toStringAsFixed(2);
  }

  void _submit() async {
    if (_selectedCategoryId == null) {
      setState(() => _categoryError = true);
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    final vm = context.read<BudgetViewModel>();
    final amount = double.parse(_amountController.text.trim());
    final note = _noteController.text.trim();

    // Find matching persisted cycle id if any
    String? matchedCycleId;
    for (final c in vm.persistedCycles) {
      final range = BudgetCycleService.fromPersistedCycle(c);
      if (range.start == _selectedCycle.start) {
        matchedCycleId = c.id;
        break;
      }
    }

    // 1. Save top-level budget
    final budget = Budget(
      id: widget.existing?.id ?? const Uuid().v4(),
      categoryId: _selectedCategoryId!,
      year: _selectedCycle.start.year,
      month: _selectedCycle.start.month,
      amount: amount,
      note: note.isEmpty ? null : note,
      cycleId: matchedCycleId,
    );
    await vm.saveBudget(budget);

    // 2. Save subcategory budgets if any
    final subCats = vm.subCategoriesFor(_selectedCategoryId!);
    if (subCats.isNotEmpty) {
      for (final sub in subCats) {
        final ctrl = _subControllers[sub.id];
        if (ctrl == null) continue;
        final subAmt = double.tryParse(ctrl.text.trim()) ?? 0;
        if (subAmt > 0) {
          // Check if sub-budget already exists
          final existingSubBudgets =
              vm.subBudgetsForParent(_selectedCategoryId!, _selectedCycle.start);
          Budget? existingSub;
          try {
            existingSub = existingSubBudgets.firstWhere((b) => b.categoryId == sub.id);
          } catch (_) {}

          final subBudget = Budget(
            id: existingSub?.id ?? const Uuid().v4(),
            categoryId: sub.id,
            year: _selectedCycle.start.year,
            month: _selectedCycle.start.month,
            amount: subAmt,
            cycleId: matchedCycleId,
          );
          await vm.saveBudget(subBudget);
        }
      }
    }

    if (!mounted) return;
    Navigator.pop(context);
  }
}
