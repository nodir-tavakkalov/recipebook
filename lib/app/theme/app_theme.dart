import 'package:flutter/material.dart';

class AppTheme {
  static const _primary = Color(0xFF2E7D32);
  static const _text = Color(0xFF212121);
  static const _background = Color(0xFFFAFAF7);

  static final light = ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: _background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: _primary,
      primary: _primary,
      onPrimary: Colors.white,
      secondary: const Color(0xFFFF9800),
      onSecondary: _text,
      surface: Colors.white,
      onSurface: _text,
      onSurfaceVariant: const Color(0xFF757575),
    ),
    appBarTheme: const AppBarThemeData(
      backgroundColor: _background,
      scrolledUnderElevation: 0,
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.white,
      height: 72,
      elevation: 0,
      labelTextStyle: WidgetStatePropertyAll(
        TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
      ),
    ),
  );
}
