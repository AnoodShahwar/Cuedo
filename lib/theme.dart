import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

// Palette from the approved tile design
const cuedoBg = Color(0xFF15121C);
const cuedoBar = Color(0xFF1C1825); // bottom sheet / bars
const cuedoSurface = Color(0xFF241F2E); // raised surfaces
const cuedoRaised = Color(0xFF2E2839);
const cuedoBorder = Color(0xFF332D40);
const cuedoInk = Color(0xFFF4F0E8);
const cuedoMuted = Color(0xFF9A93A8);
const cuedoAccent = Color(0xFFFFB547);
const cuedoOnAccent = Color(0xFF15121C);
const cuedoAccentTint = Color(0xFF33281A);
const cuedoOk = Color(0xFF5CE0A8);
const cuedoOkTint = Color(0xFF173126);
const cuedoDanger = Color(0xFFFF7A6B);

// Place tile colours (used in later steps). Dark ink goes on top of them.
const cuedoTileInk = Color(0xFF15121C);
const cuedoTileColors = <Color>[
  Color(0xFFFF7A6B), // coral
  Color(0xFFB7A4FF), // violet
  Color(0xFF5CE0A8), // mint
  Color(0xFFFFB547), // amber
  Color(0xFF6CC4FF), // sky
  Color(0xFFFF8FCB), // pink
];

// Old names, kept so the existing screens keep compiling.
const cuedoTeal = cuedoAccent;
const cuedoTint = cuedoAccentTint;
const cuedoOnTint = cuedoAccent;

// Headline font (Bricolage Grotesque, weight 800).
TextStyle cuedoHeadline({double size = 28, Color color = cuedoInk}) =>
    GoogleFonts.bricolageGrotesque(
      fontSize: size,
      fontWeight: FontWeight.w800,
      color: color,
    );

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

  // Body font (DM Sans) for all normal text.
  final textTheme = GoogleFonts.dmSansTextTheme(
    ThemeData.dark().textTheme,
  ).apply(bodyColor: cuedoInk, displayColor: cuedoInk);

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    textTheme: textTheme,
    scaffoldBackgroundColor: cuedoBg,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      titleTextStyle: cuedoHeadline(),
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
        side: const BorderSide(color: Color(0xFF4A4258)),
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
      side: const BorderSide(color: Color(0xFF4A4258), width: 2),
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
