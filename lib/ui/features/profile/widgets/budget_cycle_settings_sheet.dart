import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../../data/repositories/budget_cycle_repository.dart';
import '../../../../data/services/budget_cycle_service.dart';
import '../../../../data/services/database_service.dart';
import '../../../../data/services/profile_settings_service.dart';
import '../../../../domain/models/budget_cycle.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../budgets/view_models/budget_view_model.dart';
import '../../home/view_models/home_view_model.dart';

/// Modal bottom sheet for configuring the 3 Budget Cycle modes with Glass UI tabs.
class BudgetCycleSettingsSheet extends StatefulWidget {
  const BudgetCycleSettingsSheet({super.key});

  @override
  State<BudgetCycleSettingsSheet> createState() =>
      _BudgetCycleSettingsSheetState();
}

class _BudgetCycleSettingsSheetState extends State<BudgetCycleSettingsSheet> {
  final _settings = ProfileSettingsService.instance;
  final _cycleRepo = BudgetCycleRepository();

  late CycleMode _selectedMode;
  late int _startDay;
  List<BudgetCycle> _cycles = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _selectedMode = _settings.cycleMode;
    _startDay = _settings.fixedCycleStartDay;
    _loadCycles();
  }

  Future<void> _loadCycles() async {
    final list = await _cycleRepo.getAllCycles();
    if (!mounted) return;
    setState(() {
      _cycles = list;
      _loading = false;
    });
  }

  Future<void> _generateDummyData() async {
    final db = await DatabaseService.instance.database;
    final now = DateTime.now();

    // 1. Insert custom budget cycles
    final cycle1Id = const Uuid().v4();
    final cycle2Id = const Uuid().v4();

    final c1Start = now.subtract(const Duration(days: 45));
    final c1End = now.subtract(const Duration(days: 16));
    final c2Start = now.subtract(const Duration(days: 15));

    await db.insert(
      'budget_cycles',
      {
        'id': cycle1Id,
        'mode': 'custom',
        'start_date': c1Start.millisecondsSinceEpoch,
        'end_date': c1End.millisecondsSinceEpoch,
        'fixed_start_day': null,
        'is_active': 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    await db.insert(
      'budget_cycles',
      {
        'id': cycle2Id,
        'mode': 'custom',
        'start_date': c2Start.millisecondsSinceEpoch,
        'end_date': null,
        'fixed_start_day': null,
        'is_active': 1,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    // 2. Insert dummy transactions (Income & Expense)
    final txs = [
      {
        'id': const Uuid().v4(),
        'amount': 60000.0,
        'type': 'income',
        'category_id': 'inc_salary',
        'sub_category_id': 'inc_salary_basic',
        'date': c1Start.add(const Duration(days: 2)).millisecondsSinceEpoch,
        'note': 'Monthly Salary (Cycle 1)',
      },
      {
        'id': const Uuid().v4(),
        'amount': 18000.0,
        'type': 'expense',
        'category_id': 'exp_house',
        'sub_category_id': 'exp_house_rent',
        'date': c1Start.add(const Duration(days: 5)).millisecondsSinceEpoch,
        'note': 'House Rent (Cycle 1)',
      },
      {
        'id': const Uuid().v4(),
        'amount': 8500.0,
        'type': 'expense',
        'category_id': 'exp_house',
        'sub_category_id': 'exp_house_grocery',
        'date': c1Start.add(const Duration(days: 10)).millisecondsSinceEpoch,
        'note': 'Monthly Grocery (Cycle 1)',
      },
      {
        'id': const Uuid().v4(),
        'amount': 65000.0,
        'type': 'income',
        'category_id': 'inc_salary',
        'sub_category_id': 'inc_salary_basic',
        'date': c2Start.add(const Duration(days: 1)).millisecondsSinceEpoch,
        'note': 'Monthly Salary (Cycle 2)',
      },
      {
        'id': const Uuid().v4(),
        'amount': 18000.0,
        'type': 'expense',
        'category_id': 'exp_house',
        'sub_category_id': 'exp_house_rent',
        'date': c2Start.add(const Duration(days: 3)).millisecondsSinceEpoch,
        'note': 'House Rent (Cycle 2)',
      },
      {
        'id': const Uuid().v4(),
        'amount': 9200.0,
        'type': 'expense',
        'category_id': 'exp_house',
        'sub_category_id': 'exp_house_grocery',
        'date': c2Start.add(const Duration(days: 6)).millisecondsSinceEpoch,
        'note': 'Grocery & Vegetables (Cycle 2)',
      },
      {
        'id': const Uuid().v4(),
        'amount': 3500.0,
        'type': 'expense',
        'category_id': 'exp_house',
        'sub_category_id': 'exp_house_bills',
        'date': c2Start.add(const Duration(days: 8)).millisecondsSinceEpoch,
        'note': 'Electricity & Gas Bill',
      },
    ];

    for (final t in txs) {
      await db.insert('transactions', t,
          conflictAlgorithm: ConflictAlgorithm.replace);
    }

    // 3. Insert budgets for cycles
    await db.insert(
      'budgets',
      {
        'id': const Uuid().v4(),
        'category_id': 'exp_house',
        'year': c1Start.year,
        'month': c1Start.month,
        'amount': 30000.0,
        'note': 'House Budget Cycle 1',
        'cycle_id': cycle1Id,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    await db.insert(
      'budgets',
      {
        'id': const Uuid().v4(),
        'category_id': 'exp_house',
        'year': c2Start.year,
        'month': c2Start.month,
        'amount': 35000.0,
        'note': 'House Budget Cycle 2',
        'cycle_id': cycle2Id,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    if (!mounted) return;
    context.read<HomeViewModel>().init();
    context.read<BudgetViewModel>().init();
    await _loadCycles();
    showAppSnackBar(
      context,
      'Dummy test data and cycles generated successfully!',
      tone: AppSnackBarTone.success,
    );
  }

  Future<void> _saveFixedDay() async {
    await _settings.setCycleMode(CycleMode.fixedDay);
    await _settings.setFixedCycleStartDay(_startDay);
    if (!mounted) return;
    context.read<HomeViewModel>().onCycleSettingsChanged();
    context.read<BudgetViewModel>().init();
    Navigator.pop(context, true);
    showAppSnackBar(
      context,
      'Budget cycle set to fixed day ($_startDay)'.tr(context),
      tone: AppSnackBarTone.success,
    );
  }

  Future<void> _switchToFixedDayMode() async {
    await _settings.setCycleMode(CycleMode.fixedDay);
    if (!mounted) return;
    context.read<HomeViewModel>().onCycleSettingsChanged();
    setState(() => _selectedMode = CycleMode.fixedDay);
    showAppSnackBar(
      context,
      'Budget cycle mode set to "Fixed Day"'.tr(context),
      tone: AppSnackBarTone.success,
    );
  }

  Future<void> _switchToSalaryMode() async {
    await _settings.setCycleMode(CycleMode.salaryTriggered);
    if (!mounted) return;
    context.read<HomeViewModel>().onCycleSettingsChanged();
    setState(() => _selectedMode = CycleMode.salaryTriggered);
    showAppSnackBar(
      context,
      'Budget cycle mode set to "Salary Received"'.tr(context),
      tone: AppSnackBarTone.success,
    );
  }

  Future<void> _switchToCustomMode() async {
    await _settings.setCycleMode(CycleMode.custom);
    if (!mounted) return;
    context.read<HomeViewModel>().onCycleSettingsChanged();
    setState(() => _selectedMode = CycleMode.custom);
    showAppSnackBar(
      context,
      'Budget cycle mode set to "Custom Range"'.tr(context),
      tone: AppSnackBarTone.success,
    );
  }

  Future<void> _triggerSalaryReceived() async {
    final today = DateTime.now();
    // Guard against accidental double starts on the same day
    if (BudgetCycleService.startsOnSameDay(today, _cycles)) {
      showAppSnackBar(
        context,
        'A budget cycle has already started today!'.tr(context),
        tone: AppSnackBarTone.info,
        icon: Icons.warning_amber_rounded,
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Start New Budget Cycle?'.tr(ctx)),
        content: Text(
          'This will close the current cycle as of yesterday and start a new open cycle from today. Your previous cycle\'s budget limits will be copied.'
              .tr(ctx),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel'.tr(ctx)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
            ),
            child: Text('Start Cycle'.tr(ctx)),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final homeVm = context.read<HomeViewModel>();
    final budgetVm = context.read<BudgetViewModel>();

    final activeCycles = _cycles.where((c) => c.isActive).toList();
    final prevId = activeCycles.isNotEmpty ? activeCycles.first.id : null;

    try {
      final started = await homeVm.startNewSalaryCycle(today);
      if (!started) {
        if (!mounted) return;
        showAppSnackBar(
          context,
          'A cycle has already started today!'.tr(context),
          tone: AppSnackBarTone.info,
          icon: Icons.warning_amber_rounded,
        );
        return;
      }

      await _loadCycles();
      final newActive = _cycles.where((c) => c.isActive).toList();
      if (newActive.isNotEmpty) {
        await budgetVm.copyBudgetsToNewCycle(
          previousCycleId: prevId,
          newCycleId: newActive.first.id,
          toYear: today.year,
          toMonth: today.month,
        );
      }

      if (!mounted) return;
      showAppSnackBar(
        context,
        'New budget cycle started from today!'.tr(context),
        tone: AppSnackBarTone.success,
      );
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        'Failed to start new budget cycle: $e'.tr(context),
        tone: AppSnackBarTone.error,
      );
    }
  }

  Future<void> _addCustomCycle() async {
    final sorted = [..._cycles]
      ..sort((a, b) => a.startDate.compareTo(b.startDate));

    DateTime defaultStart = DateTime.now();
    DateTime defaultEnd = defaultStart.add(const Duration(days: 30));

    if (sorted.isNotEmpty) {
      final last = sorted.last;
      if (last.endDate != null) {
        defaultStart = BudgetCycleService.nextCustomStart(last.endDate!);
        defaultEnd = BudgetCycleService.nextCustomEnd(last.startDate, last.endDate!);
      }
    }

    DateTime start = defaultStart;
    DateTime end = defaultEnd;

    final result = await showDialog<DateTimeRange>(
      context: context,
      builder: (ctx) {
        DateTime s = start;
        DateTime e = end;
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            final overlapping =
                BudgetCycleService.overlapping(s, e, _cycles);
            final isValid = BudgetCycleService.isValidRange(s, e);

            return AlertDialog(
              title: Text('New Custom Cycle'.tr(ctx)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ListTile(
                      title: Text('Start Date'.tr(ctx)),
                      subtitle: Text(DateFormat('d MMM yyyy').format(s)),
                      trailing: const Icon(Icons.calendar_today, size: 20),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: s,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2035),
                        );
                        if (picked != null) {
                          setDialogState(() {
                            s = picked;
                            if (e.isBefore(s)) {
                              e = s.add(const Duration(days: 30));
                            }
                          });
                        }
                      },
                    ),
                    ListTile(
                      title: Text('End Date'.tr(ctx)),
                      subtitle: Text(DateFormat('d MMM yyyy').format(e)),
                      trailing: const Icon(Icons.event, size: 20),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: e.isAfter(s) ? e : s,
                          firstDate: s,
                          lastDate: DateTime(2035),
                        );
                        if (picked != null) {
                          setDialogState(() => e = picked);
                        }
                      },
                    ),
                    if (!isValid)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          'End date must be after or on start date.'
                              .tr(ctx),
                          style: const TextStyle(color: Colors.red, fontSize: 12),
                        ),
                      ),
                    if (overlapping.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          'Dates overlap with existing cycles!'.tr(ctx),
                          style: const TextStyle(color: Colors.red, fontSize: 12),
                        ),
                      ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text('Cancel'.tr(ctx)),
                ),
                ElevatedButton(
                  onPressed: isValid && overlapping.isEmpty
                      ? () => Navigator.pop(ctx, DateTimeRange(start: s, end: e))
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                  ),
                  child: Text('Add'.tr(ctx)),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == null || !mounted) return;

    await _cycleRepo.openNewCycle(
      mode: CycleMode.custom,
      startDate: DateTime(result.start.year, result.start.month, result.start.day),
    );
    // Set the end date for custom cycle
    final active = await _cycleRepo.getActiveCycle();
    if (active != null) {
      await _cycleRepo.closeCycle(
        active.id,
        DateTime(result.end.year, result.end.month, result.end.day),
      );
    }

    await _loadCycles();
    if (!mounted) return;
    context.read<HomeViewModel>().onCycleSettingsChanged();
    showAppSnackBar(
      context,
      'Custom cycle created!'.tr(context),
      tone: AppSnackBarTone.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final previewRange = BudgetCycleService.fixedDayCurrent(_startDay);
    final hasGaps = BudgetCycleService.hasGaps(_cycles);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      decoration: BoxDecoration(
        color: AppTheme.cardOf(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Budget Cycle Settings'.tr(context),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      padding: const EdgeInsets.all(18),
                      children: [
                        // ── Segmented cycle mode selector (Glass UI)
                        _buildModeSelector(),
                        const SizedBox(height: 20),

                        // ── Mode 1: Fixed Day
                        if (_selectedMode == CycleMode.fixedDay) ...[
                          _buildFixedDaySection(previewRange),
                        ],

                        // ── Mode 2: Salary Received
                        if (_selectedMode == CycleMode.salaryTriggered) ...[
                          _buildSalarySection(),
                        ],

                        // ── Mode 3: Custom Range
                        if (_selectedMode == CycleMode.custom) ...[
                          _buildCustomSection(hasGaps),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModeSelector() {
    final modes = [
      (mode: CycleMode.fixedDay, label: 'Fixed Day'.tr(context), icon: Icons.calendar_today_rounded),
      (mode: CycleMode.salaryTriggered, label: 'Salary'.tr(context), icon: Icons.account_balance_wallet_rounded),
      (mode: CycleMode.custom, label: 'Custom'.tr(context), icon: Icons.date_range_rounded),
    ];

    const inset = 4.0;
    final activeIndex = modes.indexWhere((m) => m.mode == _selectedMode);
    final accent = AppTheme.primary;
    final muted = AppTheme.textSecondary(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final tabWidth = (constraints.maxWidth - inset * 2) / modes.length;

        return Container(
          height: 50,
          padding: const EdgeInsets.all(inset),
          decoration: BoxDecoration(
            color: AppTheme.softSurfaceOf(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppTheme.borderOf(context).withValues(alpha: 0.6),
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Stack(
              children: [
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 380),
                  curve: const Cubic(0.34, 1.28, 0.64, 1.0),
                  left: inset + activeIndex * tabWidth,
                  top: inset,
                  bottom: inset,
                  width: tabWidth,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 320),
                    curve: Curves.easeOutCubic,
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: accent.withValues(alpha: 0.32),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (final tab in modes)
                      Expanded(
                        child: _ModeTab(
                          label: tab.label,
                          icon: tab.icon,
                          isSelected: tab.mode == _selectedMode,
                          mutedColor: muted,
                          onTap: () {
                            HapticFeedback.selectionClick().ignore();
                            setState(() => _selectedMode = tab.mode);
                            if (tab.mode == CycleMode.fixedDay) {
                              _switchToFixedDayMode();
                            } else if (tab.mode == CycleMode.salaryTriggered) {
                              _switchToSalaryMode();
                            } else if (tab.mode == CycleMode.custom) {
                              _switchToCustomMode();
                            }
                          },
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFixedDaySection(CycleDateRange preview) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Cycle Starts On Day of Month'.tr(context),
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary(context),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Select the day each month your pay period begins. Cycles automatically run until the day before the next period starts.'
              .tr(context),
          style: TextStyle(
            fontSize: 13,
            color: AppTheme.textSecondary(context),
            height: 1.4,
          ),
        ),
        const SizedBox(height: 18),

        // Day slider & selector
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.cardOf(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.borderOf(context)),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Start Day:'.tr(context),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Day $_startDay',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
              Slider(
                value: _startDay.toDouble(),
                min: 1,
                max: 31,
                divisions: 30,
                activeColor: AppTheme.primary,
                label: '$_startDay',
                onChanged: (val) {
                  setState(() => _startDay = val.round());
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Live preview box
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppTheme.primary.withValues(alpha: 0.25),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.date_range,
                    size: 18,
                    color: AppTheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Current Cycle Preview'.tr(context),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                preview.label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary(context),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Note: If a month has fewer days (e.g. 28/29 in Feb, 30 in Apr), it automatically clamps to that month\'s last day.'
                    .tr(context),
                style: TextStyle(
                  fontSize: 12,
                  color: AppTheme.textSecondary(context),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: _saveFixedDay,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(
              'Save Fixed Day Setting'.tr(context),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSalarySection() {
    final active = _cycles.where((c) => c.isActive).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Starts When Salary Arrives'.tr(context),
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary(context),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Start a cycle whenever you receive your paycheck. The previous cycle is closed and its budget limits are copied over automatically.'
              .tr(context),
          style: TextStyle(
            fontSize: 13,
            color: AppTheme.textSecondary(context),
            height: 1.4,
          ),
        ),
        const SizedBox(height: 18),

        // Active cycle card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.cardOf(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.borderOf(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(
                      color: Colors.green,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Active Open Cycle'.tr(context),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                active.isNotEmpty
                    ? BudgetCycleService.fromPersistedCycle(active.first).label
                    : 'No open cycle yet. Tap "Salary Received" to start!'.tr(context),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary(context),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Big "Salary Received" Action Button
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton.icon(
            onPressed: _triggerSalaryReceived,
            icon: const Icon(Icons.account_balance_wallet_rounded),
            label: Text(
              'Salary Received'.tr(context),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 2,
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Tip: Adding an income transaction with category "Salary" will also automatically offer to start a new cycle.'
              .tr(context),
          style: TextStyle(
            fontSize: 12,
            color: AppTheme.textSecondary(context),
            fontStyle: FontStyle.italic,
          ),
        ),
      ],
    );
  }

  Widget _buildCustomSection(bool hasGaps) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Custom Budget Cycles'.tr(context),
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary(context),
              ),
            ),
            OutlinedButton.icon(
              onPressed: _addCustomCycle,
              icon: const Icon(Icons.add, size: 16),
              label: Text('Add Cycle'.tr(context)),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.primary,
                side: const BorderSide(color: AppTheme.primary),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Manually set your own start and end dates. Date ranges cannot overlap.'
              .tr(context),
          style: TextStyle(
            fontSize: 13,
            color: AppTheme.textSecondary(context),
          ),
        ),
        const SizedBox(height: 12),

        // 🧪 Generate Dummy Test Data Button
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _generateDummyData,
            icon: const Icon(Icons.bug_report_outlined, color: AppTheme.primary),
            label: const Text('🧪 Generate Dummy Test Data & Cycles'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.primary,
              side: const BorderSide(color: AppTheme.primary),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),

        if (hasGaps) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.amber.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.amber.shade400),
            ),
            child: Row(
              children: [
                Icon(Icons.warning_amber_rounded,
                    color: Colors.amber.shade900, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Warning: There are gaps between your cycles. Transactions in gaps are shown under "Unassigned".'
                        .tr(context),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Colors.amber.shade900,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),

        if (_cycles.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: Text(
                'No custom cycles defined yet. Tap "Add Cycle" to create one.'
                    .tr(context),
                style: TextStyle(
                  color: AppTheme.textSecondary(context),
                  fontSize: 13,
                ),
              ),
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _cycles.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (ctx, index) {
              final c = _cycles[index];
              final label = BudgetCycleService.fromPersistedCycle(c).label;
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: AppTheme.cardOf(context),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.borderOf(context)),
                ),
                child: Row(
                  children: [
                    Icon(
                      c.isActive ? Icons.check_circle : Icons.event_available,
                      color: c.isActive ? Colors.green : Colors.grey,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        label,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary(context),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline,
                          size: 18, color: Colors.red),
                      onPressed: () async {
                        await _cycleRepo.deleteCycle(c.id);
                        await _loadCycles();
                        if (mounted) {
                          context.read<HomeViewModel>().onCycleSettingsChanged();
                        }
                      },
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}

/// Glass UI Tab for Mode Selector
class _ModeTab extends StatelessWidget {
  const _ModeTab({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.mutedColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final Color mutedColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: isSelected,
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: AnimatedScale(
            scale: isSelected ? 1.0 : 0.94,
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  color: isSelected ? Colors.white : mutedColor,
                  size: 16,
                ),
                const SizedBox(width: 4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.visible,
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                    color: isSelected ? Colors.white : mutedColor,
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
