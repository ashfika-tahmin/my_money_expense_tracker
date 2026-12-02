import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../../../../data/services/biometric_service.dart';
import '../../../../data/services/export_service.dart';
import '../../../../data/services/notification_service.dart';
import '../../../../data/services/profile_settings_service.dart';
import '../../../../domain/models/budget_cycle.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/theme/app_settings_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/number_format.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../transactions/widgets/export_sheet.dart';
import '../widgets/budget_cycle_settings_sheet.dart';

/// Profile & Settings screen, opened from the avatar on the Home page.
class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  final _settings = ProfileSettingsService.instance;
  final _notifications = NotificationService.instance;
  final _imagePicker = ImagePicker();

  late String _name;
  late String _email;
  late String _currencyCode;
  late CycleMode _cycleMode;
  late int _fixedCycleStartDay;
  late NumberFormatStyle _numberFormat;
  late bool _biometrics;
  /// True while the biometric toggle prompt is in flight (blocks re-entry).
  bool _biometricBusy = false;
  late String _appearance;
  late String _languageCode;
  late String? _imagePath;
  late String? _lastSync;
  late bool _reminderEnabled;

  @override
  void initState() {
    super.initState();
    _name = _settings.displayName;
    _email = _settings.email;
    _currencyCode = _settings.currencyCode;
    _cycleMode = _settings.cycleMode;
    _fixedCycleStartDay = _settings.fixedCycleStartDay;
    _numberFormat = _settings.numberFormat;
    _biometrics = _settings.biometricsEnabled;
    _appearance = _settings.appearance;
    _languageCode = _settings.languageCode;
    _imagePath = _settings.profileImagePath;
    _lastSync = _settings.lastSyncLabel;
    _reminderEnabled = _notifications.isReminderEnabled;
    _load();
  }

  Future<void> _load() async {
    await Future.wait([_settings.init(), _notifications.init()]);
    if (!mounted) return;
    setState(() {
      _name = _settings.displayName;
      _email = _settings.email;
      _currencyCode = _settings.currencyCode;
      _cycleMode = _settings.cycleMode;
      _fixedCycleStartDay = _settings.fixedCycleStartDay;
      _numberFormat = _settings.numberFormat;
      _biometrics = _settings.biometricsEnabled;
      _appearance = _settings.appearance;
      _languageCode = _settings.languageCode;
      _imagePath = _settings.profileImagePath;
      _lastSync = _settings.lastSyncLabel;
      _reminderEnabled = _notifications.isReminderEnabled;
    });
  }

  String get _initials {
    final parts = _name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'MM';
    return parts.length > 1
        ? '${parts.first[0]}${parts.last[0]}'.toUpperCase()
        : parts.first.substring(0, 1).toUpperCase();
  }

  String get _currencyDisplay =>
      ProfileSettingsService.currencies
          .where((c) => c.code == _currencyCode)
          .map((c) => c.display)
          .firstOrNull ??
      _currencyCode;

  String get _budgetCycleDisplay => switch (_cycleMode) {
        CycleMode.fixedDay => 'Day $_fixedCycleStartDay of month',
        CycleMode.salaryTriggered => 'Salary Received',
        CycleMode.custom => 'Custom Range',
      };

  String get _formatSample => AppNumberFormat.choices
      .firstWhere(
        (choice) => choice.style == _numberFormat,
        orElse: () => AppNumberFormat.choices.first,
      )
      .sample;

  String get _formatShortLabel => AppNumberFormat.choices
      .firstWhere(
        (choice) => choice.style == _numberFormat,
        orElse: () => AppNumberFormat.choices.first,
      )
      .label
      .split(' (')
      .first;

  String get _reminderSubtitle {
    final time = _notifications.reminderTime;
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    return '${'Scheduled ping at'.tr(context)} $hour:$minute ${time.period.name.toUpperCase()}';
  }

  String get _languageDisplay =>
      _languageCode == 'bn' ? 'Bangla'.tr(context) : 'English'.tr(context);

  // ── Profile photo ──────────────────────────────────────────────────────────

  Future<void> _pickProfileImage(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1024,
      );
      if (picked == null) return;

      final directory = await getApplicationDocumentsDirectory();
      final fileName = 'profile_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final target = File('${directory.path}/$fileName');
      await File(picked.path).copy(target.path);

      final previous = _settings.profileImagePath;
      await _settings.setProfileImagePath(target.path);
      if (previous != null && previous != target.path) {
        try {
          await File(previous).delete();
        } catch (_) {}
      }
      if (!mounted) return;
      setState(() => _imagePath = target.path);
      _toast('Profile photo updated'.tr(context));
    } catch (_) {
      _toast(
        'Could not load that photo. Please try again.'.tr(context),
        tone: AppSnackBarTone.error,
        icon: Icons.broken_image_outlined,
      );
    }
  }

  Future<void> _removePhoto() async {
    final previous = _settings.profileImagePath;
    await _settings.setProfileImagePath(null);
    if (previous != null) {
      try {
        await File(previous).delete();
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() => _imagePath = null);
    _toast('Profile photo removed'.tr(context));
  }

  void _showImageSourceSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.cardOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.camera_alt_outlined, color: _accentColor),
              title: Text('Take a photo'.tr(context)),
              onTap: () {
                Navigator.pop(ctx);
                _pickProfileImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: Icon(Icons.photo_library_outlined, color: _accentColor),
              title: Text('Choose from gallery'.tr(context)),
              onTap: () {
                Navigator.pop(ctx);
                _pickProfileImage(ImageSource.gallery);
              },
            ),
            if (_imagePath != null)
              ListTile(
                leading: const Icon(
                  Icons.delete_outline,
                  color: AppTheme.expenseColor,
                ),
                title: Text(
                  'Remove photo'.tr(context),
                  style: const TextStyle(color: AppTheme.expenseColor),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _removePhoto();
                },
              ),
          ],
        ),
      ),
    );
  }

  // ── Other actions ──────────────────────────────────────────────────────────

  Future<void> _editProfile() async {
    final nameController = TextEditingController(text: _name);
    final emailController = TextEditingController(text: _email);
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Edit Profile'.tr(context),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: 'Full name'.tr(context),
                prefixIcon: const Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: emailController,
              decoration: InputDecoration(
                labelText: 'Email address'.tr(context),
                prefixIcon: const Icon(Icons.email_outlined),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel'.tr(context)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Save'.tr(context)),
          ),
        ],
      ),
    );
    if (saved != true || !mounted) return;
    await _settings.setProfile(
      name: nameController.text,
      email: emailController.text,
    );
    if (!mounted) return;
    setState(() {
      _name = _settings.displayName;
      _email = _settings.email;
    });
    _toast('Profile updated'.tr(context));
  }

  Future<void> _pickCurrency() async {
    await _showPicker<String>(
      title: 'Default Currency'.tr(context),
      options: ProfileSettingsService.currencies.map((c) => c.code).toList(),
      selected: _currencyCode,
      label: (code) {
        final c = ProfileSettingsService.currencies.firstWhere(
          (item) => item.code == code,
        );
        return '${c.code}  ·  ${c.symbol}  ·  ${c.label}';
      },
      onSelected: (code) async {
        await _settings.setCurrency(code);
        if (!mounted) return;
        setState(() => _currencyCode = code);
      },
    );
  }

  Future<void> _pickCycle() async {
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const BudgetCycleSettingsSheet(),
    );
    if (!mounted) return;
    setState(() {
      _cycleMode = _settings.cycleMode;
      _fixedCycleStartDay = _settings.fixedCycleStartDay;
    });
  }

  Future<void> _pickNumberFormat() async {
    await _showPicker<NumberFormatStyle>(
      title: 'Number Formatting'.tr(context),
      options: AppNumberFormat.choices.map((c) => c.style).toList(),
      selected: _numberFormat,
      label: (style) => AppNumberFormat.choices
          .firstWhere((choice) => choice.style == style)
          .label,
      onSelected: (style) async {
        await _settings.setNumberFormat(style);
        if (!mounted) return;
        setState(() => _numberFormat = style);
      },
    );
  }

  Future<void> _pickLanguage() async {
    await _showPicker<String>(
      title: 'Language'.tr(context),
      options: ProfileSettingsService.languageCodes,
      selected: _languageCode,
      label: (code) =>
          code == 'bn' ? 'Bangla'.tr(context) : 'English'.tr(context),
      onSelected: (code) async {
        await context.read<AppSettingsController>().setLanguage(code);
        if (!mounted) return;
        setState(() => _languageCode = code);
      },
    );
  }

  Future<void> _showPicker<T>({
    required String title,
    required List<T> options,
    required T selected,
    required String Function(T) label,
    required Future<void> Function(T) onSelected,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.cardOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade400,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary(context),
                ),
              ),
              const SizedBox(height: 6),
              ...options.map(
                (option) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    label(option),
                    style: TextStyle(
                      fontSize: 14,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                  trailing: option == selected
                      ? const Icon(Icons.check_circle, color: AppTheme.primary)
                      : null,
                  onTap: () async {
                    await onSelected(option);
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _toggleBiometrics(bool value) async {
    if (_biometricBusy) return;
    // Captured before the first await so BuildContext is never used across
    // an async gap.
    final reason = value
        ? 'Authenticate to enable biometric lock'.tr(context)
        : 'Authenticate to disable biometric lock'.tr(context);
    setState(() => _biometricBusy = true);
    try {
      if (value) {
        final available =
            await BiometricService.instance.isBiometricAvailable();
        if (!available) {
          if (!mounted) return;
          _toast(
            'Biometrics not available on this device.'.tr(context),
            tone: AppSnackBarTone.error,
            icon: Icons.warning_amber_rounded,
          );
          return;
        }
      }

      final authenticated =
          await BiometricService.instance.authenticate(reason: reason);

      if (!authenticated) {
        if (!mounted) return;
        _toast(
          'Authentication failed.'.tr(context),
          tone: AppSnackBarTone.error,
          icon: Icons.lock_outline,
        );
        return;
      }

      // Persist even if the page was closed while the prompt was up — the
      // user asked for the change before navigating away.
      try {
        await _settings.setBiometrics(value);
      } catch (_) {
        if (!mounted) return;
        _toast(
          "Couldn't save that setting. Please try again.".tr(context),
          tone: AppSnackBarTone.error,
          icon: Icons.warning_amber_rounded,
        );
        return;
      }
      if (!mounted) return;
      setState(() => _biometrics = value);
      _toast(
        (value ? 'Biometric lock enabled' : 'Biometric lock disabled').tr(
          context,
        ),
        tone: value ? AppSnackBarTone.success : AppSnackBarTone.info,
        icon: value ? Icons.fingerprint : Icons.lock_outline,
      );
    } finally {
      if (mounted) setState(() => _biometricBusy = false);
    }
  }

  Future<void> _toggleReminder(bool value) async {
    final time = _notifications.reminderTime;
    await _notifications.updateSettings(
      enabled: value,
      hour: time.hour,
      minute: time.minute,
      messageIndex: _notifications.messageIndex,
    );
    if (!mounted) return;
    setState(() => _reminderEnabled = value);
    _toast(
      (value ? 'Daily reminder enabled' : 'Daily reminder turned off').tr(
        context,
      ),
      tone: value ? AppSnackBarTone.success : AppSnackBarTone.info,
      icon: value
          ? Icons.notifications_active_outlined
          : Icons.notifications_off_outlined,
    );
  }

  Future<void> _syncBackup() async {
    await _settings.markSyncedNow();
    if (!mounted) return;
    setState(() => _lastSync = _settings.lastSyncLabel);
    _toast('Backup synced just now'.tr(context));
  }

  Future<void> _exportLedger() async {
    final file = await showModalBottomSheet<File>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const ExportSheet(),
    );
    if (file == null || !mounted) return;

    final renderObject = context.findRenderObject();
    final box = renderObject is RenderBox ? renderObject : null;
    final origin = (box == null || !box.hasSize)
        ? null
        : box.localToGlobal(Offset.zero) & box.size;
    try {
      await ExportService.instance.shareFile(file, sharePositionOrigin: origin);
    } catch (_) {
      // A dismissed share sheet is a normal outcome.
    }
  }

  Future<void> _showAccountDialog() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Switch Account or Log Out'.tr(context),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        content: Text(
          'Your ledger is stored locally and encrypted on this device. Account switching and sign-in will be available when cloud sync is enabled.'
              .tr(context),
          style: const TextStyle(fontSize: 13.5, height: 1.4),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Got it'.tr(context)),
          ),
        ],
      ),
    );
  }

  void _toast(
    String message, {
    AppSnackBarTone tone = AppSnackBarTone.success,
    IconData? icon,
  }) {
    if (!mounted) return;
    showAppSnackBar(context, message, tone: tone, icon: icon);
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 78,
        titleSpacing: 6,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: _circleIconButton(
            Icons.arrow_back,
            () => Navigator.pop(context),
          ),
        ),
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'MY MONEY'.tr(context),
              style: const TextStyle(
                fontSize: 10,
                letterSpacing: 1,
                color: Colors.white70,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              'Profile & Settings'.tr(context),
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: _circleIconButton(Icons.edit_outlined, _editProfile),
          ),
        ],
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AppTheme.primaryGradient),
        ),
        elevation: 4,
        shadowColor: Colors.black26,
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          18,
          16,
          MediaQuery.viewPaddingOf(context).bottom + 36,
        ),
        children: [
          _profileCard(),

          _sectionHeader(
            'FINANCIAL CONFIGURATION'.tr(context),
            trailing: 'Auto-Saved'.tr(context),
            green: true,
          ),
          _card([
            _settingRow(
              icon: Icons.currency_exchange_outlined,
              title: 'Default Currency'.tr(context),
              subtitle: 'Global display across all ledgers'.tr(context),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _chip(_currencyDisplay),
                  const SizedBox(width: 2),
                  _chevron(),
                ],
              ),
              onTap: _pickCurrency,
            ),
            _divider(),
            _settingRow(
              icon: Icons.calendar_month_outlined,
              title: 'Budget Period Cycle'.tr(context),
              subtitle: 'Recalculates monthly bounds'.tr(context),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _budgetCycleDisplay,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                  const SizedBox(width: 4),
                  _chevron(),
                ],
              ),
              onTap: _pickCycle,
            ),
            _divider(),
            _settingRow(
              icon: Icons.tag,
              title: 'Number Formatting'.tr(context),
              subtitle: '${'Preview'.tr(context)}: ৳$_formatSample',
              trailing: _chip(_formatShortLabel),
              onTap: _pickNumberFormat,
            ),
          ]),

          _sectionHeader(
            'SECURITY & DATA'.tr(context),
            trailing: 'Local-first encrypted'.tr(context),
          ),
          _card([
            _settingRow(
              icon: Icons.fingerprint,
              title: 'Face ID / Biometrics'.tr(context),
              subtitle: 'Require unlock on app entry'.tr(context),
              trailing: _greenSwitch(
                _biometrics,
                _biometricBusy ? null : _toggleBiometrics,
              ),
            ),
            _divider(),
            _settingRow(
              icon: Icons.file_download_outlined,
              title: 'Export Ledger Data'.tr(context),
              subtitle: 'Download formatted CSV or Excel file'.tr(context),
              trailing: _chevron(),
              onTap: _exportLedger,
            ),
            _divider(),
            _settingRow(
              icon: Icons.backup_outlined,
              title: 'Backup & Restore'.tr(context),
              subtitle:
                  '${'Last synced'.tr(context)}: ${_lastSync ?? 'Today, 3:45 PM'}',
              trailing: _outlinedChip(
                'Sync'.tr(context),
                icon: Icons.sync,
                onTap: _syncBackup,
              ),
            ),
          ]),

          _sectionHeader('PREFERENCES'.tr(context)),
          _card([
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Appearance'.tr(context),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary(context),
                      ),
                    ),
                  ),
                  Text(
                    '${_appearance.tr(context)} ${'mode active'.tr(context)}',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                ],
              ),
            ),
            _segmentedControl(),
            _divider(),
            _settingRow(
              icon: Icons.notifications_none_outlined,
              title: 'Daily Entry Reminder'.tr(context),
              subtitle: _reminderSubtitle,
              trailing: _greenSwitch(_reminderEnabled, _toggleReminder),
            ),
            _divider(),
            _settingRow(
              icon: Icons.language_outlined,
              title: 'Language'.tr(context),
              subtitle: _languageDisplay,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _languageDisplay,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                  const SizedBox(width: 4),
                  _chevron(),
                ],
              ),
              onTap: _pickLanguage,
            ),
          ]),

          const SizedBox(height: 18),
          _accountButton(),
          const SizedBox(height: 18),
          Center(
            child: Text(
              'MY MONEY · VERSION 2.4.1 (BUILD 412)'.tr(context),
              style: TextStyle(
                fontSize: 10,
                letterSpacing: 0.3,
                color: AppTheme.textSecondary(context),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Center(
            child: Text(
              'Encrypted with Secure Enclave · Offline Ready'.tr(context),
              style: TextStyle(
                fontSize: 10,
                color: AppTheme.textSecondary(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Widgets ────────────────────────────────────────────────────────────────

  Widget _circleIconButton(IconData icon, VoidCallback onPressed) {
    return InkWell(
      onTap: onPressed,
      customBorder: const CircleBorder(),
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.16),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }

  Widget _avatar() {
    final path = _imagePath;
    return Stack(
      children: [
        GestureDetector(
          onTap: _showImageSourceSheet,
          child: ClipOval(
            child: path != null
                ? Image.file(
                    File(path),
                    width: 66,
                    height: 66,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => _avatarPlaceholder(),
                  )
                : _avatarPlaceholder(),
          ),
        ),
        Positioned(
          right: 0,
          bottom: 0,
          child: GestureDetector(
            onTap: _showImageSourceSheet,
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: AppTheme.primary,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2.5),
              ),
              child: const Icon(
                Icons.photo_camera,
                color: Colors.white,
                size: 11,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _avatarPlaceholder() {
    return Container(
      width: 66,
      height: 66,
      color: AppTheme.primaryLighter,
      alignment: Alignment.center,
      child: Text(
        _initials,
        style: const TextStyle(
          color: AppTheme.primary,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _profileCard() {
    return _card([
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
        child: Row(
          children: [
            _avatar(),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _name,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _email,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(
                        Icons.circle,
                        size: 6,
                        color: Color(0xFF29A465),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Device Sync Active'.tr(context),
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF29A465),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Divider(height: 1, color: Colors.grey.shade300),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
        child: Row(
          children: [
            _stat('ACCOUNTS'.tr(context), '1 ${'Active'.tr(context)}'),
            const SizedBox(width: 8),
            _stat('CURRENCY'.tr(context), _currencyCode),
            const SizedBox(width: 8),
            _stat('PLAN'.tr(context), 'FREE'.tr(context)),
          ],
        ),
      ),
    ]);
  }

  Widget _stat(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: AppTheme.softSurfaceOf(context),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
                color: AppTheme.textSecondary(context),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(String label, {String? trailing, bool green = false}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.9,
                color: AppTheme.textSecondary(context),
              ),
            ),
          ),
          if (trailing != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: green ? const Color(0xFFE7F6ED) : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                trailing,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: green
                      ? const Color(0xFF1B8A57)
                      : AppTheme.textSecondary(context),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _card(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardOf(context),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 16,
            spreadRadius: -4,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }

  Widget _settingRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required Widget trailing,
    VoidCallback? onTap,
  }) {
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppTheme.softSurfaceOf(context),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: _accentColor, size: 19),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppTheme.textSecondary(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          trailing,
        ],
      ),
    );
    if (onTap == null) return content;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: content,
    );
  }

  Widget _divider() => Divider(
    height: 1,
    indent: 14,
    endIndent: 14,
    color: AppTheme.dividerOf(context),
  );

  Widget _chevron() =>
      Icon(Icons.chevron_right, size: 18, color: Colors.grey.shade400);

  Widget _chip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.softSurfaceOf(context),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: _accentColor,
        ),
      ),
    );
  }

  Widget _outlinedChip(
    String text, {
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppTheme.softSurfaceOf(context),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: AppTheme.isDark(context)
                ? const Color(0xFF3E6B4C)
                : AppTheme.primaryLighter,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: _accentColor),
            const SizedBox(width: 4),
            Text(
              text,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: _accentColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color get _accentColor => AppTheme.accentOf(context);

  Widget _greenSwitch(bool value, ValueChanged<bool>? onChanged) {
    return Switch(
      value: value,
      onChanged: onChanged,
      activeTrackColor: _accentColor,
      inactiveTrackColor: const Color(0xFF55685C),
      thumbColor: WidgetStateProperty.all(Colors.white),
    );
  }

  Widget _segmentedControl() {
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppTheme.softSurfaceOf(context),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: [
          for (final mode in ProfileSettingsService.appearanceOptions)
            Expanded(child: _segment(mode)),
        ],
      ),
    );
  }

  Widget _segment(String mode) {
    final selected = _appearance == mode;
    final icon = switch (mode) {
      'Light' => Icons.light_mode_outlined,
      'Dark' => Icons.dark_mode_outlined,
      _ => Icons.brightness_auto,
    };
    return GestureDetector(
      onTap: () async {
        await context.read<AppSettingsController>().setAppearance(mode);
        if (!mounted) return;
        setState(() => _appearance = mode);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? (AppTheme.isDark(context)
                    ? const Color(0xFF35503D)
                    : Colors.white)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.07),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 14,
              color: selected ? _accentColor : Colors.grey.shade500,
            ),
            const SizedBox(width: 5),
            Text(
              mode.tr(context),
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected
                    ? AppTheme.textPrimary(context)
                    : AppTheme.textSecondary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _accountButton() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppTheme.cardOf(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderOf(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            spreadRadius: -4,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        onTap: _showAccountDialog,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 15),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.swap_horiz,
                size: 17,
                color: AppTheme.textPrimary(context),
              ),
              const SizedBox(width: 9),
              Text(
                'Switch Account or Log Out'.tr(context),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
