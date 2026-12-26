import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' hide GlassCard;
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/vault_haptics.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../domain/models/models.dart';
import '../../../../state/vault_state.dart';
import '../../../widgets/glass_card.dart';
import '../../../widgets/morphing_privacy_amount.dart';

class AccountCard extends StatelessWidget {
  final Account account;
  final VaultState vaultState;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const AccountCard({
    super.key,
    required this.account,
    required this.vaultState,
    this.onTap,
    this.onEdit,
    this.onDelete,
  });

  static Color getColorForType(String type) {
    switch (type.toUpperCase()) {
      case 'BANK':
        return AppColors.cyan;
      case 'CREDIT':
        return AppColors.coral;
      case 'HIGH_YIELD':
      case 'SAVINGS':
        return AppColors.emerald;
      case 'CASH':
        return AppColors.amber;
      case 'INVESTMENT':
        return AppColors.purple;
      default:
        return AppColors.cyan;
    }
  }

  static IconData getIconForType(String type) {
    switch (type.toUpperCase()) {
      case 'BANK':
        return Icons.account_balance_rounded;
      case 'CREDIT':
        return Icons.credit_card_rounded;
      case 'HIGH_YIELD':
      case 'SAVINGS':
        return Icons.savings_rounded;
      case 'CASH':
        return Icons.account_balance_wallet_rounded;
      case 'INVESTMENT':
        return Icons.trending_up_rounded;
      default:
        return Icons.account_balance_rounded;
    }
  }

  static String formatTypeLabel(String type) {
    switch (type.toUpperCase()) {
      case 'BANK':
        return 'CHECKING';
      case 'CREDIT':
        return 'CREDIT';
      case 'HIGH_YIELD':
      case 'SAVINGS':
        return 'SAVINGS';
      case 'CASH':
        return 'CASH';
      case 'INVESTMENT':
        return 'INVEST';
      default:
        return type.toUpperCase();
    }
  }

  @override
  Widget build(BuildContext context) {
    final rawColor = Color(account.colorValue);
    final color = AppColors.adaptAccent(rawColor);
    final icon = getIconForType(account.accountType);
    final label = formatTypeLabel(account.accountType);
    final balanceCents = vaultState.getAccountBalanceCents(account.id);

    return Container(
      width: 222,
      margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        borderRadius: 20,
        backgroundColor: AppColors.glassCard,
        borderGradient: AppColors.specularBorder,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Top Row: Icon + Type Badge (left) & iOS 3-Dot GlassMenu (right)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Squircle icon badge
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.16),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: color.withOpacity(0.24),
                          width: 0.8,
                        ),
                      ),
                      child: Icon(icon, color: color, size: 18),
                    ),
                    const SizedBox(width: 8),
                    // Type Badge Capsule
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: color.withOpacity(0.24),
                          width: 0.8,
                        ),
                      ),
                      child: Text(
                        label,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),

                // Compact iOS-style Liquid Glass Menu (text left, icon right — zero wasted gap, full "Delete")
                GlassMenu(
                  menuWidth: 112,
                  menuBorderRadius: 13,
                  itemBorderRadius: 9,
                  menuAlignment: GlassMenuAlignment.topRight,
                  settings: LiquidGlassSettings(
                    glassColor: AppColors.isLight
                        ? const Color(0xC8FFFFFF)
                        : const Color(0x0AFFFFFF),
                    thickness: 22,
                    blur: AppColors.isLight ? 14.0 : 1.2,
                    chromaticAberration: AppColors.isLight ? 0.005 : 0.015,
                    saturation: AppColors.isLight ? 1.05 : 1.4,
                    lightIntensity: AppColors.isLight ? 0.24 : 0.15,
                    ambientStrength: AppColors.isLight ? 0.24 : 0.2,
                  ),
                  quality: GlassQuality.premium,
                  triggerBuilder: (menuCtx, toggleMenu) {
                    return GestureDetector(
                      onTap: () {
                        VaultHaptics.light();
                        toggleMenu();
                      },
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: AppColors.ink(0.08),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.ink(0.14),
                            width: 0.8,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.more_horiz_rounded,
                          size: 15,
                          color: AppColors.ink(0.85),
                        ),
                      ),
                    );
                  },
                  items: [
                    GlassMenuItem(
                      title: 'Edit',
                      trailing: Icon(Icons.edit_rounded, size: 14, color: AppColors.textPrimary),
                      height: 32,
                      titleStyle: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                      onTap: () {
                        if (onEdit != null) {
                          Future.delayed(
                            const Duration(milliseconds: 150),
                            onEdit,
                          );
                        }
                      },
                    ),
                    const GlassMenuDivider(height: 2),
                    GlassMenuItem(
                      title: 'Delete',
                      trailing: const Icon(Icons.delete_rounded, size: 14, color: Color(0xFFF87171)),
                      height: 32,
                      isDestructive: true,
                      titleStyle: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFFF87171),
                      ),
                      onTap: () {
                        Future.delayed(
                          const Duration(milliseconds: 150),
                          () {
                            if (context.mounted) {
                              onDelete?.call();
                            }
                          },
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),

            // Bottom Content: Name & Balance
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  account.name,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                MorphingPrivacyAmount(
                  cents: balanceCents,
                  style: TextStyle(
                    fontSize: 19.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    color: balanceCents < 0
                        ? AppColors.coralText
                        : AppColors.textPrimary,
                  ),
                  dotSize: 9.5,
                  dotSpacing: 3.5,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
