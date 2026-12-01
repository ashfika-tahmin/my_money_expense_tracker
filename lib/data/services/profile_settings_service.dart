import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/budget_cycle.dart';
import '../../ui/core/utils/number_format.dart';

/// A selectable display currency for the profile settings page.
class CurrencyOption {
  const CurrencyOption({
    required this.code,
    required this.symbol,
    required this.label,
  });

  final String code;
  final String symbol;
  final String label;

  String get display => '$code ($symbol)';
}

/// Local, persistent preferences shown on **Profile & Settings**.
///
/// This app is local-first, so these values are stored in [SharedPreferences]
/// rather than sent to a server.
class ProfileSettingsService {
  ProfileSettingsService._internal();

  static final ProfileSettingsService instance =
      ProfileSettingsService._internal();

  static const List<CurrencyOption> currencies = [
    CurrencyOption(code: 'BDT', symbol: '৳', label: 'Bangladeshi Taka'),
    CurrencyOption(code: 'USD', symbol: '\$', label: 'US Dollar'),
    CurrencyOption(code: 'INR', symbol: '₹', label: 'Indian Rupee'),
    CurrencyOption(code: 'EUR', symbol: '€', label: 'Euro'),
    CurrencyOption(code: 'GBP', symbol: '£', label: 'British Pound'),
  ];

  static const List<String> appearanceOptions = ['Light', 'Dark', 'Auto'];
  static const List<String> languageCodes = ['en', 'bn'];

  static const String _nameKey = 'profile_display_name';
  static const String _emailKey = 'profile_email';
  static const String _currencyKey = 'profile_currency_code';
  static const String _cycleModeKey = 'profile_cycle_mode';
  static const String _cycleStartDayKey = 'profile_cycle_start_day';
  static const String _numberFormatKey = 'profile_number_format';
  static const String _biometricsKey = 'profile_biometrics_enabled';
  static const String _appearanceKey = 'profile_appearance';
  static const String _languageKey = 'profile_language_code';
  static const String _imagePathKey = 'profile_image_path';
  static const String _lastSyncKey = 'profile_last_sync';
  static const String _balanceHiddenKey = 'profile_balance_hidden';
  static const String _lastCycleStartKey = 'profile_last_cycle_start';

  SharedPreferences? _prefs;
  Future<void>? _initFuture;

  // Defaults match the design until the user changes them.
  String displayName = 'Tanvir Ahmed';
  String email = 'tanvir.design@gmail.com';
  String currencyCode = 'BDT';
  /// The active budget-cycle strategy.
  CycleMode cycleMode = CycleMode.fixedDay;
  /// Start day for [CycleMode.fixedDay] (1–31, clamped per month).
  int fixedCycleStartDay = 1;
  NumberFormatStyle numberFormat = NumberFormatStyle.english;
  bool biometricsEnabled = true;
  String appearance = 'Light';
  String languageCode = 'en';
  String? profileImagePath;
  String? lastSyncLabel;
  bool balanceHidden = false;
  DateTime? lastSelectedCycleStart;

  /// Safe to call repeatedly; loading happens only once.
  Future<void> init() => _initFuture ??= _load();

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    _prefs = prefs;
    displayName = prefs.getString(_nameKey) ?? displayName;
    email = prefs.getString(_emailKey) ?? email;
    final savedCurrency = prefs.getString(_currencyKey);
    if (savedCurrency != null &&
        currencies.any((c) => c.code == savedCurrency)) {
      currencyCode = savedCurrency;
    }
    // Load cycle mode.
    final savedCycleMode = prefs.getString(_cycleModeKey);
    if (savedCycleMode != null) {
      cycleMode = CycleMode.values.firstWhere(
        (m) => m.name == savedCycleMode,
        orElse: () => CycleMode.fixedDay,
      );
    }
    fixedCycleStartDay = prefs.getInt(_cycleStartDayKey) ?? fixedCycleStartDay;
    final savedFormat = prefs.getString(_numberFormatKey);
    if (savedFormat != null) {
      numberFormat = NumberFormatStyle.values.firstWhere(
        (style) => style.name == savedFormat,
        orElse: () => numberFormat,
      );
    }
    biometricsEnabled =
        prefs.getBool(_biometricsKey) ?? biometricsEnabled;
    final savedAppearance = prefs.getString(_appearanceKey);
    if (savedAppearance != null &&
        appearanceOptions.contains(savedAppearance)) {
      appearance = savedAppearance;
    }
    final savedLanguage = prefs.getString(_languageKey);
    if (savedLanguage != null && languageCodes.contains(savedLanguage)) {
      languageCode = savedLanguage;
    }
    profileImagePath = prefs.getString(_imagePathKey);
    lastSyncLabel = prefs.getString(_lastSyncKey);
    balanceHidden = prefs.getBool(_balanceHiddenKey) ?? false;
    final savedCycleStart = prefs.getInt(_lastCycleStartKey);
    if (savedCycleStart != null) {
      lastSelectedCycleStart = DateTime.fromMillisecondsSinceEpoch(savedCycleStart);
    }
  }

  CurrencyOption get currency => currencies.firstWhere(
        (c) => c.code == currencyCode,
        orElse: () => currencies.first,
      );

  Future<void> setProfile({required String name, required String email}) async {
    displayName = name.trim().isEmpty ? displayName : name.trim();
    email = email.trim().isEmpty ? email : email.trim();
    final prefs = await _prefsAfterInit();
    await prefs.setString(_nameKey, displayName);
    await prefs.setString(_emailKey, email);
  }

  Future<void> setCurrency(String code) async {
    currencyCode = code;
    await (await _prefsAfterInit()).setString(_currencyKey, code);
  }

  Future<void> setCycleMode(CycleMode mode) async {
    cycleMode = mode;
    await (await _prefsAfterInit()).setString(_cycleModeKey, mode.name);
  }

  Future<void> setFixedCycleStartDay(int day) async {
    fixedCycleStartDay = day.clamp(1, 31);
    await (await _prefsAfterInit()).setInt(_cycleStartDayKey, fixedCycleStartDay);
  }

  Future<void> setLastSelectedCycleStart(DateTime start) async {
    lastSelectedCycleStart = start;
    await (await _prefsAfterInit()).setInt(_lastCycleStartKey, start.millisecondsSinceEpoch);
  }

  Future<void> setNumberFormat(NumberFormatStyle style) async {
    numberFormat = style;
    await (await _prefsAfterInit()).setString(_numberFormatKey, style.name);
  }

  Future<void> setBiometrics(bool enabled) async {
    biometricsEnabled = enabled;
    await (await _prefsAfterInit()).setBool(_biometricsKey, enabled);
  }

  Future<void> setAppearance(String mode) async {
    appearance = mode;
    await (await _prefsAfterInit()).setString(_appearanceKey, mode);
  }

  Future<void> setLanguage(String code) async {
    languageCode = code;
    await (await _prefsAfterInit()).setString(_languageKey, code);
  }

  Future<void> setProfileImagePath(String? path) async {
    profileImagePath = path;
    final prefs = await _prefsAfterInit();
    if (path == null) {
      await prefs.remove(_imagePathKey);
    } else {
      await prefs.setString(_imagePathKey, path);
    }
  }

  Future<void> setBalanceHidden(bool hidden) async {
    balanceHidden = hidden;
    await (await _prefsAfterInit()).setBool(_balanceHiddenKey, hidden);
  }

  Future<void> markSyncedNow() async {
    final label = _formatTime(DateTime.now());
    lastSyncLabel = 'Today, $label';
    await (await _prefsAfterInit()).setString(_lastSyncKey, lastSyncLabel!);
  }

  Future<SharedPreferences> _prefsAfterInit() async {
    await init();
    return _prefs!;
  }

  static String _formatTime(DateTime time) {
    final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute ${time.hour >= 12 ? 'PM' : 'AM'}';
  }
}
