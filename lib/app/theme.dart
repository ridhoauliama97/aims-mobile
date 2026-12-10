import 'package:material_ui/material_ui.dart';

abstract final class AimsColors {
  static const ink = Color(0xFF0F172A);
  static const slate = Color(0xFF334155);
  static const muted = Color(0xFF64748B);
  static const paper = Color(0xFFF8FAFC);
  static const surface = Color(0xFFFFFFFF);
  static const border = Color(0xFFE2E8F0);
  static const navy = Color(0xFF1E3A5F);
  static const blue = Color(0xFF2563EB);
  static const comply = Color(0xFF16A34A);
  static const nonComply = Color(0xFFDC2626);
  static const notApplicable = Color(0xFF64748B);
  static const pending = Color(0xFFD97706);
}

abstract final class AppTheme {
  static ThemeData light() {
    final base = ThemeData.light(useMaterial3: true);
    final scheme = ColorScheme.fromSeed(seedColor: AimsColors.blue).copyWith(
      primary: AimsColors.blue,
      onPrimary: Colors.white,
      surface: AimsColors.surface,
      onSurface: AimsColors.ink,
      error: AimsColors.nonComply,
      outline: AimsColors.border,
    );

    final textTheme = base.textTheme
        .apply(
          fontFamily: 'Barlow',
          bodyColor: AimsColors.ink,
          displayColor: AimsColors.ink,
        )
        .copyWith(
          displaySmall: const TextStyle(
            fontFamily: 'Barlow Semi Condensed',
            fontSize: 28,
            height: 1.15,
            fontWeight: FontWeight.w700,
            color: AimsColors.ink,
          ),
          headlineSmall: const TextStyle(
            fontFamily: 'Barlow Semi Condensed',
            fontSize: 22,
            height: 1.2,
            fontWeight: FontWeight.w600,
            color: AimsColors.ink,
          ),
          titleLarge: const TextStyle(
            fontFamily: 'Barlow Semi Condensed',
            fontSize: 20,
            height: 1.2,
            fontWeight: FontWeight.w600,
            color: AimsColors.ink,
          ),
          titleMedium: const TextStyle(
            fontFamily: 'Barlow',
            fontSize: 16,
            height: 1.3,
            fontWeight: FontWeight.w600,
            color: AimsColors.ink,
          ),
          bodyLarge: const TextStyle(
            fontFamily: 'Barlow',
            fontSize: 16,
            height: 1.5,
            color: AimsColors.ink,
          ),
          bodyMedium: const TextStyle(
            fontFamily: 'Barlow',
            fontSize: 16,
            height: 1.5,
            color: AimsColors.ink,
          ),
          bodySmall: const TextStyle(
            fontFamily: 'Barlow',
            fontSize: 14,
            height: 1.45,
            color: AimsColors.slate,
          ),
          labelLarge: const TextStyle(
            fontFamily: 'Barlow',
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
          labelSmall: const TextStyle(
            fontFamily: 'IBM Plex Mono',
            fontSize: 12,
            color: AimsColors.muted,
          ),
        );

    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: AimsColors.paper,
      textTheme: textTheme,
      appBarTheme: const AppBarTheme(
        backgroundColor: AimsColors.navy,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'Barlow Semi Condensed',
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(
            fontFamily: 'Barlow',
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AimsColors.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AimsColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AimsColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AimsColors.blue, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AimsColors.nonComply),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AimsColors.nonComply, width: 1.5),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AimsColors.border,
        thickness: 1,
        space: 1,
      ),
      cardTheme: CardThemeData(
        color: AimsColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AimsColors.border),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AimsColors.ink,
        contentTextStyle: TextStyle(fontFamily: 'Barlow', color: Colors.white),
      ),
    );
  }
}
