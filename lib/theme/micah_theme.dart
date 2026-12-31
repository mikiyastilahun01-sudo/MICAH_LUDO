import 'package:flutter/material.dart';

class MicahColors {
  // === MICAH Brand Palette ===
  static const Color midnightNavy = Color(0xFF06142B);
  static const Color deepNavy = Color(0xFF040D1E);
  static const Color navySurface = Color(0xFF0D2040);
  static const Color cardBg = Color(0xFF0B1A36);
  static const Color cardElevated = Color(0xFF11284E);

  static const Color electricCyan = Color(0xFF00C8F0);
  static const Color electricBlue = Color(0xFF168BFF);
  static const Color neonLime = Color(0xFF96FF00);
  static const Color limeDark = Color(0xFF56B800);

  static const Color iceWhite = Color(0xFFF5FAFF);
  static const Color steelGray = Color(0xFF91A5BD);
  static const Color royalGold = Color(0xFFFFC107);
  static const Color teamPurple = Color(0xFF7C4DFF);

  // የሉዶ ቦርድ 4 ቀለሞች
  static const Color ludoRed = Color(0xFFE62828);
  static const Color ludoGreen = Color(0xFF10B93A);
  static const Color ludoYellow = Color(0xFFFFC400);
  static const Color ludoBlue = Color(0xFF168BFF);

  // ንጹህ ስስ ድንበር (ከተጋነነ Glow ይልቅ)
  static Color get subtleBorder => Colors.white.withAlpha(24);
  static Color get cyanHairline => electricCyan.withAlpha(85);

  static const LinearGradient bgGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF091B3A), midnightNavy, deepNavy],
  );

  static BoxDecoration surfaceCard({
    Color? borderColor,
    double radius = 16,
    bool softGlow = false,
  }) {
    final border = borderColor ?? subtleBorder;
    return BoxDecoration(
      color: cardBg,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: border, width: 1.1),
      boxShadow: [
        BoxShadow(
          color: softGlow
              ? border.withAlpha(38)
              : Colors.black.withAlpha(70),
          blurRadius: softGlow ? 14 : 10,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }
}

class MicahLayout {
  static bool isCompact(BuildContext context) =>
      MediaQuery.of(context).size.height < 700;

  static double hPad(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    if (w < 360) return 12;
    if (w > 480) return 24;
    return 16;
  }
}
