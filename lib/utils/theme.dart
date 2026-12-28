import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The colours of one theme.
class AppPalette {
  const AppPalette(this.id, this.name, this.background, this.card, this.accent,
      this.text, this.muted, this.error);

  final String id;
  final String name;
  final Color background, card, accent, text, muted, error;
}

const appPalettes = [
  AppPalette(
      'evergreen',
      'Evergreen',
      Color(0xFF0B1512),
      Color(0xFF13221D),
      Color(0xFF47D2B1),
      Color(0xFFECF5F1),
      Color(0xFF8FA79E),
      Color(0xFFFF8A7A)),
  AppPalette(
      'gold',
      'Gold Nest',
      Color(0xFF12100E),
      Color(0xFF1E1A16),
      Color(0xFFF5C344),
      Color(0xFFF7F1E6),
      Color(0xFFA89F91),
      Color(0xFFFF7A66)),
  AppPalette(
      'black',
      'Pure Black',
      Color(0xFF000000),
      Color(0xFF121214),
      Color(0xFFFF7A1A),
      Color(0xFFFFFFFF),
      Color(0xFF96969C),
      Color(0xFFFF5C6C)),
  AppPalette(
      'plum',
      'Royal Plum',
      Color(0xFF140F1E),
      Color(0xFF221A33),
      Color(0xFFB794FF),
      Color(0xFFF3EEFF),
      Color(0xFFA497BD),
      Color(0xFFFF7D9C)),
  AppPalette(
      'ocean',
      'Ocean',
      Color(0xFF06141F),
      Color(0xFF0D2233),
      Color(0xFF38BDF8),
      Color(0xFFE8F4FB),
      Color(0xFF86A3B8),
      Color(0xFFFB7185)),
  AppPalette(
      'lime',
      'Graphite Lime',
      Color(0xFF111214),
      Color(0xFF1C1E22),
      Color(0xFFC6F432),
      Color(0xFFF4F5F6),
      Color(0xFF9CA0A8),
      Color(0xFFFF6B6B)),
  AppPalette(
      'rose',
      'Rose Night',
      Color(0xFF170E13),
      Color(0xFF271820),
      Color(0xFFFF6F91),
      Color(0xFFFDEEF2),
      Color(0xFFB996A3),
      Color(0xFFFF9671)),
];

AppPalette paletteById(String id) =>
    appPalettes.firstWhere((p) => p.id == id, orElse: () => appPalettes.first);

/// The user's theme choice.
class ThemeSettings extends ChangeNotifier {
  ThemeSettings._();
  static final instance = ThemeSettings._();

  static const themeKey = 'theme';

  String themeId = appPalettes.first.id;

  AppPalette get palette => paletteById(themeId);

  void load(SharedPreferences prefs) {
    themeId = prefs.getString(themeKey) ?? appPalettes.first.id;
    notifyListeners();
  }

  Future<void> save(String themeId) async {
    this.themeId = themeId;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(themeKey, themeId);
  }
}

class AppTheme {
  /// The theme on screen. [MyApp] sets it before anything is built.
  static AppPalette palette = appPalettes.first;

  static Color get primaryColor => palette.background;
  static Color get secondaryColor => palette.card;
  static Color get accentColor => palette.accent;
  static Color get textColor => palette.text;
  static Color get mutedTextColor => palette.muted;
  static Color get errorColor => palette.error;

  /// Money in is green on every theme; money out is [errorColor], a red.
  static const Color incomeColor = Color(0xFF47D2B1);
  static Color get borderColor =>
      Color.alphaBlend(palette.muted.withValues(alpha: 0.3), palette.card);
  static Color get _accentFill =>
      Color.alphaBlend(palette.accent.withValues(alpha: 0.22), palette.card);
  static List<Color> get chartColors => [
        palette.accent,
        incomeColor,
        palette.error,
        const Color(0xFF79ADFF),
        const Color(0xFFB6A0F5),
        const Color(0xFF70CBDD),
      ];

  /// Tight letter spacing, and digits of equal width so amounts line up.
  static TextStyle _type(double size, FontWeight weight, double spacing) =>
      TextStyle(
        color: textColor,
        fontSize: size,
        fontWeight: weight,
        letterSpacing: spacing,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static Color get _line => textColor.withValues(alpha: 0.08);
  static Color get _raised =>
      Color.alphaBlend(textColor.withValues(alpha: 0.06), secondaryColor);

  static ThemeData get data => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        primaryColor: primaryColor,
        scaffoldBackgroundColor: primaryColor,
        colorScheme: ColorScheme(
          brightness: Brightness.dark,
          primary: accentColor,
          onPrimary: primaryColor,
          primaryContainer: _accentFill,
          onPrimaryContainer: textColor,
          secondary: accentColor,
          onSecondary: primaryColor,
          secondaryContainer: _accentFill,
          onSecondaryContainer: textColor,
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
            borderRadius: BorderRadius.circular(26),
            side: BorderSide(color: _line),
          ),
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: primaryColor,
          foregroundColor: textColor,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(
            color: textColor,
            fontSize: 20,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.4,
          ),
        ),
        textTheme: TextTheme(
          displaySmall: _type(40, FontWeight.w300, -1.4),
          headlineMedium: _type(32, FontWeight.w600, -0.96),
          titleLarge: _type(20, FontWeight.w600, -0.4),
          titleMedium: _type(16, FontWeight.w600, -0.16),
          titleSmall: _type(15, FontWeight.w500, -0.15),
          bodyLarge: _type(16, FontWeight.w400, -0.16),
          bodyMedium: _type(15, FontWeight.w400, -0.15),
          bodySmall: _type(13, FontWeight.w400, 0)
              .copyWith(color: mutedTextColor, height: 1.4),
          labelLarge:
              const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
        ),
        dividerTheme: DividerThemeData(color: borderColor, thickness: 1),
        iconTheme: IconThemeData(color: mutedTextColor),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: secondaryColor,
          surfaceTintColor: Colors.transparent,
          indicatorColor: _accentFill,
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
            minimumSize: const Size(64, 48),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            shape: const StadiumBorder(),
          ),
        ),
        floatingActionButtonTheme: FloatingActionButtonThemeData(
          backgroundColor: accentColor,
          foregroundColor: primaryColor,
          elevation: 2,
          shape: const CircleBorder(),
        ),
        chipTheme: ChipThemeData(
          backgroundColor: _raised,
          selectedColor: _accentFill,
          side: BorderSide.none,
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 9),
          labelStyle: _type(13, FontWeight.w500, 0),
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: secondaryColor,
          surfaceTintColor: Colors.transparent,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        ),
        bottomSheetTheme: BottomSheetThemeData(
          backgroundColor: secondaryColor,
          surfaceTintColor: Colors.transparent,
          showDragHandle: true,
          shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(34))),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: _raised,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          labelStyle: TextStyle(color: mutedTextColor),
          hintStyle: TextStyle(color: mutedTextColor),
          prefixIconColor: mutedTextColor,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          // No outline on focus either: the cursor and label show it.
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: errorColor),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: errorColor, width: 2),
          ),
        ),
      );
}
