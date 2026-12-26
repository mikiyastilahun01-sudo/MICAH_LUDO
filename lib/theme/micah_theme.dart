import 'package:flutter/material.dart';

class MicahColors {
  // የሚካህ ብራንድ ዋና ቀለሞች
  static const Color midnightNavy = Color(0xFF06142B);
  static const Color deepNavy = Color(0xFF030A1A);
  static const Color navySurface = Color(0xFF0B2247);
  static const Color electricCyan = Color(0xFF00C8F0);
  static const Color electricBlue = Color(0xFF168BFF);
  static const Color neonLime = Color(0xFF96FF00);
  static const Color limeDark = Color(0xFF56B800);
  static const Color iceWhite = Color(0xFFF5FAFF);
  static const Color steelGray = Color(0xFF91A5BD);
  static const Color royalGold = Color(0xFFFFC107);
  static const Color teamPurple = Color(0xFF8E44AD);

  // የሉዶ ቦርድ 4 ቀለሞች
  static const Color ludoRed = Color(0xFFE61919);
  static const Color ludoGreen = Color(0xFF09B81A);
  static const Color ludoYellow = Color(0xFFFFC800);
  static const Color ludoBlue = Color(0xFF0077FF);

  static const LinearGradient bgGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [navySurface, midnightNavy, deepNavy],
  );
}
