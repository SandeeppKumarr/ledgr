import 'package:flutter/material.dart';

class AppColors {
  // Ultra-dark Obsidian Surfaces (matched to neutral-cool Anodized Titanium base)
  static const Color background = Color(0xFF0B0E14);
  static const Color surface = Color(0xFF10131C);
  static const Color surfaceElevated = Color(0xFF161B28);
  
  // Signature Liquid Neon Accents
  static const Color cyan = Color(0xFF00F2FE);
  static const Color cyanDark = Color(0xFF4FACFE);
  static const Color emerald = Color(0xFF10B981); // User-approved Emerald (consistent app-wide)
  static const Color emeraldDark = Color(0xFF059669);
  static const Color purple = Color(0xFFA18CD1);
  static const Color purpleDeep = Color(0xFF7000FF);
  static const Color coral = Color(0xFFA81D37); // Velvet Imperial Maroon experiment
  static const Color coralText = Color(0xFFD63B59); // Legible maroon text tone
  static const Color amber = Color(0xFFFFB800);
  
  // Glassmorphic Overlays (translucent smoked titanium glass — lets backdrop grain breathe through)
  static final Color glassBackground = const Color(0xFF161A26).withOpacity(0.38);
  static final Color glassCard = const Color(0xFF151924).withOpacity(0.22);
  static final Color glassBorder = Colors.white.withOpacity(0.12);
  static final Color glassBorderLight = Colors.white.withOpacity(0.22);
  
  // Typography
  static const Color textPrimary = Color(0xFFF1F5FD);
  static const Color textSecondary = Color(0xFF8E9BB5);
  static const Color textMuted = Color(0xFF5B667D);
}
