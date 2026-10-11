import 'package:flutter/material.dart';

class AppTheme {
  static const primaryColor = Color(0xFF0F1724);
  static const secondaryColor = Color(0xFF1A2636);
  static const accentColor = Color(0xFF45D6B5);
  static const textColor = Color(0xFFF0F4FA);
  static const mutedTextColor = Color(0xFFA8B7CB);
  static const errorColor = Color(0xFFFF8796);
  static const borderColor = Color(0xFF334359);
  static const chartColors = [
    Color(0xFF45D6B5),
    Color(0xFF79ADFF),
    Color(0xFFFF8796),
    Color(0xFFF2C572),
    Color(0xFFB6A0F5),
    Color(0xFF70CBDD),
  ];

  static final ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    primaryColor: primaryColor,
    scaffoldBackgroundColor: primaryColor,
    colorScheme: const ColorScheme.dark(
      primary: accentColor,
      onPrimary: primaryColor,
      primaryContainer: Color(0xFF214C47),
      onPrimaryContainer: Color(0xFFB3F3E2),
      secondary: Color(0xFF79ADFF),
      onSecondary: primaryColor,
      surface: secondaryColor,
      onSurface: textColor,
      onSurfaceVariant: mutedTextColor,
      outline: borderColor,
      outlineVariant: borderColor,
      error: errorColor,
      onError: primaryColor,
    ),
    cardTheme: CardThemeData(
      color: secondaryColor,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: borderColor, width: 0.6),
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: primaryColor,
      foregroundColor: textColor,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        color: textColor,
        fontSize: 21,
        fontWeight: FontWeight.w700,
      ),
    ),
    textTheme: const TextTheme(
      titleLarge: TextStyle(
          color: textColor, fontSize: 24, fontWeight: FontWeight.w700),
      titleMedium: TextStyle(
          color: textColor, fontSize: 20, fontWeight: FontWeight.w600),
      titleSmall: TextStyle(
          color: textColor, fontSize: 16, fontWeight: FontWeight.w600),
      bodyLarge: TextStyle(color: textColor, fontSize: 16, height: 1.4),
      bodyMedium: TextStyle(color: textColor, fontSize: 14, height: 1.4),
      bodySmall: TextStyle(color: mutedTextColor, fontSize: 12, height: 1.4),
      labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
    ),
    dividerTheme: const DividerThemeData(color: borderColor, thickness: 1),
    iconTheme: const IconThemeData(color: mutedTextColor),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: secondaryColor,
      surfaceTintColor: Colors.transparent,
      indicatorColor: const Color(0xFF214C47),
      elevation: 0,
      labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
            color: states.contains(WidgetState.selected)
                ? accentColor
                : mutedTextColor,
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
          )),
      iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? accentColor
                : mutedTextColor,
          )),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: accentColor,
        foregroundColor: primaryColor,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: accentColor,
      foregroundColor: primaryColor,
      elevation: 2,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: secondaryColor,
      selectedColor: const Color(0xFF214C47),
      side: const BorderSide(color: borderColor),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      labelStyle: const TextStyle(color: textColor),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: secondaryColor,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: secondaryColor,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: secondaryColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      labelStyle: const TextStyle(color: mutedTextColor),
      hintStyle: const TextStyle(color: mutedTextColor),
      prefixIconColor: mutedTextColor,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: accentColor, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: errorColor),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: errorColor, width: 2),
      ),
    ),
  );
}
