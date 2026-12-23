import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// Palette sampled from the design PDF.
const kGreen = Color(0xFF083D36); // headers
const kGreenDeep = Color(0xFF062F2B); // bottom bar / dark surfaces
const kTeal = Color(0xFF0F5F56);
const kGold = Color(0xFFCDA955);
const kGoldLight = Color(0xFFE9CC88);
const kCream = Color(0xFFFBF8F1); // screen background
const kBeige = Color(0xFFF3E9D2); // icon circles, chips
const kInk = Color(0xFF0B2E29); // main text
const kBlue = Color(0xFF1E4F8A);

const kGoldGradient = LinearGradient(colors: [kGold, kGoldLight]);
const kTealGradient = LinearGradient(colors: [kTeal, kGreen], begin: Alignment.topLeft, end: Alignment.bottomRight);
const kProgressGradient = LinearGradient(colors: [kTeal, kGold]);

/// Kept for older references.
const kPrimary = kTeal;

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: kTeal, primary: kTeal, secondary: kGold, surface: kCream);
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, scaffoldBackgroundColor: kCream);
  return base.copyWith(
    textTheme: GoogleFonts.cairoTextTheme(base.textTheme).apply(bodyColor: kInk, displayColor: kInk),
    cardTheme: CardThemeData(
      elevation: 0,
      color: Colors.white,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFEDE6D3)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE6DDC4))),
      enabledBorder:
          OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE6DDC4))),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: kGold, width: 1.5)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: kTeal,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: kTeal,
        minimumSize: const Size.fromHeight(48),
        side: const BorderSide(color: kTeal),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(backgroundColor: kGreen, contentTextStyle: TextStyle(color: Colors.white)),
  );
}
