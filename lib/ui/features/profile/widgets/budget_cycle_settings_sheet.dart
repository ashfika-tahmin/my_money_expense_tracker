import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../../data/repositories/budget_cycle_repository.dart';
import '../../../../data/services/budget_cycle_service.dart';
import '../../../../data/services/profile_settings_service.dart';
import '../../../../domain/models/budget_cycle.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../budgets/view_models/budget_view_model.dart';
import '../../home/view_models/home_view_model.dart';

/// Modal bottom sheet for configuring the 3 Budget Cycle modes.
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
                        // ── Segmented cycle mode selector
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
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppTheme.softSurfaceOf(context),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: CycleMode.values.map((mode) {
          final isSelected = _selectedMode == mode;
          return Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() => _selectedMode = mode);
                if (mode == CycleMode.salaryTriggered) {
                  _switchToSalaryMode();
                } else if (mode == CycleMode.custom) {
                  _switchToCustomMode();
                }
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppTheme.primary
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: AppTheme.primary.withValues(alpha: 0.3),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  mode.shortLabel.tr(context),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.w500,
                    color: isSelected
                        ? Colors.white
                        : AppTheme.textSecondary(context),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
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
            separatorBuilder: (_, _) => const SizedBox(height: 8),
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
