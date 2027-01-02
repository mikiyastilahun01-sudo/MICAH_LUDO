import 'package:flutter/material.dart';

class MicahColors {
  static const Color midnightNavy = Color(0xFF050F26);
  static const Color deepNavy = Color(0xFF081A3E);
  static const Color cardBg = Color(0xFF0B224D);
  static const Color cardElevated = Color(0xFF13346D);
  static const Color glossBlueTop = Color(0xFF16428A);
  static const Color glossBlueBottom = Color(0xFF07193B);

  static const Color electricBlue = Color(0xFF168BFF);
  static const Color electricCyan = Color(0xFF00D4FF);
  static const Color neonLime = Color(0xFF96FF00);
  static const Color neonLimeDark = Color(0xFF39C900);
  static const Color royalGold = Color(0xFFFFC107);
  static const Color neonAmber = Color(0xFFFF9800);
  static const Color neonPurple = Color(0xFFB43BFF);

  static const Color iceWhite = Color(0xFFF5FAFF);
  static const Color steelGray = Color(0xFF8FB0D9);

  static const Color subtleBorder = Color(0xFF1F4D8F);
  static const Color cyanHairline = Color(0x8800D4FF);

  static const Color ludoRed = Color(0xFFFF3B5C);
  static const Color ludoGreen = Color(0xFF00D26A);
  static const Color ludoYellow = Color(0xFFFFC800);
  static const Color ludoBlue = Color(0xFF1E90FF);

  static const LinearGradient bgGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFF0A2454),
      Color(0xFF061533),
      Color(0xFF030B1E),
    ],
  );

  static BoxDecoration surfaceCard({
    Color? borderColor,
    double radius = 18,
    bool softGlow = false,
  }) {
    final border = borderColor ?? subtleBorder;
    return BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF112F63),
          Color(0xFF081B3E),
        ],
      ),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: border, width: softGlow ? 1.6 : 1.2),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withAlpha(105),
          blurRadius: 12,
          offset: const Offset(0, 5),
        ),
        if (softGlow)
          BoxShadow(
            color: border.withAlpha(90),
            blurRadius: 18,
            spreadRadius: 0.5,
          ),
      ],
    );
  }
}

class MicahLayout {
  static bool isCompact(BuildContext context) =>
      MediaQuery.of(context).size.height < 720;
}
