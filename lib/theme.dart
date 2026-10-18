import 'package:flutter/material.dart';

const cuedoTeal = Color(0xFF17776A);
const cuedoInk = Color(0xFF12302C);
const cuedoBg = Color(0xFFF5F8F7);
const cuedoBorder = Color(0xFFDCE6E3);

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: cuedoTeal,
    primary: cuedoTeal,
    onSurface: cuedoInk,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: cuedoBg,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        color: cuedoInk,
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: cuedoTeal,
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
  );
}
