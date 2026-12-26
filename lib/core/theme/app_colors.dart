import 'package:flutter/material.dart';
import 'app_gradients.dart';

class AppColors {
  /// Global active brightness switch synced from [VaultState.isLightMode].
  /// When `false` (default): neutral-cool Anodized Titanium / Obsidian Dark Mode.
  /// When `true`: slightly warm off-white archival paper Light Mode.
  static bool isLight = false;

  // Surfaces (neutral-warm gallery off-white paper in Light Mode — zero yellow cast)
  static Color get background =>
      isLight ? const Color(0xFFF5F4F1) : const Color(0xFF0B0E14);
  static Color get surface =>
      isLight ? const Color(0xFFFCFBFA) : const Color(0xFF10131C);
  static Color get surfaceElevated =>
      isLight ? const Color(0xFFEFEDE8) : const Color(0xFF161B28);

  // Signature Accents (calibrated for ink-like contrast on warm paper in Light Mode)
  static Color get cyan =>
      isLight ? const Color(0xFF0E7490) : const Color(0xFF00F2FE);
  static Color get cyanDark =>
      isLight ? const Color(0xFF0369A1) : const Color(0xFF4FACFE);
  static Color get emerald =>
      isLight ? const Color(0xFF0B875B) : const Color(0xFF10B981);
  static Color get emeraldDark =>
      isLight ? const Color(0xFF046C4E) : const Color(0xFF059669);
  static Color get purple =>
      isLight ? const Color(0xFF6D4AFF) : const Color(0xFFA18CD1);
  static Color get purpleDeep =>
      isLight ? const Color(0xFF5B21B6) : const Color(0xFF7000FF);
  static Color get coral =>
      isLight ? const Color(0xFF9F1D36) : const Color(0xFFA81D37);
  static Color get coralText =>
      isLight ? const Color(0xFFB42343) : const Color(0xFFD63B59);
  static Color get amber =>
      isLight ? const Color(0xFFB47800) : const Color(0xFFFFB800);

  // Glassmorphic / Vellum Paper Overlays
  static Color get glassBackground => isLight
      ? const Color(0xFFFCFBFA).withValues(alpha: 0.42)
      : const Color(0xFF161A26).withValues(alpha: 0.38);
  static Color get glassCard => isLight
      ? const Color(0xFFFFFFFF).withValues(alpha: 0.34)
      : const Color(0xFF151924).withValues(alpha: 0.22);
  static Color get glassBorder => isLight
      ? const Color(0xFF1D1B18).withValues(alpha: 0.11)
      : Colors.white.withValues(alpha: 0.12);
  static Color get glassBorderLight => isLight
      ? const Color(0xFF1D1B18).withValues(alpha: 0.18)
      : Colors.white.withValues(alpha: 0.22);

  /// Adapts bright neon category/account accent colors into rich, high-contrast
  /// ink-grade tones in Light Mode while returning the exact original in Dark Mode.
  static Color adaptAccent(Color color) {
    if (!isLight) return color;
    final hsl = HSLColor.fromColor(color);
    if (hsl.lightness <= 0.38 && hsl.saturation >= 0.35) return color;
    final targetLightness = hsl.hue >= 42 && hsl.hue <= 195
        ? hsl.lightness.clamp(0.24, 0.34)
        : hsl.lightness.clamp(0.26, 0.38);
    return hsl
        .withLightness(targetLightness)
        .withSaturation((hsl.saturation * 0.92).clamp(0.42, 0.85))
        .toColor();
  }

  // Typography
  static Color get textPrimary =>
      isLight ? const Color(0xFF171614) : const Color(0xFFF1F5FD);
  static Color get textSecondary =>
      isLight ? const Color(0xFF59544C) : const Color(0xFF8E9BB5);
  static Color get textMuted =>
      isLight ? const Color(0xFF857D70) : const Color(0xFF5B667D);

  // Sheet / Modal / Toast surfaces
  static Color get sheetSurface =>
      isLight ? const Color(0xFFFAF9F7) : const Color(0xFF11141B);
  static Color get sheetBackdrop => isLight
      ? Colors.black.withValues(alpha: 0.22)
      : Colors.black.withValues(alpha: 0.56);

  /// Foreground ink color with alpha:
  /// - Dark mode: white (`#FFFFFF`)
  /// - Light mode: warm charcoal-espresso ink (`#1A1815`)
  static Color ink(double alpha) => isLight
      ? const Color(0xFF1A1815).withValues(alpha: alpha)
      : Colors.white.withValues(alpha: alpha);

  /// Soft hairline border gradient for cards & sheets.
  static LinearGradient get specularBorder =>
      isLight ? AppGradients.paperBorder : AppGradients.specularBorder;

  /// Subtle warm paper lift shadow for vellum cards in Light Mode (empty in Dark Mode).
  static List<BoxShadow> get cardShadows => isLight
      ? const [
          BoxShadow(
            color: Color(0x0E2B241A),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
          BoxShadow(
            color: Color(0x082B241A),
            blurRadius: 3,
            offset: Offset(0, 1),
          ),
        ]
      : const <BoxShadow>[];

  /// Neutral pill/chip fill (e.g., recessed buttons, segmented tracks).
  static Color get pillFill => isLight
      ? const Color(0xFF1D1B18).withValues(alpha: 0.055)
      : Colors.white.withValues(alpha: 0.06);

  /// Selected neutral pill fill.
  static Color get pillSelected => isLight
      ? const Color(0xFFFFFFFF).withValues(alpha: 0.92)
      : Colors.white.withValues(alpha: 0.14);

  /// Soft divider line.
  static Color get divider => isLight
      ? const Color(0xFF1D1B18).withValues(alpha: 0.08)
      : Colors.white.withValues(alpha: 0.07);
}
