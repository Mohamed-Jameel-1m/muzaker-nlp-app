// muzaker_theme.dart
// Material 3 theme built from Muzaker design tokens
// ثيم التطبيق مبني على Cairo + رموز تصميم مُذاكِر

import 'package:flutter/material.dart';
import 'muzaker_tokens.dart';

class MuzakerTheme {
  MuzakerTheme._();

  static ThemeData light() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: MzColors.brandPrimary,
      brightness: Brightness.light,
      primary: MzColors.brandPrimary,
      onPrimary: MzColors.textOnBrand,
      secondary: MzColors.brandTeal,
      onSecondary: MzColors.textOnBrand,
      error: MzColors.semanticDanger,
      surface: MzColors.bgSurface,
      onSurface: MzColors.textPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: MzColors.bgCanvas,
      fontFamily: 'Cairo',

      // AppBar
      appBarTheme: const AppBarTheme(
        backgroundColor: MzColors.bgSurface,
        foregroundColor: MzColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 1,
        shadowColor: MzColors.borderSubtle,
        titleTextStyle: MzTextStyles.headingSection,
        centerTitle: false,
      ),

      // Cards
      cardTheme: CardThemeData(
        color: MzColors.bgSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: MzRadius.lgBr,
          side: const BorderSide(color: MzColors.borderSubtle, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),

      // Elevated button
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: MzColors.brandPrimary,
          foregroundColor: MzColors.textOnBrand,
          textStyle: MzTextStyles.bodyMedium,
          shape: RoundedRectangleBorder(borderRadius: MzRadius.lgBr),
          padding: const EdgeInsets.symmetric(
            horizontal: MzSpacing.xl,
            vertical: MzSpacing.md,
          ),
          elevation: 0,
        ),
      ),

      // Outlined button
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: MzColors.brandPrimary,
          side: const BorderSide(color: MzColors.brandPrimary),
          textStyle: MzTextStyles.bodyMedium,
          shape: RoundedRectangleBorder(borderRadius: MzRadius.lgBr),
          padding: const EdgeInsets.symmetric(
            horizontal: MzSpacing.xl,
            vertical: MzSpacing.md,
          ),
        ),
      ),

      // Text button
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: MzColors.brandPrimary,
          textStyle: MzTextStyles.bodyMedium,
        ),
      ),

      // Input decoration (TextFormField, TextField)
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: MzColors.bgSubtle,
        hintStyle: MzTextStyles.bodyRegular.copyWith(color: MzColors.textMuted),
        labelStyle: MzTextStyles.captionLabel,
        border: OutlineInputBorder(
          borderRadius: MzRadius.mdBr,
          borderSide: const BorderSide(color: MzColors.borderSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: MzRadius.mdBr,
          borderSide: const BorderSide(color: MzColors.borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: MzRadius.mdBr,
          borderSide: const BorderSide(color: MzColors.brandPrimary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: MzSpacing.lg,
          vertical: MzSpacing.md,
        ),
      ),

      // Chip theme
      chipTheme: ChipThemeData(
        backgroundColor: MzColors.bgIndigoTint,
        labelStyle: MzTextStyles.captionLabel.copyWith(
          color: MzColors.brandPrimary,
        ),
        shape: RoundedRectangleBorder(borderRadius: MzRadius.pillBr),
        padding: const EdgeInsets.symmetric(
          horizontal: MzSpacing.md,
          vertical: MzSpacing.xs,
        ),
        side: const BorderSide(color: MzColors.borderBrand),
      ),

      // BottomNavigationBar
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: MzColors.bgSurface,
        selectedItemColor: MzColors.brandPrimary,
        unselectedItemColor: MzColors.textMuted,
        showSelectedLabels: true,
        showUnselectedLabels: true,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),

      // Divider
      dividerTheme: const DividerThemeData(
        color: MzColors.borderSubtle,
        thickness: 1,
        space: 1,
      ),

      // Text theme
      textTheme: const TextTheme(
        displayLarge: MzTextStyles.displayTitle,
        headlineMedium: MzTextStyles.headingSection,
        titleLarge: MzTextStyles.headingCard,
        bodyLarge: MzTextStyles.bodyMedium,
        bodyMedium: MzTextStyles.bodyRegular,
        labelSmall: MzTextStyles.captionLabel,
      ),
    );
  }

  static ThemeData dark() {
    const darkCanvas = Color(0xFF0B1120);
    const darkSurface = Color(0xFF1E293B);
    const darkBorder = Color(0xFF334155);
    const darkText = Color(0xFFF1F5F9);
    const darkTextSecondary = Color(0xFF94A3B8);

    final colorScheme = ColorScheme.fromSeed(
      seedColor: MzColors.brandPrimary,
      brightness: Brightness.dark,
      primary: const Color(0xFF818CF8),
      onPrimary: Colors.white,
      secondary: MzColors.brandTeal,
      onSecondary: Colors.white,
      error: MzColors.semanticDanger,
      surface: darkSurface,
      onSurface: darkText,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: darkCanvas,
      fontFamily: 'Cairo',
      appBarTheme: const AppBarTheme(
        backgroundColor: darkSurface,
        foregroundColor: darkText,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: darkSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: MzRadius.lgBr,
          side: const BorderSide(color: darkBorder, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: MzColors.brandPrimary,
          foregroundColor: Colors.white,
          textStyle: MzTextStyles.bodyMedium,
          shape: RoundedRectangleBorder(borderRadius: MzRadius.lgBr),
          padding: const EdgeInsets.symmetric(
            horizontal: MzSpacing.xl,
            vertical: MzSpacing.md,
          ),
          elevation: 0,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkSurface,
        hintStyle: MzTextStyles.bodyRegular.copyWith(color: darkTextSecondary),
        border: OutlineInputBorder(
          borderRadius: MzRadius.mdBr,
          borderSide: const BorderSide(color: darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: MzRadius.mdBr,
          borderSide: const BorderSide(color: darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: MzRadius.mdBr,
          borderSide: const BorderSide(color: Color(0xFF818CF8), width: 1.5),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: darkSurface,
        selectedItemColor: Color(0xFF818CF8),
        unselectedItemColor: darkTextSecondary,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      dividerTheme: const DividerThemeData(
        color: darkBorder,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
