import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' hide GlassCard;
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../domain/models/models.dart';
import '../../../../state/vault_state.dart';
import '../../widgets/ambient_glow_orbs.dart';
import '../../widgets/glass_card.dart';
import 'widgets/account_card.dart';
import 'widgets/add_account_sheet.dart';
import 'widgets/delete_confirm_sheet.dart';

class ManageAccountsScreen extends StatefulWidget {
  final VaultState vaultState;

  const ManageAccountsScreen({
    super.key,
    required this.vaultState,
  });

  @override
  State<ManageAccountsScreen> createState() => _ManageAccountsScreenState();
}

class _ManageAccountsScreenState extends State<ManageAccountsScreen> {
  static const LiquidGlassSettings _glassSettings = LiquidGlassSettings(
    glassColor: Color(0x0AFFFFFF),
    thickness: 24,
    blur: 1.5,
    chromaticAberration: 0.015,
    saturation: 1.6,
    lightIntensity: 0.15,
    ambientStrength: 0.2,
  );

  void _openAccountForm({Account? account}) {
    HapticFeedback.lightImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => AddAccountSheet(
        vaultState: widget.vaultState,
        initialAccount: account,
        isEmbedded: false,
      ),
    );
  }

  void _confirmDeleteAccount(Account acc) {
    HapticFeedback.lightImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 14,
          right: 14,
          top: 14,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            gradient: AppGradients.specularBorder,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.60),
                blurRadius: 40,
                offset: const Offset(0, 16),
              ),
            ],
          ),
          padding: const EdgeInsets.all(1.2),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(29),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
              child: Container(
                color: const Color(0x650D111E),
                child: DeleteConfirmSheet(
                  title: 'Delete ${acc.name}?',
                  message:
                      'This will remove the account. Past transactions will be preserved as Archived.',
                  onCancel: () => Navigator.of(ctx).pop(),
                  onConfirm: () async {
                    Navigator.of(ctx).pop();
                    await widget.vaultState.removeAccount(acc.id);
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _onReorder(int oldIndex, int newIndex) {
    HapticFeedback.selectionClick();
    widget.vaultState.reorderAccounts(oldIndex, newIndex);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          const AmbientGlowOrbs(),
          SafeArea(
            child: ListenableBuilder(
              listenable: widget.vaultState,
              builder: (context, _) {
                final accounts = widget.vaultState.accounts;
                final canAddMore = accounts.length < 20;

                return Stack(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 64),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Text(
                              'DRAG TO REORDER',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.9,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),

                          // Connected GlassCard List
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: accounts.isEmpty
                                  ? GlassCard(
                                      borderRadius: 24,
                                      padding: const EdgeInsets.all(24),
                                      child: const Center(
                                        child: Text(
                                          'No accounts yet',
                                          style: TextStyle(
                                            color: AppColors.textMuted,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                    )
                                  : GlassCard(
                                      borderRadius: 24,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 4,
                                      ),
                                      child: ReorderableListView.builder(
                                        physics: const BouncingScrollPhysics(),
                                        itemCount: accounts.length,
                                        onReorder: _onReorder,
                                        proxyDecorator: (child, index, animation) {
                                          return Material(
                                            color: Colors.transparent,
                                            elevation: 0,
                                            child: child,
                                          );
                                        },
                                        itemBuilder: (context, index) {
                                          final acc = accounts[index];
                                          final accColor = Color(acc.colorValue);
                                          final icon = AccountCard.getIconForType(
                                            acc.accountType,
                                          );
                                          final typeLabel =
                                              AccountCard.formatTypeLabel(
                                            acc.accountType,
                                          );

                                          return Column(
                                            key: ValueKey(acc.id),
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  vertical: 10,
                                                ),
                                                child: Row(
                                                  children: [
                                                    ReorderableDragStartListener(
                                                      index: index,
                                                      child: Padding(
                                                        padding:
                                                            const EdgeInsets
                                                                .only(
                                                          right: 10,
                                                        ),
                                                        child: Icon(
                                                          Icons
                                                              .drag_indicator_rounded,
                                                          color: Colors.white
                                                              .withOpacity(0.40),
                                                          size: 20,
                                                        ),
                                                      ),
                                                    ),
                                                    Container(
                                                      width: 40,
                                                      height: 40,
                                                      decoration: BoxDecoration(
                                                        color: accColor
                                                            .withOpacity(0.16),
                                                        shape: BoxShape.circle,
                                                        border: Border.all(
                                                          color: accColor
                                                              .withOpacity(0.28),
                                                          width: 0.8,
                                                        ),
                                                      ),
                                                      alignment:
                                                          Alignment.center,
                                                      child: Icon(
                                                        icon,
                                                        color: accColor,
                                                        size: 19,
                                                      ),
                                                    ),
                                                    const SizedBox(width: 12),
                                                    Expanded(
                                                      child: Column(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        children: [
                                                          Text(
                                                            acc.name,
                                                            maxLines: 1,
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                            style:
                                                                const TextStyle(
                                                              color: AppColors
                                                                  .textPrimary,
                                                              fontSize: 15,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600,
                                                              letterSpacing:
                                                                  -0.3,
                                                              fontFamily:
                                                                  'PlusJakartaSans',
                                                            ),
                                                          ),
                                                          const SizedBox(
                                                            height: 2,
                                                          ),
                                                          Text(
                                                            '$typeLabel  •  ${CurrencyFormatter.formatCents(acc.balanceCents)}',
                                                            maxLines: 1,
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                            style:
                                                                const TextStyle(
                                                              color: AppColors
                                                                  .textMuted,
                                                              fontSize: 12,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w400,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                    GestureDetector(
                                                      onTap: () =>
                                                          _openAccountForm(
                                                        account: acc,
                                                      ),
                                                      behavior: HitTestBehavior
                                                          .opaque,
                                                      child: Padding(
                                                        padding:
                                                            const EdgeInsets
                                                                .all(6),
                                                        child: Icon(
                                                          Icons.edit_rounded,
                                                          color: Colors.white
                                                              .withOpacity(0.75),
                                                          size: 17,
                                                        ),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 4),
                                                    GestureDetector(
                                                      onTap: () =>
                                                          _confirmDeleteAccount(
                                                        acc,
                                                      ),
                                                      behavior: HitTestBehavior
                                                          .opaque,
                                                      child: const Padding(
                                                        padding:
                                                            EdgeInsets.all(6),
                                                        child: Icon(
                                                          Icons
                                                              .delete_outline_rounded,
                                                          color: AppColors
                                                              .coralText,
                                                          size: 18,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              if (index < accounts.length - 1)
                                                Divider(
                                                  height: 1,
                                                  thickness: 0.6,
                                                  color: Colors.white
                                                      .withOpacity(0.06),
                                                  indent: 58,
                                                ),
                                            ],
                                          );
                                        },
                                      ),
                                    ),
                            ),
                          ),

                          // Bottom Add Account Button
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                            child: GestureDetector(
                              onTap: canAddMore ? () => _openAccountForm() : null,
                              child: Container(
                                height: 46,
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(
                                    canAddMore ? 0.22 : 0.08,
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(
                                      canAddMore ? 0.82 : 0.25,
                                    ),
                                    width: 1.4,
                                  ),
                                  boxShadow: canAddMore
                                      ? [
                                          BoxShadow(
                                            color:
                                                Colors.white.withOpacity(0.26),
                                            blurRadius: 14,
                                            offset: const Offset(0, 3),
                                          ),
                                        ]
                                      : null,
                                ),
                                child: Center(
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(
                                        Icons.add_rounded,
                                        color: Colors.white,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        canAddMore
                                            ? 'Add Account'
                                            : 'Account Limit Reached (20/20)',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w700,
                                          fontFamily: 'PlusJakartaSans',
                                          letterSpacing: -0.2,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Top App Bar placed last in Stack so Back GlassButton floats above
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                        child: Row(
                          children: [
                            AdaptiveLiquidGlassLayer(
                              settings: _glassSettings,
                              quality: GlassQuality.premium,
                              child: GlassButton.custom(
                                onTap: () {
                                  HapticFeedback.lightImpact();
                                  Navigator.of(context).pop();
                                },
                                width: 40,
                                height: 40,
                                shape: const LiquidOval(),
                                settings: _glassSettings,
                                quality: GlassQuality.premium,
                                ambientBaseLight: 0.0,
                                glowRadius: 0.0,
                                glowOpacity: 0.0,
                                child: const Center(
                                  child: Icon(
                                    Icons.arrow_back_ios_new_rounded,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Text(
                                'Accounts',
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.4,
                                  color: Colors.white,
                                  fontFamily: 'PlusJakartaSans',
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.10),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.22),
                                  width: 0.9,
                                ),
                              ),
                              child: Text(
                                '${accounts.length}/20',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  fontFamily: 'PlusJakartaSans',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
