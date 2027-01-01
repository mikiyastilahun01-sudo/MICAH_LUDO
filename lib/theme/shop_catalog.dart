import 'package:flutter/material.dart';
import 'micah_theme.dart';

class BoardThemeSpec {
  final String id;
  final String nameKey;
  final String descKey;
  final int price;
  final Color frameColor;
  final Color borderColor;
  final Color glowColor;
  final Color trackBg;
  final Color gridColor;
  final Color redColor;
  final Color greenColor;
  final Color yellowColor;
  final Color blueColor;
  final bool hasTibebAccent;
  final bool isWoodFrame;

  const BoardThemeSpec({
    required this.id,
    required this.nameKey,
    required this.descKey,
    required this.price,
    required this.frameColor,
    required this.borderColor,
    required this.glowColor,
    required this.trackBg,
    required this.gridColor,
    required this.redColor,
    required this.greenColor,
    required this.yellowColor,
    required this.blueColor,
    this.hasTibebAccent = false,
    this.isWoodFrame = false,
  });
}

class DiceSkinSpec {
  final String id;
  final String nameKey;
  final int price;
  final Color bodyLight;
  final Color bodyShadow;
  final Color borderColor;
  final Color pipColor;
  final Color sixPipColor;

  const DiceSkinSpec({
    required this.id,
    required this.nameKey,
    required this.price,
    required this.bodyLight,
    required this.bodyShadow,
    required this.borderColor,
    required this.pipColor,
    required this.sixPipColor,
  });
}

class ShopCatalog {
  static const List<BoardThemeSpec> boardThemes = [
    BoardThemeSpec(
      id: 'cyber_neon',
      nameKey: 'theme_cyber_neon',
      descKey: 'theme_cyber_neon_desc',
      price: 0,
      frameColor: MicahColors.midnightNavy,
      borderColor: MicahColors.electricCyan,
      glowColor: MicahColors.electricCyan,
      trackBg: MicahColors.iceWhite,
      gridColor: Color(0xFF1E293B),
      redColor: MicahColors.ludoRed,
      greenColor: MicahColors.ludoGreen,
      yellowColor: MicahColors.ludoYellow,
      blueColor: MicahColors.ludoBlue,
    ),
    BoardThemeSpec(
      id: 'royal_wood',
      nameKey: 'theme_royal_wood',
      descKey: 'theme_royal_wood_desc',
      price: 1200,
      frameColor: Color(0xFF3E2212),
      borderColor: MicahColors.royalGold,
      glowColor: MicahColors.royalGold,
      trackBg: Color(0xFFFAF3E0),
      gridColor: Color(0xFF5C3A21),
      redColor: Color(0xFFC82829),
      greenColor: Color(0xFF1B8A4B),
      yellowColor: Color(0xFFE5A400),
      blueColor: Color(0xFF1D5BBF),
      isWoodFrame: true,
    ),
    BoardThemeSpec(
      id: 'abyssinia_heritage',
      nameKey: 'theme_abyssinia',
      descKey: 'theme_abyssinia_desc',
      price: 2000,
      frameColor: Color(0xFF0A1D37),
      borderColor: Color(0xFFFFC107),
      glowColor: Color(0xFF00C853),
      trackBg: Color(0xFFFDFBF4),
      gridColor: Color(0xFF263850),
      redColor: Color(0xFFD62828),
      greenColor: Color(0xFF0F9D58),
      yellowColor: Color(0xFFF4B400),
      blueColor: Color(0xFF1565C0),
      hasTibebAccent: true,
    ),
    BoardThemeSpec(
      id: 'obsidian_esports',
      nameKey: 'theme_obsidian',
      descKey: 'theme_obsidian_desc',
      price: 3500,
      frameColor: Color(0xFF0E1015),
      borderColor: Color(0xFFFF3D5A),
      glowColor: Color(0xFFFF5722),
      trackBg: Color(0xFFE8EEF5),
      gridColor: Color(0xFF181C24),
      redColor: Color(0xFFFF2E55),
      greenColor: Color(0xFF00E676),
      yellowColor: Color(0xFFFFAB00),
      blueColor: Color(0xFF2979FF),
    ),
  ];

  static const List<DiceSkinSpec> diceSkins = [
    DiceSkinSpec(
      id: 'classic_white',
      nameKey: 'dice_classic',
      price: 0,
      bodyLight: Color(0xFFFFFFFF),
      bodyShadow: Color(0xFFB5C7DF),
      borderColor: Color(0xFF7B93B2),
      pipColor: MicahColors.midnightNavy,
      sixPipColor: MicahColors.ludoRed,
    ),
    DiceSkinSpec(
      id: 'neon_cyber',
      nameKey: 'dice_neon_cyber',
      price: 800,
      bodyLight: Color(0xFF1C355E),
      bodyShadow: Color(0xFF071226),
      borderColor: MicahColors.electricCyan,
      pipColor: MicahColors.electricCyan,
      sixPipColor: MicahColors.neonLime,
    ),
    DiceSkinSpec(
      id: 'royal_gold',
      nameKey: 'dice_royal_gold',
      price: 1500,
      bodyLight: Color(0xFFFFE082),
      bodyShadow: Color(0xFFB27B00),
      borderColor: Color(0xFFFFF3C4),
      pipColor: Color(0xFF1A1200),
      sixPipColor: Color(0xFFB71C1C),
    ),
    DiceSkinSpec(
      id: 'obsidian_crimson',
      nameKey: 'dice_obsidian',
      price: 2200,
      bodyLight: Color(0xFF2B303A),
      bodyShadow: Color(0xFF090B0E),
      borderColor: Color(0xFFFF3D5A),
      pipColor: Color(0xFFFF5252),
      sixPipColor: MicahColors.royalGold,
    ),
  ];

  static BoardThemeSpec boardThemeById(String id) => boardThemes.firstWhere(
        (t) => t.id == id,
        orElse: () => boardThemes.first,
      );

  static DiceSkinSpec diceSkinById(String id) => diceSkins.firstWhere(
        (d) => d.id == id,
        orElse: () => diceSkins.first,
      );
}
