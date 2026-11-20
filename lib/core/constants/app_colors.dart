import 'package:flutter/material.dart';

class AppColors {
  static const bg = Color(0xFF08090F);
  static const panel = Color(0xCC12141F); // 80% opaque
  static const card = Color(0xBB1A1C2E); // 73% opaque
  static const cardSolid = Color(0xFF1A1C2E);
  static const cardSolidLight = Color(0xFF24273E);
  static const border = Color(0x44FFFFFF);
  static const borderLight = Color(0x22FFFFFF);
  
  // Accents
  static const accent = Color(0xFF7C4DFF);
  static const accentLight = Color(0xFFB388FF);
  static const cyan = Color(0xFF00E5FF);
  static const coral = Color(0xFFFF6B6B);
  static const green = Color(0xFF69F0AE);
  static const amber = Color(0xFFFFD54F);
  static const orange = Color(0xFFFF9800);
  
  // Text
  static const textPrimary = Color(0xFFF0F0F8);
  static const textSecondary = Color(0xFFB0B0CC);
  static const textMuted = Color(0xFF7070A0);

  // Gradient accents
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF7C4DFF), Color(0xFF00E5FF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient fireGradient = LinearGradient(
    colors: [Color(0xFFFF5252), Color(0xFFFF9800)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

