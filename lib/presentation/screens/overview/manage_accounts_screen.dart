import 'dart:math' as math;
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

class _TypeSlice {
  final String type;
  final String label;
  final int cents;
  final double fraction;
  final Color color;

  const _TypeSlice({
    required this.type,
    required this.label,
    required this.cents,
    required this.fraction,
    required this.color,
  });
}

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
      barrierColor: Colors.black.withOpacity(0.55),
      elevation: 0,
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
      barrierColor: Colors.black.withOpacity(0.55),
      elevation: 0,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.40),
                blurRadius: 24,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              children: [
                Positioned.fill(
                  child: AdaptiveLiquidGlassLayer(
                    settings: _glassSettings,
                    quality: GlassQuality.premium,
                    child: AdaptiveGlass.grouped(
                      shape: const LiquidRoundedRectangle(borderRadius: 24),
                      quality: GlassQuality.premium,
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
                DeleteConfirmSheet(
                  title: 'Delete ${acc.name}?',
                  message: () {
                    final txCount = widget.vaultState.countTransactionsForAccount(acc.id);
                    return '${acc.name} has $txCount ${txCount == 1 ? 'transaction' : 'transactions'}. They\'ll stay in your history, marked Archived.';
                  }(),
                  onCancel: () => Navigator.of(ctx).pop(),
                  onConfirm: () async {
                    Navigator.of(ctx).pop();
                    await widget.vaultState.removeAccount(acc.id);
                  },
                ),
              ],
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

  String _titleCaseType(String type) {
    switch (type.toUpperCase()) {
      case 'BANK':
        return 'Checking';
      case 'HIGH_YIELD':
      case 'SAVINGS':
        return 'Savings';
      case 'CREDIT':
        return 'Credit';
      case 'CASH':
        return 'Cash';
      case 'INVESTMENT':
        return 'Invest';
      default:
        return AccountCard.formatTypeLabel(type);
    }
  }

  List<_TypeSlice> _buildTypeSlices(List<Account> accounts) {
    final totals = <String, int>{};
    for (final acc in accounts) {
      final key = acc.accountType.toUpperCase();
      totals[key] = (totals[key] ?? 0) + widget.vaultState.getAccountBalanceCents(acc.id).abs();
    }
    final grandTotal = totals.values.fold<int>(0, (s, v) => s + v);
    if (grandTotal <= 0) return [];

    final slices = totals.entries.map((e) {
      return _TypeSlice(
        type: e.key,
        label: _titleCaseType(e.key),
        cents: e.value,
        fraction: e.value / grandTotal,
        color: AccountCard.getColorForType(e.key),
      );
    }).toList();

    slices.sort((a, b) => b.cents.compareTo(a.cents));
    return slices;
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
                final slices = _buildTypeSlices(accounts);

                return Stack(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 64),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Concentric Radial Rings Allocation Card
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: GlassCard(
                              padding: const EdgeInsets.fromLTRB(16, 14, 14, 16),
                              borderRadius: 22,
                              backgroundColor: AppColors.glassCard,
                              borderGradient: AppGradients.specularBorder,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'ALLOCATION BY TYPE',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.9,
                                          color: Colors.white.withOpacity(0.80),
                                        ),
                                      ),
                                      if (canAddMore)
                                        AdaptiveLiquidGlassLayer(
                                          settings: _glassSettings,
                                          quality: GlassQuality.premium,
                                          child: GlassButton.custom(
                                            onTap: () => _openAccountForm(),
                                            width: 38,
                                            height: 38,
                                            shape: const LiquidOval(),
                                            settings: _glassSettings,
                                            quality: GlassQuality.premium,
                                            ambientBaseLight: 0.0,
                                            glowRadius: 0.0,
                                            glowOpacity: 0.0,
                                            child: const Center(
                                              child: Icon(
                                                Icons.add_rounded,
                                                color: Colors.white,
                                                size: 20,
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  if (slices.isEmpty)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 16,
                                      ),
                                      child: Center(
                                        child: Text(
                                          'Add accounts to see allocation rings',
                                          style: TextStyle(
                                            color: Colors.white.withOpacity(0.5),
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      ),
                                    )
                                  else
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        // Concentric Radial Rings
                                        SizedBox(
                                          width: 116,
                                          height: 116,
                                          child: Stack(
                                            alignment: Alignment.center,
                                            children: [
                                              CustomPaint(
                                                size: const Size(116, 116),
                                                painter: _ConcentricRingsPainter(
                                                  slices: slices,
                                                ),
                                              ),
                                              Column(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Text(
                                                    '${accounts.length}',
                                                    style: const TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 15,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      height: 1.0,
                                                      fontFamily:
                                                          'PlusJakartaSans',
                                                    ),
                                                  ),
                                                  const SizedBox(height: 1),
                                                  Text(
                                                    'ACCTS',
                                                    style: TextStyle(
                                                      color: Colors.white
                                                          .withOpacity(0.50),
                                                      fontSize: 7.5,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      letterSpacing: 0.6,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 16),

                                        // Clean Legend (Type + % + $)
                                        Expanded(
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: slices.map((slice) {
                                              final pct = (slice.fraction * 100)
                                                  .round();
                                              return Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  vertical: 3.5,
                                                ),
                                                child: Row(
                                                  children: [
                                                    Container(
                                                      width: 8,
                                                      height: 8,
                                                      decoration: BoxDecoration(
                                                        color: slice.color,
                                                        shape: BoxShape.circle,
                                                        boxShadow: [
                                                          BoxShadow(
                                                            color: slice.color
                                                                .withOpacity(
                                                              0.55,
                                                            ),
                                                            blurRadius: 6,
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Expanded(
                                                      child: Text(
                                                        slice.label,
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: TextStyle(
                                                          color: Colors.white
                                                              .withOpacity(0.90),
                                                          fontSize: 12.5,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          fontFamily:
                                                              'PlusJakartaSans',
                                                        ),
                                                      ),
                                                    ),
                                                    Text(
                                                      '$pct%',
                                                      style: TextStyle(
                                                        color: Colors.white
                                                            .withOpacity(0.55),
                                                        fontSize: 11.5,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        fontFamily:
                                                            'PlusJakartaSans',
                                                      ),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Text(
                                                      CurrencyFormatter
                                                          .formatCents(
                                                        slice.cents,
                                                      ),
                                                      style: const TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        fontFamily:
                                                            'PlusJakartaSans',
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              );
                                            }).toList(),
                                          ),
                                        ),
                                      ],
                                    ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),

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
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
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
                                        proxyDecorator:
                                            (child, index, animation) {
                                          return Material(
                                            color: Colors.transparent,
                                            elevation: 0,
                                            child: child,
                                          );
                                        },
                                        itemBuilder: (context, index) {
                                          final acc = accounts[index];
                                          final accColor =
                                              Color(acc.colorValue);
                                          final icon =
                                              AccountCard.getIconForType(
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
                                                              .withOpacity(
                                                            0.40,
                                                          ),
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
                                                              .withOpacity(
                                                            0.28,
                                                          ),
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
                                                          Builder(
                                                            builder: (context) {
                                                              final balCents = widget.vaultState.getAccountBalanceCents(acc.id);
                                                              return Text.rich(
                                                                TextSpan(
                                                                  children: [
                                                                    TextSpan(text: '$typeLabel  •  '),
                                                                    TextSpan(
                                                                      text: CurrencyFormatter.formatCents(balCents),
                                                                      style: TextStyle(
                                                                        color: balCents < 0 ? AppColors.coralText : AppColors.textMuted,
                                                                        fontWeight: balCents < 0 ? FontWeight.w600 : FontWeight.w400,
                                                                      ),
                                                                    ),
                                                                  ],
                                                                ),
                                                                maxLines: 1,
                                                                overflow: TextOverflow.ellipsis,
                                                                style: const TextStyle(
                                                                  color: AppColors.textMuted,
                                                                  fontSize: 12,
                                                                  fontWeight: FontWeight.w400,
                                                                ),
                                                              );
                                                            },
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
                                                              .withOpacity(
                                                            0.75,
                                                          ),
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

class _ConcentricRingsPainter extends CustomPainter {
  final List<_TypeSlice> slices;

  const _ConcentricRingsPainter({required this.slices});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final count = slices.length.clamp(1, 5);
    final strokeWidth = count <= 3 ? 7.5 : (count == 4 ? 6.2 : 5.2);
    const ringGap = 3.2;
    final outerRadius = (size.width / 2) - strokeWidth / 2 - 2;

    for (int i = 0; i < count; i++) {
      final slice = slices[i];
      final radius = outerRadius - i * (strokeWidth + ringGap);
      if (radius <= 14) break;

      final rect = Rect.fromCircle(center: center, radius: radius);

      // Subtle track
      final trackPaint = Paint()
        ..color = Colors.white.withOpacity(0.07)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawCircle(center, radius, trackPaint);

      final sweep = (slice.fraction * 2 * math.pi).clamp(0.15, 2 * math.pi);
      const startAngle = -math.pi / 2;

      // Soft neon glow behind the active arc
      final glowPaint = Paint()
        ..color = slice.color.withOpacity(0.38)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth + 2
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0);
      canvas.drawArc(rect, startAngle, sweep, false, glowPaint);

      // Crisp foreground arc
      final arcPaint = Paint()
        ..color = slice.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, startAngle, sweep, false, arcPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ConcentricRingsPainter oldDelegate) {
    return oldDelegate.slices != slices;
  }
}
