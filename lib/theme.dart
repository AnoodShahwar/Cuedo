import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// Palette from the design
const cuedoBg = Color(0xFF0D0F14);
const cuedoBar = Color(0xFF12151C);
const cuedoSurface = Color(0xFF151922);
const cuedoRaised = Color(0xFF1E2430);
const cuedoBorder = Color(0xFF232938);
const cuedoInk = Color(0xFFEEF1F6);
const cuedoMuted = Color(0xFF8C95A8);
const cuedoAccent = Color(0xFFFFB454);
const cuedoOnAccent = Color(0xFF1A1206);
const cuedoAccentTint = Color(0xFF2A2012);
const cuedoOk = Color(0xFF4ADE80);
const cuedoOkTint = Color(0xFF12281C);
const cuedoDanger = Color(0xFFF87171);

// Old names, kept so the existing screens keep compiling.
const cuedoTeal = cuedoAccent;
const cuedoTint = cuedoAccentTint;
const cuedoOnTint = cuedoAccent;

ThemeData buildTheme() {
  const scheme = ColorScheme.dark(
    primary: cuedoAccent,
    onPrimary: cuedoOnAccent,
    secondary: cuedoAccent,
    onSecondary: cuedoOnAccent,
    surface: cuedoSurface,
    onSurface: cuedoInk,
    onSurfaceVariant: cuedoMuted,
    outline: cuedoBorder,
    outlineVariant: cuedoBorder,
    error: cuedoDanger,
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
      systemOverlayStyle: SystemUiOverlayStyle.light,
      titleTextStyle: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        color: cuedoInk,
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: cuedoAccent,
      foregroundColor: cuedoOnAccent,
      shape: StadiumBorder(),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: cuedoAccent,
        foregroundColor: cuedoOnAccent,
        disabledBackgroundColor: cuedoRaised,
        disabledForegroundColor: cuedoMuted,
        shape: const StadiumBorder(),
        minimumSize: const Size(64, 52),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: cuedoInk,
        side: const BorderSide(color: Color(0xFF3A4357)),
        shape: const StadiumBorder(),
        minimumSize: const Size(64, 46),
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: cuedoAccent),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: cuedoSurface,
      hintStyle: const TextStyle(color: cuedoMuted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: cuedoBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: cuedoBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: cuedoAccent),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: cuedoRaised,
      selectedColor: cuedoAccentTint,
      checkmarkColor: cuedoAccent,
      side: const BorderSide(color: cuedoBorder),
      labelStyle: const TextStyle(color: cuedoInk, fontWeight: FontWeight.w600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? cuedoOnAccent : cuedoMuted,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? cuedoAccent : cuedoRaised,
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) =>
            s.contains(WidgetState.selected) ? cuedoAccent : Colors.transparent,
      ),
      checkColor: const WidgetStatePropertyAll(cuedoOnAccent),
      side: const BorderSide(color: Color(0xFF3A4357), width: 2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: cuedoSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: cuedoRaised,
      contentTextStyle: TextStyle(color: cuedoInk),
    ),
    dividerTheme: const DividerThemeData(color: cuedoBorder),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: cuedoBar,
      indicatorColor: Colors.transparent,
      height: 72,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: s.contains(WidgetState.selected) ? cuedoAccent : cuedoMuted,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          color: s.contains(WidgetState.selected) ? cuedoAccent : cuedoMuted,
        ),
      ),
    ),
  );
}
