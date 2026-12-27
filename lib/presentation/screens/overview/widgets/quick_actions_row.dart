import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' hide GlassCard;
import '../../../../core/theme/app_colors.dart';
import '../../../../state/vault_state.dart';

/// Fixed row of 4 true circular (68×68) REAL Liquid Glass buttons:
/// Scanner · Recurring · Split · Export
///
/// Uses genuine `AdaptiveLiquidGlassLayer` + `GlassButton.custom` (`LiquidOval`)
/// shader look, completely static (`blendAmount: 0.0`, `stretch: 0.0`) inside
/// a `RepaintBoundary` above a clipped scroll viewport.
class QuickActionsRow extends StatelessWidget {
  final VaultState vaultState;
  final VoidCallback onScanner;
  final VoidCallback onRecurring;
  final VoidCallback onSplit;
  final VoidCallback onExport;

  const QuickActionsRow({
    super.key,
    required this.vaultState,
    required this.onScanner,
    required this.onRecurring,
    required this.onSplit,
    required this.onExport,
  });

  static LiquidGlassSettings get _glassSettings => LiquidGlassSettings(
        glassColor: AppColors.isLight
            ? const Color(0x18FFFFFF)
            : const Color(0x06FFFFFF),
        thickness: 24,
        blur: 0.55,
        chromaticAberration: 0.015,
        saturation: AppColors.isLight ? 1.2 : 1.35,
        lightIntensity: AppColors.isLight ? 0.22 : 0.16,
        ambientStrength: AppColors.isLight ? 0.24 : 0.22,
      );

  @override
  Widget build(BuildContext context) {
    final recurringBadge = vaultState.recurringRules.where((r) {
      if (!r.isActive) return false;
      return r.daysUntilDue() <= 0;
    }).length;
    final splitBadge = vaultState.splitEntries
        .where((s) => !s.isFullySettled)
        .length;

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
                icon: Icons.event_repeat_rounded,
                label: 'Recurring',
                badgeCount: recurringBadge,
                badgeColor: AppColors.amber,
                onTap: onRecurring,
              ),
              _CircleGlassActionButton(
                icon: Icons.call_split_rounded,
                label: 'Split',
                badgeCount: splitBadge,
                badgeColor: AppColors.emerald,
                onTap: onSplit,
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
  final int badgeCount;
  final Color? badgeColor;

  const _CircleGlassActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badgeCount = 0,
    this.badgeColor,
  });

  @override
  Widget build(BuildContext context) {
    const size = 68.0;
    final iconColor = AppColors.ink(0.92);
    final labelColor = AppColors.ink(0.90);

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
                    fontSize: 10.2,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.2,
                    color: labelColor,
                    height: 1.0,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            if (badgeCount > 0)
              Positioned(
                right: 11,
                top: 9,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: badgeColor ?? AppColors.emerald,
                    border: Border.all(
                      color: AppColors.background,
                      width: 1.3,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
