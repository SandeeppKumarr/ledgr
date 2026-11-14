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
import '../../widgets/floating_plus_morph.dart';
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

enum _AccountsMorphMode { form, delete }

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

  final FloatingPlusMorphController _morphController =
      FloatingPlusMorphController();
  final Set<String> _selectedTypes = {};

  _AccountsMorphMode _morphMode = _AccountsMorphMode.form;
  Account? _editingAccount;
  Account? _deletingAccount;

  void _openAccountForm({Account? account}) {
    HapticFeedback.lightImpact();
    setState(() {
      _morphMode = _AccountsMorphMode.form;
      _editingAccount = account;
      _deletingAccount = null;
    });
    _morphController.open();
  }

  void _confirmDeleteAccount(Account acc) {
    HapticFeedback.lightImpact();
    setState(() {
      _morphMode = _AccountsMorphMode.delete;
      _deletingAccount = acc;
      _editingAccount = null;
    });
    _morphController.open();
  }

  void _showLimitReachedMessage() {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Account limit reached (20 max)'),
        backgroundColor: const Color(0xFF131A26),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 96),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _toggleTypeFilter(String type) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_selectedTypes.contains(type)) {
        _selectedTypes.remove(type);
      } else {
        _selectedTypes.add(type);
      }
    });
  }

  void _clearFilters() {
    HapticFeedback.selectionClick();
    setState(() => _selectedTypes.clear());
  }

  void _onReorder(int oldIndex, int newIndex) {
    if (_selectedTypes.isNotEmpty) return;
    HapticFeedback.lightImpact();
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

  List<_TypeSlice> _buildAssetTypeSlices(List<Account> accounts) {
    final totals = <String, int>{};
    for (final acc in accounts) {
      final typeKey = acc.accountType.toUpperCase();
      if (typeKey == 'CREDIT') continue;
      final bal = widget.vaultState.getAccountBalanceCents(acc.id);
      if (bal <= 0) continue;
      totals[typeKey] = (totals[typeKey] ?? 0) + bal;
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
            bottom: false,
            child: ListenableBuilder(
              listenable: widget.vaultState,
              builder: (context, _) {
                final accounts = widget.vaultState.accounts;
                final summary = widget.vaultState.summary;
                final totalAssetsCents = summary?.totalAssetsCents ?? 0;
                final totalLiabilitiesCents = summary?.totalLiabilitiesCents ?? 0;
                final isAtLimit = accounts.length >= 20;
                final isFiltered = _selectedTypes.isNotEmpty;
                final filteredAccounts = isFiltered
                    ? accounts
                        .where(
                          (a) => _selectedTypes
                              .contains(a.accountType.toUpperCase()),
                        )
                        .toList()
                    : accounts;
                final slices = _buildAssetTypeSlices(accounts);

                return Stack(
                  children: [
                    // Whole-page scrollable content (Summary Card + List)
                    SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(0, 64, 0, 108),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Summary Card (Assets Donut + Legend + Owed line)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: GlassCard(
                              padding:
                                  const EdgeInsets.fromLTRB(16, 14, 16, 16),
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
                                        'ASSETS BY TYPE',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.9,
                                          color: Colors.white
                                              .withValues(alpha: 0.80),
                                        ),
                                      ),
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            'Assets ${CurrencyFormatter.formatCents(totalAssetsCents)}',
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.white
                                                  .withValues(alpha: 0.75),
                                            ),
                                          ),
                                          if (totalLiabilitiesCents > 0) ...[
                                            Text(
                                              '  •  ',
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                color: Colors.white
                                                    .withValues(alpha: 0.35),
                                              ),
                                            ),
                                            Text(
                                              'Owed ${CurrencyFormatter.formatCents(totalLiabilitiesCents)}',
                                              style: const TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.coralText,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  if (slices.isEmpty &&
                                      totalLiabilitiesCents == 0)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 16,
                                      ),
                                      child: Center(
                                        child: Text(
                                          'Add accounts to see asset allocation',
                                          style: TextStyle(
                                            color: Colors.white
                                                .withValues(alpha: 0.50),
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
                                        // Concentric Radial Rings (Assets only, 1 ring per TYPE)
                                        SizedBox(
                                          width: 112,
                                          height: 112,
                                          child: TweenAnimationBuilder<double>(
                                            tween: Tween<double>(
                                              begin: 0,
                                              end: totalAssetsCents.toDouble(),
                                            ),
                                            duration: const Duration(
                                              milliseconds: 450,
                                            ),
                                            curve: Curves.easeOutCubic,
                                            builder: (context, animAssets, _) {
                                              return Stack(
                                                alignment: Alignment.center,
                                                children: [
                                                  CustomPaint(
                                                    size: const Size(112, 112),
                                                    painter:
                                                        _ConcentricRingsPainter(
                                                      slices: slices,
                                                      selectedTypes:
                                                          _selectedTypes,
                                                    ),
                                                  ),
                                                  SizedBox(
                                                    width: 66,
                                                    child: Column(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        FittedBox(
                                                          fit: BoxFit.scaleDown,
                                                          child: Text(
                                                            CurrencyFormatter
                                                                .formatCents(
                                                              animAssets
                                                                  .round(),
                                                            ),
                                                            style:
                                                                const TextStyle(
                                                              color:
                                                                  Colors.white,
                                                              fontSize: 13.5,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w800,
                                                              height: 1.05,
                                                              fontFamily:
                                                                  'PlusJakartaSans',
                                                            ),
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                            height: 2),
                                                        Text(
                                                          'ASSETS',
                                                          style: TextStyle(
                                                            color: Colors.white
                                                                .withValues(
                                                              alpha: 0.50,
                                                            ),
                                                            fontSize: 7.5,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                            letterSpacing: 0.7,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              );
                                            },
                                          ),
                                        ),
                                        const SizedBox(width: 14),

                                        // Interactive Multi-Select Legend + Owed Line
                                        Expanded(
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              ...slices.map((slice) {
                                                final pct =
                                                    (slice.fraction * 100)
                                                        .round();
                                                final isSelected =
                                                    _selectedTypes
                                                        .contains(slice.type);
                                                final isDimmed = isFiltered &&
                                                    !isSelected;

                                                return GestureDetector(
                                                  onTap: () =>
                                                      _toggleTypeFilter(
                                                    slice.type,
                                                  ),
                                                  behavior:
                                                      HitTestBehavior.opaque,
                                                  child: AnimatedOpacity(
                                                    duration: const Duration(
                                                      milliseconds: 180,
                                                    ),
                                                    opacity:
                                                        isDimmed ? 0.35 : 1.0,
                                                    child: Container(
                                                      margin: const EdgeInsets
                                                          .symmetric(
                                                        vertical: 2,
                                                      ),
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                        horizontal: 8,
                                                        vertical: 4,
                                                      ),
                                                      decoration: BoxDecoration(
                                                        color: isSelected
                                                            ? slice.color
                                                                .withValues(
                                                                alpha: 0.14,
                                                              )
                                                            : Colors
                                                                .transparent,
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(10),
                                                        border: isSelected
                                                            ? Border.all(
                                                                color: slice
                                                                    .color
                                                                    .withValues(
                                                                  alpha: 0.45,
                                                                ),
                                                                width: 0.8,
                                                              )
                                                            : null,
                                                      ),
                                                      child: Row(
                                                        children: [
                                                          Container(
                                                            width: 8,
                                                            height: 8,
                                                            decoration:
                                                                BoxDecoration(
                                                              color:
                                                                  slice.color,
                                                              shape: BoxShape
                                                                  .circle,
                                                              boxShadow: [
                                                                BoxShadow(
                                                                  color: slice
                                                                      .color
                                                                      .withValues(
                                                                    alpha: 0.55,
                                                                  ),
                                                                  blurRadius: 6,
                                                                ),
                                                              ],
                                                            ),
                                                          ),
                                                          const SizedBox(
                                                            width: 7,
                                                          ),
                                                          Expanded(
                                                            child: Text(
                                                              slice.label,
                                                              maxLines: 1,
                                                              softWrap: false,
                                                              style: TextStyle(
                                                                color: Colors
                                                                    .white
                                                                    .withValues(
                                                                  alpha: 0.92,
                                                                ),
                                                                fontSize: 12,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w600,
                                                                fontFamily:
                                                                    'PlusJakartaSans',
                                                              ),
                                                            ),
                                                          ),
                                                          const SizedBox(
                                                            width: 4,
                                                          ),
                                                          Text(
                                                            '$pct%',
                                                            style: TextStyle(
                                                              color: Colors
                                                                  .white
                                                                  .withValues(
                                                                alpha: 0.55,
                                                              ),
                                                              fontSize: 11,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600,
                                                              fontFamily:
                                                                  'PlusJakartaSans',
                                                            ),
                                                          ),
                                                          const SizedBox(
                                                            width: 6,
                                                          ),
                                                          Text(
                                                            CurrencyFormatter
                                                                .formatCents(
                                                              slice.cents,
                                                            ),
                                                            style:
                                                                const TextStyle(
                                                              color:
                                                                  Colors.white,
                                                              fontSize: 11.5,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w700,
                                                              fontFamily:
                                                                  'PlusJakartaSans',
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ),
                                                );
                                              }),
                                              if (totalLiabilitiesCents >
                                                  0) ...[
                                                const SizedBox(height: 2),
                                                Divider(
                                                  height: 6,
                                                  thickness: 0.6,
                                                  color: Colors.white
                                                      .withValues(alpha: 0.08),
                                                ),
                                                GestureDetector(
                                                  onTap: () =>
                                                      _toggleTypeFilter(
                                                    'CREDIT',
                                                  ),
                                                  behavior:
                                                      HitTestBehavior.opaque,
                                                  child: AnimatedOpacity(
                                                    duration: const Duration(
                                                      milliseconds: 180,
                                                    ),
                                                    opacity: (isFiltered &&
                                                            !_selectedTypes
                                                                .contains(
                                                              'CREDIT',
                                                            ))
                                                        ? 0.35
                                                        : 1.0,
                                                    child: Container(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                        horizontal: 8,
                                                        vertical: 4,
                                                      ),
                                                      decoration: BoxDecoration(
                                                        color: _selectedTypes
                                                                .contains(
                                                          'CREDIT',
                                                        )
                                                            ? AppColors.coral
                                                                .withValues(
                                                                alpha: 0.14,
                                                              )
                                                            : Colors
                                                                .transparent,
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(10),
                                                        border: _selectedTypes
                                                                .contains(
                                                          'CREDIT',
                                                        )
                                                            ? Border.all(
                                                                color: AppColors
                                                                    .coral
                                                                    .withValues(
                                                                  alpha: 0.45,
                                                                ),
                                                                width: 0.8,
                                                              )
                                                            : null,
                                                      ),
                                                      child: Row(
                                                        children: [
                                                          Container(
                                                            width: 8,
                                                            height: 8,
                                                            decoration:
                                                                const BoxDecoration(
                                                              color: AppColors
                                                                  .coral,
                                                              shape: BoxShape
                                                                  .circle,
                                                            ),
                                                          ),
                                                          const SizedBox(
                                                            width: 7,
                                                          ),
                                                          const Expanded(
                                                            child: Text(
                                                              'Owed',
                                                              style: TextStyle(
                                                                color: AppColors
                                                                    .coralText,
                                                                fontSize: 12,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w600,
                                                                fontFamily:
                                                                    'PlusJakartaSans',
                                                              ),
                                                            ),
                                                          ),
                                                          Text(
                                                            CurrencyFormatter
                                                                .formatCents(
                                                              -totalLiabilitiesCents,
                                                            ),
                                                            style:
                                                                const TextStyle(
                                                              color: AppColors
                                                                  .coralText,
                                                              fontSize: 11.5,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w700,
                                                              fontFamily:
                                                                  'PlusJakartaSans',
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Section Header + Clear Filter Chip
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  isFiltered
                                      ? 'FILTERED ACCOUNTS'
                                      : 'DRAG TO REORDER',
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.9,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                if (isFiltered)
                                  GestureDetector(
                                    onTap: _clearFilters,
                                    behavior: HitTestBehavior.opaque,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.cyan
                                            .withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: AppColors.cyan
                                              .withValues(alpha: 0.45),
                                          width: 0.8,
                                        ),
                                      ),
                                      child: const Text(
                                        'Clear filter',
                                        style: TextStyle(
                                          color: AppColors.cyan,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),

                          // Connected GlassCard List (Grows with content; scrolls with page)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: accounts.isEmpty
                                ? GlassCard(
                                    borderRadius: 24,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 24,
                                      vertical: 32,
                                    ),
                                    child: Center(
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Text(
                                            'No accounts yet',
                                            style: TextStyle(
                                              color: AppColors.textPrimary,
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          const Text(
                                            'Add your first account to track balances and net worth.',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              color: AppColors.textMuted,
                                              fontSize: 12.5,
                                            ),
                                          ),
                                          const SizedBox(height: 14),
                                          GestureDetector(
                                            onTap: () => _openAccountForm(),
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 16,
                                                vertical: 9,
                                              ),
                                              decoration: BoxDecoration(
                                                color: AppColors.cyan
                                                    .withValues(alpha: 0.18),
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                border: Border.all(
                                                  color: AppColors.cyan
                                                      .withValues(alpha: 0.65),
                                                ),
                                              ),
                                              child: const Text(
                                                '+ Add your first account',
                                                style: TextStyle(
                                                  color: AppColors.cyan,
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  )
                                : filteredAccounts.isEmpty
                                    ? GlassCard(
                                        borderRadius: 24,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 24,
                                          vertical: 28,
                                        ),
                                        child: Center(
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Text(
                                                'No accounts of this type',
                                                style: TextStyle(
                                                  color: AppColors.textMuted,
                                                  fontSize: 14,
                                                ),
                                              ),
                                              const SizedBox(height: 12),
                                              GestureDetector(
                                                onTap: _clearFilters,
                                                child: Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 14,
                                                    vertical: 8,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: AppColors.cyan
                                                        .withValues(
                                                      alpha: 0.14,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      10,
                                                    ),
                                                    border: Border.all(
                                                      color: AppColors.cyan
                                                          .withValues(
                                                        alpha: 0.45,
                                                      ),
                                                    ),
                                                  ),
                                                  child: const Text(
                                                    'Clear filter',
                                                    style: TextStyle(
                                                      color: AppColors.cyan,
                                                      fontSize: 12.5,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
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
                                          shrinkWrap: true,
                                          physics:
                                              const NeverScrollableScrollPhysics(),
                                          buildDefaultDragHandles: false,
                                          itemCount: filteredAccounts.length,
                                          onReorder: _onReorder,
                                          onReorderStart: (_) {
                                            if (!isFiltered) {
                                              HapticFeedback.mediumImpact();
                                            }
                                          },
                                          onReorderEnd: (_) {
                                            if (!isFiltered) {
                                              HapticFeedback.lightImpact();
                                            }
                                          },
                                          proxyDecorator:
                                              (child, index, animation) {
                                            return AnimatedBuilder(
                                              animation: animation,
                                              builder: (context, _) {
                                                final t = animation.value;
                                                return Transform.scale(
                                                  scale: 1.0 + (0.02 * t),
                                                  child: Container(
                                                    decoration: BoxDecoration(
                                                      color: const Color(
                                                        0xE6151C28,
                                                      ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                        16,
                                                      ),
                                                      boxShadow: [
                                                        BoxShadow(
                                                          color: Colors.black
                                                              .withValues(
                                                            alpha: 0.45 * t,
                                                          ),
                                                          blurRadius: 18,
                                                          offset: const Offset(
                                                            0,
                                                            6,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    child: Material(
                                                      color: Colors.transparent,
                                                      elevation: 0,
                                                      child: child,
                                                    ),
                                                  ),
                                                );
                                              },
                                            );
                                          },
                                          itemBuilder: (context, index) {
                                            final acc = filteredAccounts[index];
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
                                            final balCents = widget.vaultState
                                                .getAccountBalanceCents(acc.id);
                                            final prefix =
                                                acc.subtitle.isNotEmpty
                                                    ? '$typeLabel  •  ${acc.subtitle}  •  '
                                                    : '$typeLabel  •  ';

                                            final dragHandle = Padding(
                                              padding: const EdgeInsets.only(
                                                right: 10,
                                              ),
                                              child: Icon(
                                                Icons.drag_indicator_rounded,
                                                color: Colors.white.withValues(
                                                  alpha:
                                                      isFiltered ? 0.14 : 0.40,
                                                ),
                                                size: 20,
                                              ),
                                            );

                                            return Column(
                                              key: ValueKey(acc.id),
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    vertical: 10,
                                                  ),
                                                  child: Row(
                                                    children: [
                                                      isFiltered
                                                          ? dragHandle
                                                          : ReorderableDragStartListener(
                                                              index: index,
                                                              child: dragHandle,
                                                            ),
                                                      Container(
                                                        width: 40,
                                                        height: 40,
                                                        decoration:
                                                            BoxDecoration(
                                                          color: accColor
                                                              .withValues(
                                                            alpha: 0.16,
                                                          ),
                                                          shape:
                                                              BoxShape.circle,
                                                          border: Border.all(
                                                            color: accColor
                                                                .withValues(
                                                              alpha: 0.28,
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
                                                            Text.rich(
                                                              TextSpan(
                                                                children: [
                                                                  TextSpan(
                                                                    text:
                                                                        prefix,
                                                                  ),
                                                                  TextSpan(
                                                                    text: CurrencyFormatter
                                                                        .formatCents(
                                                                      balCents,
                                                                    ),
                                                                    style:
                                                                        TextStyle(
                                                                      color: balCents <
                                                                              0
                                                                          ? AppColors
                                                                              .coralText
                                                                          : AppColors
                                                                              .textMuted,
                                                                      fontWeight: balCents <
                                                                              0
                                                                          ? FontWeight
                                                                              .w600
                                                                          : FontWeight
                                                                              .w400,
                                                                    ),
                                                                  ),
                                                                ],
                                                              ),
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
                                                        behavior:
                                                            HitTestBehavior
                                                                .opaque,
                                                        child: Padding(
                                                          padding:
                                                              const EdgeInsets
                                                                  .all(6),
                                                          child: Icon(
                                                            Icons.edit_rounded,
                                                            color: Colors.white
                                                                .withValues(
                                                              alpha: 0.75,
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
                                                        behavior:
                                                            HitTestBehavior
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
                                                if (index <
                                                    filteredAccounts.length - 1)
                                                  Divider(
                                                    height: 1,
                                                    thickness: 0.6,
                                                    color: Colors.white
                                                        .withValues(
                                                      alpha: 0.06,
                                                    ),
                                                    indent: 58,
                                                  ),
                                              ],
                                            );
                                          },
                                        ),
                                      ),
                          ),
                        ],
                      ),
                    ),

                    // Top App Bar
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
                                color: Colors.white.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.22),
                                  width: 0.9,
                                ),
                              ),
                              child: Text(
                                '${accounts.length} of 20 accounts',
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

                    // Floating Bottom-Right '+' Droplet + Morph Card
                    FloatingPlusMorph(
                      controller: _morphController,
                      isAtLimit: isAtLimit,
                      limitBadgeText: '20/20',
                      onAtLimitTap: _showLimitReachedMessage,
                      onFabTap: () => _openAccountForm(),
                      cardHeight:
                          _morphMode == _AccountsMorphMode.delete ? 194.0 : 432.0,
                      cardBuilder: (close) {
                        if (_morphMode == _AccountsMorphMode.delete &&
                            _deletingAccount != null) {
                          final acc = _deletingAccount!;
                          final txCount = widget.vaultState
                              .countTransactionsForAccount(acc.id);
                          return DeleteConfirmSheet(
                            key: ValueKey('del_${acc.id}'),
                            title: 'Delete ${acc.name}?',
                            message:
                                '${acc.name} has $txCount ${txCount == 1 ? 'transaction' : 'transactions'}. They\'ll stay in your history, marked Archived.',
                            onCancel: close,
                            onConfirm: () async {
                              close();
                              await widget.vaultState.removeAccount(acc.id);
                            },
                          );
                        }
                        return AddAccountSheet(
                          key: ValueKey(_editingAccount?.id ?? 'new_acc'),
                          vaultState: widget.vaultState,
                          initialAccount: _editingAccount,
                          isEmbedded: true,
                          onClose: close,
                        );
                      },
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
  final Set<String> selectedTypes;

  const _ConcentricRingsPainter({
    required this.slices,
    required this.selectedTypes,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final count = slices.length.clamp(1, 5);
    final strokeWidth = count <= 3 ? 7.5 : (count == 4 ? 6.2 : 5.2);
    const ringGap = 3.2;
    final outerRadius = (size.width / 2) - strokeWidth / 2 - 2;
    final hasFilter = selectedTypes.isNotEmpty;

    for (int i = 0; i < count; i++) {
      final slice = slices[i];
      final radius = outerRadius - i * (strokeWidth + ringGap);
      if (radius <= 14) break;

      final isSelected = selectedTypes.contains(slice.type);
      final isDimmed = hasFilter && !isSelected;
      final activeWidth = isSelected ? strokeWidth + 1.2 : strokeWidth;
      final rect = Rect.fromCircle(center: center, radius: radius);

      // Subtle track
      final trackPaint = Paint()
        ..color = Colors.white.withValues(alpha: isDimmed ? 0.03 : 0.07)
        ..style = PaintingStyle.stroke
        ..strokeWidth = activeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawCircle(center, radius, trackPaint);

      final sweep = (slice.fraction * 2 * math.pi).clamp(0.15, 2 * math.pi);
      const startAngle = -math.pi / 2;

      // Soft neon glow behind the active arc
      if (!isDimmed) {
        final glowPaint = Paint()
          ..color = slice.color.withValues(alpha: isSelected ? 0.55 : 0.36)
          ..style = PaintingStyle.stroke
          ..strokeWidth = activeWidth + (isSelected ? 3.5 : 2.0)
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0);
        canvas.drawArc(rect, startAngle, sweep, false, glowPaint);
      }

      // Crisp foreground arc
      final arcPaint = Paint()
        ..color = slice.color.withValues(alpha: isDimmed ? 0.22 : 1.0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = activeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, startAngle, sweep, false, arcPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ConcentricRingsPainter oldDelegate) {
    return oldDelegate.slices != slices ||
        oldDelegate.selectedTypes != selectedTypes;
  }
}
