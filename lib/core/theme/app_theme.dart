import 'package:flutter/material.dart';

abstract final class AppTheme {
  static const blue = Color(0xFF074585);
  static const ink = Color(0xFF15253D);
  static const background = Color(0xFFF5F8FC);
  static const line = Color(0xFFD5E1EE);
  static const muted = Color(0xFF52667E);
  static const success = Color(0xFF21966B);
  static const error = Color(0xFFDC3545);

  static const radius = BorderRadius.all(Radius.circular(12));
  static const outline = OutlineInputBorder(
    borderRadius: radius,
    borderSide: BorderSide(color: line),
  );

  static final light = ThemeData(
    useMaterial3: true,
    fontFamily: 'Roboto',
    scaffoldBackgroundColor: background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: blue,
      primary: blue,
      onSurface: ink,
      surface: Colors.white,
      error: error,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: blue,
      foregroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      titleSpacing: 16,
      toolbarHeight: 68,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontFamily: 'Roboto',
        fontWeight: FontWeight.w700,
        fontSize: 21,
      ),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: outline,
      enabledBorder: outline,
      labelStyle: TextStyle(color: muted),
      floatingLabelStyle: TextStyle(color: blue),
      prefixIconColor: blue,
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 17),
      constraints: BoxConstraints(minHeight: 56),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 50),
        shape: const RoundedRectangleBorder(borderRadius: radius),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 50),
        side: const BorderSide(color: line),
        shape: const RoundedRectangleBorder(borderRadius: radius),
      ),
    ),
    textTheme: const TextTheme(
      headlineSmall: TextStyle(
        fontWeight: FontWeight.w800,
        letterSpacing: -.45,
      ),
      titleLarge: TextStyle(fontWeight: FontWeight.w700, letterSpacing: -.25),
      titleMedium: TextStyle(fontWeight: FontWeight.w700),
    ),
  );
}
