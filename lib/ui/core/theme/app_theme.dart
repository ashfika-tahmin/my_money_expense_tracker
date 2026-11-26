import 'package:flutter/material.dart';

/// Central theme definition for My Money app.
/// Uses the custom greenish color palette (#105B3B) with gradients for elite UI/UX.
class AppTheme {
  AppTheme._();

  // ── Palette
  /// App-wide typeface (bundled in `assets/fonts`).
  static const String fontFamily = 'Poppins';

  static const Color primary = Color(0xFF105B3B);
  static const Color primaryLight = Color(0xFF1B7A4E);
  static const Color primaryLighter = Color(0xFFD4EDDF);
  static const Color primaryDark = Color(0xFF093722);
  static const Color accent = Color(0xFF00BFA5);
  static const Color surface = Color(0xFFF1F8F5);
  static const Color scaffoldBg = Color(0xFFF5FBF7);
  static const Color cardBg = Colors.white;

  /// Signature gradient for primary headers, buttons, and cards.
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF093722),
      Color(0xFF105B3B),
      Color(0xFF1B7A4E),
    ],
  );

  // ── Type-specific colours
  static const Color incomeColor = Color(0xFF388E3C);
  static const Color expenseColor = Color(0xFFE53935);
  static const Color otherColor = Color(0xFF546E7A);

  // ── Form input colours
  /// Hairline outline around text fields.
  static const Color fieldBorder = Color(0xFFE2E9E3);

  /// Muted hint text inside fields.
  static const Color fieldHint = Color(0xFF9CA69F);

  /// Grey-green icon colour inside fields.
  static const Color fieldIcon = Color(0xFF8B948D);

  static ThemeData get theme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        primary: primary,
        secondary: accent,
        surface: cardBg,
        onPrimary: Colors.white,
      ),
      scaffoldBackgroundColor: scaffoldBg,
      fontFamily: fontFamily,
      appBarTheme: const AppBarTheme(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardBg,
        elevation: 2,
        shadowColor: Colors.black12,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        hintStyle: const TextStyle(
          fontFamily: fontFamily,
          fontSize: 14.5,
          fontWeight: FontWeight.w500,
          color: fieldHint,
        ),
        labelStyle: const TextStyle(
          fontFamily: fontFamily,
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: Color(0xFF7E877F),
        ),
        floatingLabelStyle: const TextStyle(
          fontFamily: fontFamily,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: primary,
        ),
        prefixIconColor: fieldIcon,
        suffixIconColor: fieldIcon,
        errorStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: expenseColor,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: fieldBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: fieldBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: expenseColor, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: expenseColor, width: 1.6),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: cardBg,
        elevation: 6,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        textStyle: const TextStyle(
          fontFamily: fontFamily,
          fontSize: 14.5,
          fontWeight: FontWeight.w500,
          color: Color(0xFF1F2937),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: primaryLighter,
        labelStyle: const TextStyle(color: primaryDark),
        selectedColor: primaryLight,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.white,
        selectedItemColor: primary,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0xFFE8F5E9),
        thickness: 1,
      ),
    );
  }

  /// Dark counterpart of [theme], used when Appearance is Dark (or Auto at
  /// night).
  static ThemeData get darkTheme {
    const darkCard = Color(0xFF1B2A21);
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        brightness: Brightness.dark,
        primary: primaryLight,
        secondary: accent,
        surface: darkCard,
        onPrimary: Colors.white,
      ),
      scaffoldBackgroundColor: const Color(0xFF0E1712),
      fontFamily: fontFamily,
      appBarTheme: const AppBarTheme(
        backgroundColor: primaryDark,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: CardThemeData(
        color: darkCard,
        elevation: 1,
        shadowColor: Colors.black45,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryLight,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF16231B),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        hintStyle: const TextStyle(
          fontFamily: fontFamily,
          fontSize: 14.5,
          color: Color(0xFF8FA096),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFF33473A)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFF33473A)),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
          borderSide: BorderSide(color: primaryLight, width: 1.6),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0xFF2C4032),
        thickness: 1,
      ),
    );
  }

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  /// Primary text colour that works on both light and dark surfaces.
  static Color textPrimary(BuildContext context) =>
      isDark(context) ? const Color(0xFFEAF2EC) : const Color(0xFF17211B);

  /// Secondary/muted text colour that works on both surfaces.
  static Color textSecondary(BuildContext context) =>
      isDark(context) ? const Color(0xFF9DAFA4) : Colors.grey.shade500;

  /// Default card surface for the current brightness.
  static Color cardOf(BuildContext context) =>
      isDark(context) ? _darkCard : cardBg;

  /// Light mint surface used for icons/chips, adapted for dark mode.
  static Color softSurfaceOf(BuildContext context) =>
      isDark(context) ? const Color(0xFF24382C) : const Color(0xFFF0FAF4);

  /// Accent for icons, chips and values that sit on a card surface.
  static Color accentOf(BuildContext context) =>
      isDark(context) ? const Color(0xFF6FD3A0) : primary;

  /// Hairline border around cards, inputs and chips.
  static Color borderOf(BuildContext context) =>
      isDark(context) ? const Color(0xFF33473A) : const Color(0xFFE5E7EB);

  /// Divider between rows inside a card.
  static Color dividerOf(BuildContext context) =>
      isDark(context) ? const Color(0xFF2C4032) : const Color(0xFFEEF3EF);

  /// Filled background for text fields.
  static Color inputFillOf(BuildContext context) =>
      isDark(context) ? const Color(0xFF16231B) : surface;

  static const Color _darkCard = Color(0xFF1B2A21);
}
