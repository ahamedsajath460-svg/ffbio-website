import 'package:flutter/material.dart';

/// Red + black brand palette used across the whole app.
class Brand {
  static const bg = Color(0xFF070708);
  static const surface = Color(0xFF111113);
  static const surface2 = Color(0xFF1A1A1D);
  static const preview = Color(0xFF050506);
  static const border = Color(0xFF26262A);
  static const red = Color(0xFFE11D2E);
  static const redBright = Color(0xFFFF3B4A);
  static const redDark = Color(0xFF7A0C16);
  static const text = Color(0xFFF4F4F5);
  static const muted = Color(0xFF9A9AA2);

  static ThemeData theme() {
    final scheme = ColorScheme.fromSeed(seedColor: red, brightness: Brightness.dark).copyWith(
      primary: red,
      onPrimary: Colors.white,
      secondary: redBright,
      surface: surface,
      onSurface: text,
      surfaceContainerHighest: surface2,
      onSurfaceVariant: muted,
      outline: border,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      canvasColor: bg,
      dividerColor: border,
      appBarTheme: const AppBarTheme(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        foregroundColor: text,
        elevation: 0,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: surface2,
        contentTextStyle: const TextStyle(color: text),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: red.withOpacity(0.55)),
        ),
      ),
      sliderTheme: const SliderThemeData(inactiveTrackColor: border),
    );
  }
}
