import 'package:material_ui/material_ui.dart';

abstract final class AimsColors {
  static const ink = Color(0xFF111C2E);
  static const slate = Color(0xFF344054);
  static const muted = Color(0xFF667085);
  static const paper = Color(0xFFF5F2EC);
  static const surface = Color(0xFFFFFFFF);
  static const border = Color(0xFFE4E0D6);
  static const navy = Color(0xFF1E3A5F);
  static const blue = Color(0xFF2563EB);
  static const comply = Color(0xFF15803D);
  static const nonComply = Color(0xFFB42318);
  static const notApplicable = Color(0xFF667085);
  static const pending = Color(0xFFB54708);
}

abstract final class AppTheme {
  static ThemeData light() {
    final base = ThemeData.light(useMaterial3: true);
    final scheme = ColorScheme.fromSeed(seedColor: AimsColors.blue).copyWith(
      primary: AimsColors.blue,
      onPrimary: Colors.white,
      secondary: AimsColors.navy,
      surface: AimsColors.surface,
      onSurface: AimsColors.ink,
      error: AimsColors.nonComply,
      outline: AimsColors.border,
    );

    const bodyFont = 'Plus Jakarta Sans';
    final textTheme = base.textTheme
        .apply(
          fontFamily: bodyFont,
          bodyColor: AimsColors.ink,
          displayColor: AimsColors.ink,
        )
        .copyWith(
          displaySmall: const TextStyle(
            fontFamily: bodyFont,
            fontSize: 30,
            height: 1.2,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.6,
            color: AimsColors.ink,
          ),
          headlineSmall: const TextStyle(
            fontFamily: bodyFont,
            fontSize: 24,
            height: 1.25,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            color: AimsColors.ink,
          ),
          titleLarge: const TextStyle(
            fontFamily: bodyFont,
            fontSize: 18,
            height: 1.33,
            fontWeight: FontWeight.w700,
            color: AimsColors.ink,
          ),
          titleMedium: const TextStyle(
            fontFamily: bodyFont,
            fontSize: 15,
            height: 1.33,
            fontWeight: FontWeight.w600,
            color: AimsColors.ink,
          ),
          bodyLarge: const TextStyle(
            fontFamily: bodyFont,
            fontSize: 16,
            height: 1.5,
            color: AimsColors.ink,
          ),
          bodyMedium: const TextStyle(
            fontFamily: bodyFont,
            fontSize: 14,
            height: 1.43,
            color: AimsColors.ink,
          ),
          bodySmall: const TextStyle(
            fontFamily: bodyFont,
            fontSize: 12,
            height: 1.33,
            color: AimsColors.muted,
          ),
          labelLarge: const TextStyle(
            fontFamily: bodyFont,
            fontSize: 14,
            height: 1.43,
            fontWeight: FontWeight.w600,
          ),
          labelSmall: const TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontSize: 11,
            height: 1.27,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.3,
            color: AimsColors.muted,
          ),
        );

    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: AimsColors.paper,
      textTheme: textTheme,
      appBarTheme: const AppBarTheme(
        backgroundColor: AimsColors.paper,
        foregroundColor: AimsColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        shape: Border(bottom: BorderSide(color: AimsColors.border)),
        titleTextStyle: TextStyle(
          fontFamily: bodyFont,
          fontSize: 20,
          height: 1.3,
          fontWeight: FontWeight.w600,
          color: AimsColors.ink,
        ),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: AimsColors.ink,
        unselectedLabelColor: AimsColors.muted,
        indicatorColor: AimsColors.navy,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: AimsColors.border,
        labelStyle: TextStyle(
          fontFamily: bodyFont,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: TextStyle(
          fontFamily: bodyFont,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          backgroundColor: AimsColors.blue,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(
            fontFamily: bodyFont,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          foregroundColor: AimsColors.ink,
          side: const BorderSide(color: AimsColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(
            fontFamily: bodyFont,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AimsColors.blue,
          textStyle: const TextStyle(
            fontFamily: bodyFont,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AimsColors.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AimsColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AimsColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AimsColors.blue, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AimsColors.nonComply),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AimsColors.nonComply, width: 1.5),
        ),
        labelStyle: const TextStyle(
          fontFamily: bodyFont,
          fontSize: 14,
          color: AimsColors.muted,
        ),
        hintStyle: const TextStyle(
          fontFamily: bodyFont,
          fontSize: 14,
          color: AimsColors.muted,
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
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AimsColors.border),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AimsColors.ink,
        contentTextStyle: TextStyle(
          fontFamily: bodyFont,
          color: Colors.white,
        ),
      ),
    );
  }
}
