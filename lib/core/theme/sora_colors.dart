import 'package:flutter/material.dart';

/// Color Palette from pen.dev — 00 Sora Design System
class SoraColors {
  SoraColors._();

  // 01 Color Palette
  static const Color bgPrimary = Color(0xFF0D0D0F);       // Deep obsidian canvas
  static const Color surfaceCard = Color(0xFF1A1A1E);      // Elevated containers
  static const Color glassSurface = Color(0xBF242429);     // #242429 @ 75%
  static const Color glassDark = Color(0x80121216);        // Dark translucent blur glass (~50%)
  static const Color glassBorder = Color(0x14FFFFFF);      // #FFFFFF @ 8%
  static const Color divider = Color(0xFF2C2C32);          // 1px subtle separators

  // Typography
  static const Color textPrimary = Color(0xFFF5F5F7);     // Headings & active titles
  static const Color textSecondary = Color(0xFF8E8E93);   // Artists, metadata, icons
  static const Color textMuted = Color(0xFF5A5A60);       // Inactive states & labels

  // Brand & Interactive Accents
  static const Color accentPrimary = Color(0xFFFA2D48);   // Play, active, progress
  static const Color accentTint = Color(0x22FA2D48);

  // Bottom Navigation Active Tab (from G9LpAW in pen.dev)
  static const Color navActive = Color(0xFF0A84FF);
  static const Color navActivePill = Color(0x1F0A84FF);   // #0A84FF @ 12%

  // Now Playing Scrubber Active Bar (from DxHar in pen.dev)
  static const Color scrubberActive = Color(0xFF8F8F94);
}
