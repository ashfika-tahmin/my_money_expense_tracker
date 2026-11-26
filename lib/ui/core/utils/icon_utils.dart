import 'package:flutter/material.dart';

import '../../../data/services/profile_settings_service.dart';
import 'number_format.dart';

/// Every icon code point the app can store, mapped to a const [IconData].
///
/// These must stay compile-time constants: constructing [IconData] at runtime
/// (e.g. from a code point read from the database) prevents the release build
/// from tree-shaking the icon font, which fails the build.
const Map<int, IconData> _iconsByCodePoint = <int, IconData>{
  0xe318: IconData(0xe318, fontFamily: 'MaterialIcons'), // home
  0xe0f7: IconData(0xe0f7, fontFamily: 'MaterialIcons'), // border_all
  0xe57f: IconData(0xe57f, fontFamily: 'MaterialIcons'), // settings
  0xf0491: IconData(0xf0491, fontFamily: 'MaterialIcons'), // text_increase_sharp
  0xe2f9: IconData(0xe2f9, fontFamily: 'MaterialIcons'), // hdr_off_select
  0xe1b2: IconData(0xe1b2, fontFamily: 'MaterialIcons'), // dashboard_customize
  0xe531: IconData(0xe531, fontFamily: 'MaterialIcons'), // restart_alt
  0xe533: IconData(0xe533, fontFamily: 'MaterialIcons'), // restaurant_menu
  0xe2a3: IconData(0xe2a3, fontFamily: 'MaterialIcons'), // folder
  0xe227: IconData(0xe227, fontFamily: 'MaterialIcons'), // electric_scooter
  0xe0af: IconData(0xe0af, fontFamily: 'MaterialIcons'), // atm
  0xe8e5: IconData(0xe8e5, fontFamily: 'MaterialIcons'), // do_disturb_on_sharp
  0xe7ef: IconData(0xe7ef, fontFamily: 'MaterialIcons'), // bookmark_added_sharp
  0xe8d5: IconData(0xe8d5, fontFamily: 'MaterialIcons'), // directions_off_sharp
};

/// Returns the [IconData] for a runtime [codePoint] without constructing it
/// at runtime (keeps icon tree-shaking working in release builds).
/// Falls back to [Icons.label] for unknown code points.
IconData iconDataFromCodePoint(int codePoint) =>
    _iconsByCodePoint[codePoint] ?? Icons.label;

/// The number format currently chosen in Profile & Settings.
NumberFormatStyle get _activeStyle =>
    ProfileSettingsService.instance.numberFormat;

/// Formats a [double] currency value using the user's preferred number format.
/// Never abbreviates to 'k' or 'M' - shows the actual value.
String formatCurrency(double value, {String symbol = '৳'}) {
  final body = AppNumberFormat.format(value.abs(), _activeStyle);
  return '${value < 0 ? '-' : ''}$symbol$body';
}

/// Formats a raw amount (no currency symbol) using the preferred format.
String formatAmount(double value) =>
    AppNumberFormat.format(value, _activeStyle);

