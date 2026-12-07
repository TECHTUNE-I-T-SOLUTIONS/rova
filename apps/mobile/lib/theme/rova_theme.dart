import 'package:flutter/material.dart';

class RovaColors {
  const RovaColors._();

  static const navy = Color(0xFF102A43);
  static const blue = Color(0xFF2563EB);
  static const teal = Color(0xFF0F9D91);
  static const amber = Color(0xFFF4B740);
  static const slate = Color(0xFF64748B);
  static const shadow = Color(0x1A143E59);
  static const canvas = Color(0xFFF5F8FC);
  static const ink = Color(0xFF183450);
  static const muted = Color(0xFF718198);
  static const line = Color(0xFFE3EAF2);
  static const coral = Color(0xFFD76556);
  static const success = Color(0xFF20A18F);
}

class RovaTheme {
  const RovaTheme._();

  static ThemeData get light {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: RovaColors.blue,
      onPrimary: Colors.white,
      primaryContainer: Color(0xFFE8F0FE),
      onPrimaryContainer: RovaColors.navy,
      secondary: RovaColors.teal,
      onSecondary: Colors.white,
      secondaryContainer: Color(0xFFEAF4F3),
      onSecondaryContainer: RovaColors.navy,
      tertiary: RovaColors.amber,
      onTertiary: RovaColors.navy,
      error: RovaColors.coral,
      onError: Colors.white,
      surface: Colors.white,
      onSurface: RovaColors.navy,
      surfaceContainerHighest: RovaColors.canvas,
      onSurfaceVariant: RovaColors.muted,
      outline: RovaColors.line,
      outlineVariant: Color(0xFFD4DEEA),
      shadow: Color(0x1A143E59),
      scrim: Color(0x80102A43),
      inverseSurface: RovaColors.navy,
      onInverseSurface: Colors.white,
      inversePrimary: Color(0xFFA9C6FF),
      surfaceTint: RovaColors.blue,
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: RovaColors.canvas,
      fontFamily: 'Arial',
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: RovaColors.navy,
        surfaceTintColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          color: RovaColors.navy,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
          side: BorderSide(color: RovaColors.line),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: RovaColors.blue,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
          ),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: RovaColors.navy,
          minimumSize: const Size.fromHeight(52),
          side: const BorderSide(color: RovaColors.line),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
          ),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: const TextStyle(color: Color(0xFF9AA7B6), fontSize: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: const BorderSide(color: RovaColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: const BorderSide(color: RovaColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: const BorderSide(color: RovaColors.blue, width: 2),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.white,
        selectedItemColor: RovaColors.blue,
        unselectedItemColor: RovaColors.slate,
        selectedIconTheme: IconThemeData(size: 22),
        unselectedIconTheme: IconThemeData(size: 22),
        showSelectedLabels: true,
        showUnselectedLabels: true,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: RovaColors.canvas,
        selectedColor: RovaColors.blue.withValues(alpha: 0.12),
        side: const BorderSide(color: RovaColors.line),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(10)),
        ),
        labelStyle: const TextStyle(
          color: RovaColors.ink,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );

    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: RovaColors.navy,
        displayColor: RovaColors.navy,
      ).copyWith(
        headlineLarge: const TextStyle(
          fontSize: 30,
          height: 1.1,
          fontWeight: FontWeight.w800,
          letterSpacing: -1.2,
          color: RovaColors.navy,
        ),
        headlineMedium: const TextStyle(
          fontSize: 22,
          height: 1.15,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.7,
          color: RovaColors.navy,
        ),
        titleLarge: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: RovaColors.navy,
        ),
        titleMedium: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: RovaColors.navy,
        ),
        bodyMedium: const TextStyle(
          fontSize: 13,
          height: 1.5,
          color: RovaColors.ink,
        ),
        bodySmall: const TextStyle(
          fontSize: 12,
          height: 1.45,
          color: RovaColors.muted,
        ),
        labelSmall: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.1,
          color: RovaColors.teal,
        ),
      ),
    );
  }
}
