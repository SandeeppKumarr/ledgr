import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' hide GlassCard;
import '../../../../core/theme/app_colors.dart';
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

  const AccountCard({
    super.key,
    required this.account,
    required this.vaultState,
    this.onTap,
    this.onEdit,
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

  void _openDelete(BuildContext context) {
    GlassDialog.show(
      context: context,
      title: 'Delete "${account.name}"?',
      message:
          'This will permanently remove this account and all associated transactions from your offline vault.',
      actions: [
        GlassDialogAction(
          label: 'Cancel',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
        GlassDialogAction(
          label: 'Delete',
          isDestructive: true,
          onPressed: () async {
            Navigator.of(context, rootNavigator: true).pop();
            HapticFeedback.heavyImpact();
            await vaultState.removeAccount(account.id);
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final color = getColorForType(account.accountType);
    final icon = getIconForType(account.accountType);
    final label = formatTypeLabel(account.accountType);

    return Container(
      width: 222,
      margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        borderRadius: 20,
        backgroundColor: AppColors.glassCard,
        borderGradient: AppGradients.specularBorder,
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

                // Fluid Glass Menu with Navbar Optics & Full Word Visibility
                GlassMenu(
                  menuWidth: 145,
                  menuBorderRadius: 16,
                  itemBorderRadius: 10,
                  menuAlignment: GlassMenuAlignment.topRight,
                  settings: const LiquidGlassSettings(
                    glassColor: Color(0x0AFFFFFF),
                    thickness: 24,
                    blur: 1.5,
                    chromaticAberration: 0.015,
                    saturation: 1.6,
                    lightIntensity: 0.15,
                    ambientStrength: 0.2,
                  ),
                  quality: GlassQuality.premium,
                  triggerBuilder: (menuCtx, toggleMenu) {
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        toggleMenu();
                      },
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.08),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withOpacity(0.14),
                            width: 0.8,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          CupertinoIcons.ellipsis,
                          size: 15,
                          color: Colors.white.withOpacity(0.85),
                        ),
                      ),
                    );
                  },
                  items: [
                    GlassMenuItem(
                      title: 'Edit',
                      icon: const Icon(CupertinoIcons.pencil, size: 16),
                      height: 38,
                      titleStyle: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: Colors.white,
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
                    const GlassMenuDivider(height: 4),
                    GlassMenuItem(
                      title: 'Delete',
                      icon: const Icon(CupertinoIcons.trash, size: 16),
                      height: 38,
                      isDestructive: true,
                      titleStyle: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                      ),
                      onTap: () {
                        Future.delayed(
                          const Duration(milliseconds: 150),
                          () {
                            if (context.mounted) {
                              _openDelete(context);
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
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                MorphingPrivacyAmount(
                  cents: account.balanceCents,
                  style: const TextStyle(
                    fontSize: 19.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    color: AppColors.textPrimary,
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
