import 'package:flutter/material.dart';

/// Strict minimal palette: cool grey background, white surfaces,
/// one deep conifer accent used sparingly.
class AppPalette {
  static const background = Color(0xFFF7F8FA);
  static const surface = Color(0xFFFFFFFF);
  static const accent = Color(0xFF1B4332);
  static const neutral = Color(0xFFEAEDF0);
  static const text = Color(0xFF1A1D1F);
  static const muted = Color(0xFF6C727F);

  static const darkBackground = Color(0xFF111315);
  static const darkSurface = Color(0xFF1B1E21);
  static const darkAccent = Color(0xFF52B788);
  static const darkOnAccent = Color(0xFF0B1F16);
  static const darkNeutral = Color(0xFF2A2E33);
  static const darkText = Color(0xFFECEEF0);
  static const darkMuted = Color(0xFF9AA0A8);

  /// box-shadow: 0 2px 8px rgba(0, 0, 0, 0.04)
  static const softShadow = [
    BoxShadow(color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, 2)),
  ];
}

class AppTheme {
  static final light = _build(
    brightness: Brightness.light,
    background: AppPalette.background,
    surface: AppPalette.surface,
    accent: AppPalette.accent,
    onAccent: Colors.white,
    neutral: AppPalette.neutral,
    text: AppPalette.text,
    muted: AppPalette.muted,
  );

  static final dark = _build(
    brightness: Brightness.dark,
    background: AppPalette.darkBackground,
    surface: AppPalette.darkSurface,
    accent: AppPalette.darkAccent,
    onAccent: AppPalette.darkOnAccent,
    neutral: AppPalette.darkNeutral,
    text: AppPalette.darkText,
    muted: AppPalette.darkMuted,
  );

  static ThemeData _build({
    required Brightness brightness,
    required Color background,
    required Color surface,
    required Color accent,
    required Color onAccent,
    required Color neutral,
    required Color text,
    required Color muted,
  }) {
    final colors = ColorScheme(
      brightness: brightness,
      primary: accent,
      onPrimary: onAccent,
      primaryContainer: neutral,
      onPrimaryContainer: accent,
      secondary: muted,
      onSecondary: surface,
      secondaryContainer: neutral,
      onSecondaryContainer: text,
      tertiary: accent,
      onTertiary: onAccent,
      error: const Color(0xFFC62828),
      onError: Colors.white,
      surface: surface,
      onSurface: text,
      onSurfaceVariant: muted,
      surfaceContainerLowest: surface,
      surfaceContainerLow: surface,
      surfaceContainer: surface,
      surfaceContainerHigh: surface,
      surfaceContainerHighest: neutral,
      outline: muted,
      outlineVariant: neutral,
      surfaceTint: Colors.transparent,
    );
    final noBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colors,
      scaffoldBackgroundColor: background,
      appBarTheme: AppBarThemeData(
        backgroundColor: background,
        foregroundColor: text,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: surface,
        hintStyle: TextStyle(color: muted),
        prefixIconColor: muted,
        suffixIconColor: muted,
        border: noBorder,
        enabledBorder: noBorder,
        disabledBorder: noBorder,
        focusedBorder: noBorder.copyWith(
          borderSide: BorderSide(color: accent, width: 1.5),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: neutral,
        selectedColor: accent,
        labelStyle: TextStyle(color: text, fontWeight: FontWeight.w600),
        secondaryLabelStyle: TextStyle(
          color: onAccent,
          fontWeight: FontWeight.w600,
        ),
        iconTheme: IconThemeData(color: text, size: 18),
        side: BorderSide.none,
        showCheckmark: false,
        shape: const StadiumBorder(),
      ),
      dividerTheme: DividerThemeData(color: neutral, space: 1),
      dialogTheme: DialogThemeData(backgroundColor: surface),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        height: 72,
        elevation: 0,
        indicatorColor: Colors.transparent,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected) ? accent : muted,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: states.contains(WidgetState.selected) ? accent : muted,
          ),
        ),
      ),
    );
  }
}
