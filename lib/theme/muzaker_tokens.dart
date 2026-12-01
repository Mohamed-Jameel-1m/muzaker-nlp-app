// muzaker_tokens.dart
// Design tokens — mirrors Figma variable collections exactly
// رموز التصميم — مطابقة لمتغيرات فيجما

import 'package:flutter/material.dart';

/// ── Colors (Figma: Muzaker/Colors) ──────────────────────────────────────────
abstract class MzColors {
  // Backgrounds
  static const Color bgCanvas = Color(0xFFF8FAFC);
  static const Color bgSurface = Color(0xFFFFFFFF);
  static const Color bgSubtle = Color(0xFFF1F5F9);
  static const Color bgIndigoTint = Color(0xFFEEF2FF);
  static const Color bgTealTint = Color(0xFFCCFBF1);
  static const Color bgEmeraldTint = Color(0xFFD1FAE5);
  static const Color bgAmberTint = Color(0xFFFEF3C7);
  static const Color bgRoseTint = Color(0xFFFFE4E6);

  // Brand
  static const Color brandPrimary = Color(0xFF4F46E5);
  static const Color brandPrimaryDark = Color(0xFF3730A3);
  static const Color brandTeal = Color(0xFF0D9488);

  // Semantic
  static const Color semanticSuccess = Color(0xFF10B981);
  static const Color semanticWarning = Color(0xFFF59E0B);
  static const Color semanticDanger = Color(0xFFEF4444);

  // Text
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF94A3B8);
  static const Color textOnBrand = Color(0xFFFFFFFF);

  // Border
  static const Color borderSubtle = Color(0xFFE2E8F0);
  static const Color borderBrand = Color(0xFFC7D2FE);
}

/// ── Spacing (Figma: Muzaker/Spacing) ────────────────────────────────────────
abstract class MzSpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;
}

/// ── Border Radius (Figma: Muzaker/Radius) ────────────────────────────────────
abstract class MzRadius {
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 22.0;
  static const double pill = 999.0;

  static BorderRadius get smBr => BorderRadius.circular(sm);
  static BorderRadius get mdBr => BorderRadius.circular(md);
  static BorderRadius get lgBr => BorderRadius.circular(lg);
  static BorderRadius get xlBr => BorderRadius.circular(xl);
  static BorderRadius get pillBr => BorderRadius.circular(pill);
}

/// ── Elevation / Shadows ───────────────────────────────────────────────────────
abstract class MzShadows {
  static const List<BoxShadow> card = [
    BoxShadow(
      color: Color(0x14000000), // 8% black
      blurRadius: 16,
      offset: Offset(0, 4),
    ),
    BoxShadow(
      color: Color(0x0A000000), // 4% black
      blurRadius: 4,
      offset: Offset(0, 1),
    ),
  ];

  static const List<BoxShadow> hero = [
    BoxShadow(
      color: Color(0x284F46E5), // 16% brand
      blurRadius: 32,
      offset: Offset(0, 12),
    ),
  ];

  static const List<BoxShadow> bottomNav = [
    BoxShadow(
      color: Color(0x1E000000),
      blurRadius: 20,
      offset: Offset(0, -4),
    ),
  ];
}

/// ── Text Styles (Figma: Cairo font family) ───────────────────────────────────
abstract class MzTextStyles {
  static const String _cairo = 'Cairo';
  static const String _mono = 'JetBrainsMono';

  static const TextStyle displayTitle = TextStyle(
    fontFamily: _cairo,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.25,
    color: MzColors.textPrimary,
    letterSpacing: -0.5,
  );

  static const TextStyle headingSection = TextStyle(
    fontFamily: _cairo,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 1.3,
    color: MzColors.textPrimary,
  );

  static const TextStyle headingCard = TextStyle(
    fontFamily: _cairo,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.4,
    color: MzColors.textPrimary,
  );

  static const TextStyle bodyRegular = TextStyle(
    fontFamily: _cairo,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.6,
    color: MzColors.textSecondary,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontFamily: _cairo,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.6,
    color: MzColors.textPrimary,
  );

  static const TextStyle captionLabel = TextStyle(
    fontFamily: _cairo,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.4,
    color: MzColors.textMuted,
    letterSpacing: 0.1,
  );

  static const TextStyle monoMetric = TextStyle(
    fontFamily: _mono,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 1.4,
    color: MzColors.textPrimary,
  );
}
