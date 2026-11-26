import 'package:expense_tracker/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

import '../../../../data/services/notification_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_snackbar.dart';

/// Modal bottom sheet allowing the user to configure daily reminder notifications.
class ReminderSettingsSheet extends StatefulWidget {
  const ReminderSettingsSheet({super.key});

  @override
  State<ReminderSettingsSheet> createState() => _ReminderSettingsSheetState();
}

class _ReminderSettingsSheetState extends State<ReminderSettingsSheet> {
  final _service = NotificationService.instance;

  late bool _enabled;
  late TimeOfDay _time;
  late int _messageIndex;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _enabled = _service.isReminderEnabled;
    _time = _service.reminderTime;
    _messageIndex = _service.messageIndex;
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppTheme.primary,
              onPrimary: Colors.white,
              onSurface: AppTheme.primaryDark,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() => _time = picked);
    }
  }

  Future<void> _sendTestNotification() async {
    await _service.showTestNotification(presetIndex: _messageIndex);
    if (!mounted) return;
    showAppSnackBar(
      context,
      'Test notification sent! Check your notification bar.'.tr(context),
      tone: AppSnackBarTone.success,
      icon: Icons.notifications_active_outlined,
    );
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    await _service.updateSettings(
      enabled: _enabled,
      hour: _time.hour,
      minute: _time.minute,
      messageIndex: _messageIndex,
    );
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    showAppSnackBar(
      context,
      _enabled
          ? 'Reminder scheduled daily for ${_formatTimeOfDay(_time)}'.tr(
              context,
            )
          : 'Daily reminders turned off'.tr(context),
      tone: _enabled ? AppSnackBarTone.success : AppSnackBarTone.info,
      icon: _enabled
          ? Icons.notifications_active_outlined
          : Icons.notifications_off_outlined,
      messenger: messenger,
    );
  }

  String _formatTimeOfDay(TimeOfDay tod) {
    final hour = tod.hourOfPeriod == 0 ? 12 : tod.hourOfPeriod;
    final minute = tod.minute.toString().padLeft(2, '0');
    final period = tod.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    final activePreset =
        NotificationService.messagePresets[_messageIndex.clamp(
          0,
          NotificationService.messagePresets.length - 1,
        )];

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
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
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

                  // ── Header
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: AppTheme.softSurfaceOf(context),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(
                          Icons.notifications_active_outlined,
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
                              'Daily Reminder'.tr(context),
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textPrimary(context),
                              ),
                            ),
                            Text(
                              'Get reminded to record your daily spending'.tr(
                                context,
                              ),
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
                        icon: Icon(
                          Icons.close,
                          color: AppTheme.textSecondary(context),
                          size: 22,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // ── Switch Card
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.softSurfaceOf(context),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.borderOf(context)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Enable Reminder'.tr(context),
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textPrimary(context),
                              ),
                            ),
                            Text(
                              'Receive a notification once every day'.tr(
                                context,
                              ),
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppTheme.textSecondary(context),
                              ),
                            ),
                          ],
                        ),
                        Switch.adaptive(
                          value: _enabled,
                          onChanged: (v) => setState(() => _enabled = v),
                          activeColor: AppTheme.accentOf(context),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  if (_enabled) ...[
                    // ── Time Picker Card
                    InkWell(
                      onTap: _pickTime,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.all(14),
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
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: AppTheme.softSurfaceOf(context),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Icons.access_time_outlined,
                                color: AppTheme.accentOf(context),
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Reminder Time'.tr(context),
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.textPrimary(context),
                                    ),
                                  ),
                                  Text(
                                    'Tap to change time'.tr(context),
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: AppTheme.textSecondary(context),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.softSurfaceOf(context),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: AppTheme.isDark(context)
                                      ? const Color(0xFF3E6B4C)
                                      : AppTheme.primaryLighter,
                                ),
                              ),
                              child: Text(
                                _formatTimeOfDay(_time),
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.accentOf(context),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // ── Message Presets
                    _sectionLabel('NOTIFICATION MESSAGE STYLE'.tr(context)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: List.generate(
                        NotificationService.messagePresets.length,
                        (index) {
                          final preset =
                              NotificationService.messagePresets[index];
                          final isSelected = _messageIndex == index;
                          return InkWell(
                            onTap: () => setState(() => _messageIndex = index),
                            borderRadius: BorderRadius.circular(12),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppTheme.primary
                                    : AppTheme.softSurfaceOf(context),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isSelected
                                      ? AppTheme.primary
                                      : AppTheme.isDark(context)
                                      ? const Color(0xFF3E6B4C)
                                      : AppTheme.primaryLighter,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    preset.emoji,
                                    style: const TextStyle(fontSize: 14),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    preset.label,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: isSelected
                                          ? Colors.white
                                          : AppTheme.accentOf(context),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),

                    // ── Live Notification Banner Preview
                    _sectionLabel('PREVIEW IN STATUS BAR'.tr(context)),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E293B), // Dark system style
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 18,
                                height: 18,
                                decoration: BoxDecoration(
                                  color: AppTheme.primary,
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: const Icon(
                                  Icons.account_balance_wallet,
                                  color: Colors.white,
                                  size: 11,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'My Money'.tr(context),
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF94A3B8),
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Text(
                                '·',
                                style: TextStyle(color: Color(0xFF94A3B8)),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Daily Reminder'.tr(context),
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF94A3B8),
                                ),
                              ),
                              const Spacer(),
                              Text(
                                'now'.tr(context),
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            activePreset.title,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            activePreset.body,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFFCBD5E1),
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // ── Test notification button
                    OutlinedButton.icon(
                      onPressed: _sendTestNotification,
                      icon: const Icon(Icons.send_outlined, size: 16),
                      label: Text('Send Test Notification Now'.tr(context)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.accentOf(context),
                        side: BorderSide(
                          color: AppTheme.isDark(context)
                              ? const Color(0xFF3E6B4C)
                              : AppTheme.primaryLight,
                        ),
                        minimumSize: const Size(double.infinity, 42),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),

                  // ── Save Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _save,
                      child: _isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text('Save Settings'.tr(context)),
                    ),
                  ),
                ],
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
        letterSpacing: 1.0,
        color: AppTheme.textSecondary(context),
      ),
    );
  }
}
