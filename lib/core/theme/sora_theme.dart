import 'package:material_ui/material_ui.dart';

import 'sora_colors.dart';

/// Typography Scale from pen.dev — 00 Sora Design System (SF Pro Display)
class SoraTheme {
  SoraTheme._();

  static const String fontFamily = 'SF Pro Display';

  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: SoraColors.bgPrimary,
      primaryColor: SoraColors.accentPrimary,
      fontFamily: fontFamily,
      colorScheme: const ColorScheme.dark(
        primary: SoraColors.accentPrimary,
        surface: SoraColors.surfaceCard,
        onSurface: SoraColors.textPrimary,
      ),
      dividerColor: SoraColors.divider,
      dividerTheme: const DividerThemeData(
        color: SoraColors.divider,
        thickness: 1,
        space: 0,
      ),
    );
  }

  // 32px • Bold • -0.5px — Large Screen Title
  static const TextStyle screenTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 32,
    fontWeight: FontWeight.w700,
    color: SoraColors.textPrimary,
    letterSpacing: -0.5,
    height: 1.15,
  );

  // 20px • SemiBold — Section Header
  static const TextStyle sectionHeader = TextStyle(
    fontFamily: fontFamily,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: SoraColors.textPrimary,
    height: 1.2,
  );

  // 16px • Medium — Song Title / Track List Item
  static const TextStyle songTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w500,
    color: SoraColors.textPrimary,
    height: 1.25,
  );

  // 13px • Regular — Artist / Subtitle
  static const TextStyle artist = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: SoraColors.textSecondary,
    height: 1.3,
  );

  // 11px • Medium — Timestamps / Captions
  static const TextStyle caption = TextStyle(
    fontFamily: fontFamily,
    fontSize: 11,
    fontWeight: FontWeight.w500,
    color: SoraColors.textSecondary,
    height: 1.2,
  );

  // 11px • SemiBold • 0.8px — Section Label (e.g. AUDIO FILES)
  static const TextStyle sectionLabel = TextStyle(
    fontFamily: fontFamily,
    fontSize: 11,
    fontWeight: FontWeight.w600,
    color: SoraColors.textSecondary,
    letterSpacing: 0.8,
    height: 1.2,
  );
}
