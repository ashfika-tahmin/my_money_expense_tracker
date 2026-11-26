import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:expense_tracker/l10n/app_localizations.dart';
import '../../../../domain/models/budget.dart';
import '../../../../domain/models/category.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/icon_utils.dart';
import '../view_models/budget_view_model.dart';

/// Bottom sheet to add or edit a monthly budget plan.
class AddBudgetSheet extends StatefulWidget {
  const AddBudgetSheet({
    super.key,
    this.existing,
    this.initialCategoryId,
    this.initialMonth,
  });

  /// Budget being edited (null when creating).
  final Budget? existing;

  /// Pre-selects a category (used by the "Plan" shortcuts).
  final String? initialCategoryId;

  /// Pre-selects a planning month (defaults to the page's selected month).
  final DateTime? initialMonth;

  @override
  State<AddBudgetSheet> createState() => _AddBudgetSheetState();
}

class _AddBudgetSheetState extends State<AddBudgetSheet> {
  static const _monthShort = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static const _quickAmounts = [1000, 5000, 10000, 25000, 50000];

  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  final Map<String, TextEditingController> _subControllers = {};

  late DateTime _selectedMonth;
  String? _selectedCategoryId;
  bool _categoryError = false;

  @override
  void initState() {
    super.initState();
    final vm = context.read<BudgetViewModel>();
    final existing = widget.existing;

    if (existing != null) {
      _selectedMonth = DateTime(existing.year, existing.month);
      _selectedCategoryId = existing.categoryId;
      _amountController.text = _trimAmount(existing.amount);
      _noteController.text = existing.note ?? '';
    } else {
      _selectedMonth = widget.initialMonth ?? vm.selectedMonth;
      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month);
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
        vm.subBudgetsForParent(_selectedCategoryId!, _selectedMonth);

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

  String get _monthLabel => '${_monthShort[_selectedMonth.month - 1]} ${_selectedMonth.year}';

  @override
  Widget build(BuildContext context) {
    final vm = context.read<BudgetViewModel>();

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.cardOf(context),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
                              '${'Planning for'.tr(context)} $_monthLabel',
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

                  // ── Month chooser
                  _sectionLabel('PLAN MONTH'.tr(context)),
                  const SizedBox(height: 6),
                  _buildMonthChips(),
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
                  _sectionLabel('MONTHLY LIMIT'.tr(context)),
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

  // ── Month chips (This Month / Next Month / other)
  Widget _buildMonthChips() {
    final now = DateTime.now();
    final current = DateTime(now.year, now.month);
    final next = DateTime(now.year, now.month + 1);

    final chips = <({String title, String subtitle, DateTime month})>[
      (
        title: 'This Month'.tr(context),
        subtitle: '${_monthShort[current.month - 1]} ${current.year}',
        month: current,
      ),
      (
        title: 'Next Month'.tr(context),
        subtitle: '${_monthShort[next.month - 1]} ${next.year}',
        month: next,
      ),
    ];

    final isPicked =
        _sameMonth(_selectedMonth, current) || _sameMonth(_selectedMonth, next);
    if (!isPicked) {
      chips.add((
        title: _monthLabel,
        subtitle: 'Other month'.tr(context),
        month: _selectedMonth,
      ));
    }

    return Row(
      children: [
        for (var i = 0; i < chips.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: _ChoiceChip(
              title: chips[i].title,
              subtitle: chips[i].subtitle,
              isSelected: _sameMonth(_selectedMonth, chips[i].month),
              onTap: () => _changeMonth(chips[i].month),
            ),
          ),
        ],
      ],
    );
  }

  bool _sameMonth(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month;

  void _changeMonth(DateTime month) {
    final vm = context.read<BudgetViewModel>();
    setState(() {
      _selectedMonth = DateTime(month.year, month.month);
      // A category already planned in the new month cannot be picked again.
      if (_selectedCategoryId != null &&
          vm.isPlanned(
            _selectedCategoryId!,
            _selectedMonth,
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
          vm.isPlanned(
            c.id,
            _selectedMonth,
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
            '${'Every category already has a plan for'.tr(context)} $_monthLabel',
            style: TextStyle(fontSize: 12, color: AppTheme.textSecondary(context)),
          ),
        ],
      ],
    );
  }

  Widget _categoryChip(Category c, BudgetViewModel vm) {
    final planned = vm.isPlanned(
      c.id,
      _selectedMonth,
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
                fontWeight: FontWeight.w600,
                color: selected
                    ? Colors.white
                    : disabled
                        ? AppTheme.textSecondary(context)
                        : AppTheme.textPrimary(context),
              ),
            ),
            if (disabled) ...[
              const SizedBox(width: 4),
              Icon(Icons.check_circle, size: 13, color: Colors.grey.shade400),
            ],
          ],
        ),
      ),
    );
  }

  // ── Quick amounts
  Widget _buildQuickAmounts() {
    return Row(
      children: [
        Text(
          'Quick fill'.tr(context),
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: AppTheme.textSecondary(context),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final amount in _quickAmounts) ...[
                  if (amount != _quickAmounts.first) const SizedBox(width: 8),
                  InkWell(
                    onTap: () => setState(
                      () => _amountController.text = amount.toString(),
                    ),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppTheme.softSurfaceOf(context),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppTheme.borderOf(context)),
                      ),
                      child: Text(
                        '৳${formatAmount(amount.toDouble())}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.accentOf(context),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── Planning hints (spent so far / last month reference)
  List<String> _hintLines(BudgetViewModel vm, BuildContext context) {
    final lines = <String>[];
    final now = DateTime.now();
    final isCurrentMonth =
        _selectedMonth.year == now.year && _selectedMonth.month == now.month;
    final categoryId = _selectedCategoryId;
    if (categoryId == null) return lines;

    if (isCurrentMonth) {
      final spent = vm.spentInMonth(categoryId, _selectedMonth);
      if (spent > 0) {
        lines.add('৳${formatAmount(spent)} '
            '${'spent in this category so far'.tr(context)}');
      }
    }

    final lastMonth = vm.spentPreviousMonth(categoryId, _selectedMonth);
    if (lastMonth > 0) {
      lines.add('${'Last month you spent'.tr(context)} ৳${formatAmount(lastMonth)}');
      final typed = double.tryParse(_amountController.text);
      if (typed != null && typed > 0) {
        final diff = ((typed - lastMonth) / lastMonth) * 100;
        if (diff >= 5) {
          lines.add('${'Your plan is'.tr(context)} ${diff.round()}% '
              '${'higher than last month'.tr(context)}');
        } else if (diff <= -5) {
          lines.add('${'Your plan is'.tr(context)} ${diff.abs().round()}% '
              '${'lower than last month'.tr(context)}');
        }
      }
    }

    return lines;
  }

  Widget _buildHints(BudgetViewModel vm, BuildContext context) {
    final lines = _hintLines(vm, context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.softSurfaceOf(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderOf(context)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.history, size: 16, color: AppTheme.accentOf(context)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < lines.length; i++) ...[
                  if (i > 0) const SizedBox(height: 3),
                  Text(
                    lines[i],
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary(context),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _trimAmount(double v) {
    return v == v.roundToDouble()
        ? v.toStringAsFixed(0)
        : v.toString();
  }

  Widget _buildSubcategoriesSection(
      List<Category> subCats, BudgetViewModel vm) {
    final parentColor = _selectedCategoryColor(vm);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _sectionLabel('SUBCATEGORY LIMITS'.tr(context)),
            Text(
              '${subCats.length} ${'subcategories'.tr(context)}',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppTheme.textSecondary(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Set limits for each subcategory. The parent total calculates automatically.'
              .tr(context),
          style: TextStyle(
            fontSize: 12,
            color: AppTheme.textSecondary(context),
          ),
        ),
        const SizedBox(height: 12),

        // Subcategory input rows
        for (final sub in subCats) ...[
          _buildSubcategoryInputRow(sub, vm, parentColor),
          const SizedBox(height: 10),
        ],

        const SizedBox(height: 6),

        // Total Parent Budget display card
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: AppTheme.softSurfaceOf(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppTheme.accentOf(context).withValues(alpha: 0.25),
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppTheme.accentOf(context).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.calculate_outlined,
                    color: AppTheme.accentOf(context), size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total Parent Budget'.tr(context),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary(context),
                      ),
                    ),
                    Text(
                      'Combined limit of all subcategories'.tr(context),
                      style: TextStyle(
                          fontSize: 11.5, color: AppTheme.textSecondary(context)),
                    ),
                  ],
                ),
              ),
              Text(
                '৳${formatAmount(_totalSubcategoriesAmount)}',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.accentOf(context),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSubcategoryInputRow(
      Category sub, BudgetViewModel vm, Color parentColor) {
    final controller = _subControllers.putIfAbsent(
      sub.id,
      () => TextEditingController(),
    );
    final icon = sub.iconCodePoint != null
        ? iconDataFromCodePoint(sub.iconCodePoint!)
        : Icons.label_outline;
    final subColor =
        sub.colorValue != null ? Color(sub.colorValue!) : parentColor;

    final spentThisMonth =
        vm.spentInMonthForSubCategory(sub.id, _selectedMonth);
    final spentLastMonth =
        vm.spentPreviousMonthForSubCategory(sub.id, _selectedMonth);

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: AppTheme.cardOf(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderOf(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: subColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, color: subColor, size: 17),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sub.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
                if (spentThisMonth > 0)
                  Text(
                    '৳${formatAmount(spentThisMonth)} '
                    '${'spent this month'.tr(context)}',
                    style: TextStyle(
                        fontSize: 11, color: AppTheme.textSecondary(context)),
                  )
                else if (spentLastMonth > 0)
                  Text(
                    '৳${formatAmount(spentLastMonth)} '
                    '${'last month'.tr(context)}',
                    style: TextStyle(
                        fontSize: 11, color: AppTheme.textSecondary(context)),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 120,
            child: TextFormField(
              controller: controller,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary(context),
              ),
              decoration: InputDecoration(
                prefixText: '৳ ',
                prefixStyle: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textSecondary(context),
                ),
                hintText: '0',
                isDense: true,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: AppTheme.borderOf(context)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide:
                      BorderSide(color: AppTheme.accentOf(context), width: 1.5),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedCategoryId == null) {
      setState(() => _categoryError = true);
      return;
    }

    final vm = context.read<BudgetViewModel>();
    final note = _noteController.text.trim();
    final parentAmount = double.parse(_amountController.text);

    final subCats = vm.subCategoriesFor(_selectedCategoryId!);
    final subAmounts = <String, double>{};

    for (final sub in subCats) {
      final ctrl = _subControllers[sub.id];
      if (ctrl != null) {
        final amt = double.tryParse(ctrl.text.trim());
        if (amt != null && amt > 0) {
          subAmounts[sub.id] = amt;
        }
      }
    }

    final parentBudget = Budget(
      id: widget.existing?.id ?? const Uuid().v4(),
      categoryId: _selectedCategoryId!,
      year: _selectedMonth.year,
      month: _selectedMonth.month,
      amount: parentAmount,
      note: note.isEmpty ? null : note,
    );

    if (subCats.isNotEmpty) {
      vm.saveBudgetWithSubcategories(
        parentBudget: parentBudget,
        subcategoryAmounts: subAmounts,
      );
    } else {
      vm.saveBudget(parentBudget);
    }

    Navigator.pop(context);
  }
}

/// Selectable pill used for month and quick choices.
class _ChoiceChip extends StatelessWidget {
  const _ChoiceChip({
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primary : AppTheme.softSurfaceOf(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppTheme.primary : AppTheme.borderOf(context),
          ),
        ),
        child: Column(
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: isSelected ? Colors.white : AppTheme.textPrimary(context),
              ),
            ),
            const SizedBox(height: 1),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
                color: isSelected ? Colors.white70 : AppTheme.textSecondary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
