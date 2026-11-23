import 'package:flutter/material.dart';

/// Professional Athletic Design System — Inspired by modern performance apps
/// (Hevy, Strong, Strava, Whoop, Apple Fitness+)
class AppColors {
  // Base Canvas & Matte Surfaces
  static const Color bg = Color(0xFF0C0D12);            // Deep obsidian canvas
  static const Color panel = Color(0xFF13151E);         // Structural sidebar/dock
  static const Color card = Color(0xFF171924);          // Primary card surface
  static const Color cardSolid = Color(0xFF171924);     // Standard solid card
  static const Color cardSolidLight = Color(0xFF1F2230);// Elevated card / chip / input fill
  static const Color cardElevated = Color(0xFF262A3B);  // Active row / focus surface
  
  // Precision Hairline Borders (Crisp 1px, never gradient borders)
  static const Color border = Color(0xFF272B3C);
  static const Color borderLight = Color(0xFF202331);
  static const Color borderFocus = Color(0xFF3E455E);

  // Signature Athletic Accent: High-contrast Kinetic Volt
  static const Color accent = Color(0xFFCCFF00);        // Kinetic Volt
  static const Color accentLight = Color(0xFFD8FF33);   // High-vis highlight
  static const Color accentDark = Color(0xFFA8D400);    // Pressed / Active
  static const Color accentMuted = Color(0x26CCFF00);   // 15% tint for badges/highlights

  // Semantic Performance Accents (Carefully purpose-driven)
  static const Color cyan = Color(0xFF38BDF8);          // Ice Blue (Telemetry / Planning)
  static const Color green = Color(0xFF00E599);         // Pure Emerald (Done / Success / Sets)
  static const Color emerald = Color(0xFF00E599);       // Pure Emerald alias
  static const Color amber = Color(0xFFFBBF24);         // Warm Amber (Rest timer / Macros)
  static const Color coral = Color(0xFFFF5252);         // Crimson (Deletions / Maximum effort / PR)
  static const Color orange = Color(0xFFFF7A00);        // Athletic Orange

  // Active Completed Workout Set Styling
  static const Color setCompletedBg = Color(0xFF0F261B);     // Deep emerald tint
  static const Color setCompletedBorder = Color(0xFF00E599); // Crisp emerald hairline

  // Typography Palette (High-contrast, zero eye strain)
  static const Color textPrimary = Color(0xFFF8FAFC);   // Pure crisp white
  static const Color textSecondary = Color(0xFF94A3B8); // Cool titanium slate
  static const Color textMuted = Color(0xFF64748B);     // Concrete gray
  static const Color textDim = Color(0xFF475569);       // Subtle captions / units

  // Professional Functional Gradients (Used sparingly, never as random wallpapers)
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFFCCFF00), Color(0xFFB5E600)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient fireGradient = LinearGradient(
    colors: [Color(0xFFFF7A00), Color(0xFFFF5252)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
