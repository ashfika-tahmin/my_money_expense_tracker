import 'package:flutter/material.dart';

/// Central theme definition for My Money app.
/// Uses the Emerald Glass Finance design system with Inter primary font and soft gradients.
class AppTheme {
  AppTheme._();

  // ── Palette & Typography
  /// Primary Font: Inter with system font fallbacks for Emerald Glass Finance.
  static const String fontFamily = 'Inter';

  static const Color primary = Color(0xFF105B3B);
  static const Color primaryLight = Color(0xFF1B7A4E);
  static const Color primaryLighter = Color(0xFFD4EDDF);
  static const Color primaryDark = Color(0xFF093722);
  static const Color accent = Color(0xFF00BFA5);
  static const Color surface = Color(0xFFF1F8F5);
  static const Color scaffoldBg = Color(0xFFF5FBF7);
  static const Color cardBg = Colors.white;

  /// Signature gradient for primary headers, buttons, and cards (Dark, Light, White combination).
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF093722),
      Color(0xFF105B3B),
      Color(0xFF1B7A4E),
    ],
  );

  /// Soft smooth gradient for standard cards.
  static const LinearGradient cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Colors.white,
      Color(0xFFF2F8F4),
    ],
  );

  // ── Contextual Helpers
  static Color cardOf(BuildContext context) => Colors.white;
  static Color textPrimary(BuildContext context) => const Color(0xFF1F2937);
  static Color textSecondary(BuildContext context) => const Color(0xFF6B7280);
  static Color softSurfaceOf(BuildContext context) => const Color(0xFFF1F8F5);
  static Color inputFillOf(BuildContext context) => const Color(0xFFF1F8F5);
  static Color borderOf(BuildContext context) => const Color(0xFFE2E9E3);
  static Color accentOf(BuildContext context) => const Color(0xFF00BFA5);
  static Color dividerOf(BuildContext context) => const Color(0xFFE8F5E9);
  static bool isDark(BuildContext context) => false;
  static ThemeData get darkTheme => theme;

  // ── Soft & smooth type colours
  static const Color incomeColor = Color(0xFF2E7D32);
  static const Color expenseColor = Color(0xFFD32F2F);
  static const Color otherColor = Color(0xFF455A64);

  static const Color incomeBg = Color(0xFFE8F5E9);
  static const Color expenseBg = Color(0xFFFFEBEE);
  static const Color otherBg = Color(0xFFECEFF1);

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
          fontFamily: fontFamily,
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
            fontFamily: fontFamily,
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
          fontFamily: fontFamily,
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
        labelStyle: const TextStyle(fontFamily: fontFamily, color: primaryDark),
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
}
