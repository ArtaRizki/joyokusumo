import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Navy palette (from Laravel theme)
  static const navy50 = Color(0xFFF0F4F8);
  static const navy100 = Color(0xFFD9E2EC);
  static const navy200 = Color(0xFFBCCCDC);
  static const navy300 = Color(0xFF9FB3C8);
  static const navy400 = Color(0xFF627D98);
  static const navy500 = Color(0xFF334E68);
  static const navy600 = Color(0xFF243B53);
  static const navy700 = Color(0xFF1A2F44);
  static const navy800 = Color(0xFF102A43);
  static const navy900 = Color(0xFF0A1929);

  // Army palette
  static const army50 = Color(0xFFF4F7F0);
  static const army100 = Color(0xFFE2EBD5);
  static const army200 = Color(0xFFC5D6AB);
  static const army300 = Color(0xFFA8C181);
  static const army400 = Color(0xFF7A9E4E);
  static const army500 = Color(0xFF556B2F);
  static const army600 = Color(0xFF4A5D29);
  static const army700 = Color(0xFF3E4F23);
  static const army800 = Color(0xFF32411D);
  static const army900 = Color(0xFF263317);

  // Status colors
  static const hadirBg = Color(0xFFDCFCE7);
  static const hadirText = Color(0xFF166534);
  static const hadirDark = Color(0xFF22C55E);

  static const terlambatBg = Color(0xFFFEF9C3);
  static const terlambatText = Color(0xFF854D0E);
  static const terlambatDark = Color(0xFFEAB308);

  static const izinBg = Color(0xFFDBEAFE);
  static const izinText = Color(0xFF1E40AF);
  static const izinDark = Color(0xFF3B82F6);

  static const dangerBg = Color(0xFFFEE2E2);
  static const dangerText = Color(0xFF991B1B);
  static const danger = Color(0xFFEF4444);

  // Dark mode
  static const darkBg = Color(0xFF0F172A);
  static const darkCard = Color(0xFF1E293B);
  static const darkBorder = Color(0xFF334155);
  static const darkText = Color(0xFFF1F5F9);
  static const darkTextSecondary = Color(0xFF94A3B8);

  // Gradient
  static const gradientNavy = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [navy800, navy900],
  );

  static const gradientArmy = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [army500, army700],
  );

  static const gradientAuth = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [navy900, Color(0xFF0D2137), navy800],
  );
}
