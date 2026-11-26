import 'package:flutter/material.dart';

import '../../../data/services/profile_settings_service.dart';

/// Drives the two app-wide settings that live outside any single page:
/// theme mode (Light / Dark / Auto) and language (English / Bangla).
class AppSettingsController extends ChangeNotifier {
  AppSettingsController._internal();

  static final AppSettingsController instance =
      AppSettingsController._internal();

  final ProfileSettingsService _settings = ProfileSettingsService.instance;

  String get appearance => _settings.appearance;
  String get languageCode => _settings.languageCode;

  ThemeMode get themeMode => switch (appearance) {
        'Light' => ThemeMode.light,
        'Dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };

  Locale get locale => Locale(languageCode);

  /// Loads persisted preferences once at startup.
  Future<void> load() => _settings.init();

  Future<void> setAppearance(String mode) async {
    await _settings.setAppearance(mode);
    notifyListeners();
  }

  Future<void> setLanguage(String code) async {
    await _settings.setLanguage(code);
    notifyListeners();
  }
}
