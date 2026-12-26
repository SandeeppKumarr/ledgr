import '../../../../core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' hide GlassCard;
import '../../../../state/vault_state.dart';

/// Fixed row of 4 true circular (68×68) REAL Liquid Glass buttons.
/// Uses the exact genuine `AdaptiveLiquidGlassLayer` + `GlassButton.custom`
/// (`LiquidOval`) shader look from the original app, completely static:
/// - No scroll-linked morphing or pill shrinking
/// - `blendAmount: 0.0` & `stretch: 0.0` (zero metaball/physics simulation)
/// - Isolated in `RepaintBoundary` above a clipped scroll viewport so nothing
///   moves behind the buttons while scrolling (renders once, stays idle!).
class QuickActionsRow extends StatelessWidget {
  final VaultState vaultState;
  final VoidCallback onScanner;
  final VoidCallback onSearch;
  final VoidCallback onPrivacy;
  final VoidCallback onExport;

  const QuickActionsRow({
    super.key,
    required this.vaultState,
    required this.onScanner,
    required this.onSearch,
    required this.onPrivacy,
    required this.onExport,
  });

  static const _glassSettings = LiquidGlassSettings(
    glassColor: Color(0x06FFFFFF),
    thickness: 24,
    blur: 0.55,
    chromaticAberration: 0.015,
    saturation: 1.35,
    lightIntensity: 0.16,
    ambientStrength: 0.22,
  );

  @override
  Widget build(BuildContext context) {
    final isPrivacy = vaultState.isPrivacyMode;

    return RepaintBoundary(
      child: AdaptiveLiquidGlassLayer(
        settings: _glassSettings,
        quality: GlassQuality.premium,
        blendAmount: 0.0,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _CircleGlassActionButton(
                icon: Icons.qr_code_scanner_rounded,
                label: 'Scanner',
                onTap: onScanner,
              ),
              _CircleGlassActionButton(
                icon: Icons.search_rounded,
                label: 'Search',
                onTap: onSearch,
              ),
              _CircleGlassActionButton(
                icon: isPrivacy
                    ? Icons.visibility_off_rounded
                    : Icons.visibility_rounded,
                label: isPrivacy ? 'Hidden' : 'Privacy',
                isActive: isPrivacy,
                onTap: onPrivacy,
              ),
              _CircleGlassActionButton(
                icon: Icons.ios_share_rounded,
                label: 'Export',
                onTap: onExport,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CircleGlassActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isActive;

  const _CircleGlassActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isActive = false,
  });

  @override
  Widget build(BuildContext context) {
    const size = 68.0;
    final iconColor = isActive
        ? AppColors.textPrimary
        : AppColors.ink(0.92);
    final labelColor = isActive
        ? AppColors.textPrimary
        : AppColors.ink(0.90);

    return GlassButton.custom(
      onTap: onTap,
      label: label,
      width: size,
      height: size,
      shape: const LiquidOval(),
      quality: GlassQuality.premium,
      useOwnLayer: false,
      stretch: 0.0,
      glowRadius: 0.0,
      glowColor: Colors.transparent,
      pressLightColor: Colors.transparent,
      ambientBaseLight: 0.0,
      settings: QuickActionsRow._glassSettings,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            if (isActive)
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.ink(0.55),
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.ink(0.18),
                          blurRadius: 10.0,
                          spreadRadius: 1.0,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            Positioned(
              left: 0,
              right: 0,
              top: 12.0,
              height: 24.0,
              child: Center(
                child: Icon(
                  icon,
                  size: 24.0,
                  color: iconColor,
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 40.5,
              height: 14.0,
              child: Center(
                child: Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'PlusJakartaSans',
                    fontSize: 10.5,
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                    letterSpacing: -0.2,
                    color: labelColor,
                    height: 1.0,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
