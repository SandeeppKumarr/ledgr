import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' hide GlassCard;
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../widgets/glass_card.dart';
import '../../../widgets/morphing_privacy_amount.dart';

class NetWorthCard extends StatefulWidget {
  final int totalNetBalanceCents;
  final int monthlyIncomeCents;
  final int monthlyExpensesCents;
  final int savingsRatePct;
  final int todayIncomeCents;
  final int todayExpensesCents;
  final bool? isPrivacyMode;

  const NetWorthCard({
    super.key,
    required this.totalNetBalanceCents,
    required this.monthlyIncomeCents,
    required this.monthlyExpensesCents,
    required this.savingsRatePct,
    this.todayIncomeCents = 0,
    this.todayExpensesCents = 0,
    this.isPrivacyMode,
  });

  @override
  State<NetWorthCard> createState() => _NetWorthCardState();
}

class _NetWorthCardState extends State<NetWorthCard> with TickerProviderStateMixin {
  bool _isToday = false;
  late bool _wasPrivacyMode;

  late AnimationController _fluidController;
  late AnimationController _settleController;
  late AnimationController _blendToFluidController;

  double _fromRatio = 0.50;
  double _targetRatio = 0.50;
  double _currentDisplayRatio = 0.50;

  bool get _effectivePrivacyMode =>
      widget.isPrivacyMode ?? CurrencyFormatter.overviewPrivacyMode;

  @override
  void initState() {
    super.initState();
    _wasPrivacyMode = _effectivePrivacyMode;

    // Organic continuous fluid wave: 4-second gentle breathing cycle
    _fluidController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3800),
    );

    // Smooth settle back to true financial ratio when privacy is toggled off
    _settleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );

    // Smooth blend from real split into fluid wave when privacy is toggled on
    _blendToFluidController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );

    if (_wasPrivacyMode) {
      _currentDisplayRatio = _computeFluidWave(0.0);
      _fluidController.repeat();
    } else {
      _currentDisplayRatio = _getTrueIncomeRatio();
      _settleController.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(NetWorthCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldPrivacy = oldWidget.isPrivacyMode ?? CurrencyFormatter.overviewPrivacyMode;
    final newPrivacy = _effectivePrivacyMode;

    if (oldPrivacy != newPrivacy) {
      _wasPrivacyMode = newPrivacy;
      if (!newPrivacy) {
        // Turning OFF hidden mode:
        // Snapshot the EXACT ratio currently visible on screen and smoothly glide to true financial ratio
        _fromRatio = _currentDisplayRatio;
        _targetRatio = _getTrueIncomeRatio();
        _fluidController.stop();
        _blendToFluidController.stop();
        _settleController.forward(from: 0.0);
      } else {
        // Turning ON hidden mode:
        // Snapshot current ratio and seamlessly blend into the fluid oscillation wave
        _fromRatio = _currentDisplayRatio;
        _settleController.stop();
        _blendToFluidController.forward(from: 0.0);
        if (!_fluidController.isAnimating) {
          _fluidController.repeat();
        }
      }
    }
  }

  @override
  void dispose() {
    _fluidController.dispose();
    _settleController.dispose();
    _blendToFluidController.dispose();
    super.dispose();
  }

  double _getTrueIncomeRatio() {
    final currentIncomeCents = _isToday ? widget.todayIncomeCents : widget.monthlyIncomeCents;
    final currentExpensesCents = _isToday ? widget.todayExpensesCents : widget.monthlyExpensesCents;
    final totalFlow = currentIncomeCents + currentExpensesCents;
    if (totalFlow > 0) {
      // True ratio strictly from 0.0 (100% expense) to 1.0 (100% income)
      return (currentIncomeCents / totalFlow).clamp(0.0, 1.0);
    }
    return 0.50;
  }

  double _computeFluidWave(double t) {
    // Satisfying double-harmonic fluid oscillation (swings smoothly between 34% and 66%)
    final wave1 = math.sin(t * 2 * math.pi);
    final wave2 = math.sin(t * 4 * math.pi) * 0.22;
    final combined = (wave1 + wave2) / 1.22;
    return (0.50 + (combined * 0.16)).clamp(0.20, 0.80);
  }

  double _computeCurrentRatio() {
    final isPrivate = _effectivePrivacyMode;
    final trueRatio = _getTrueIncomeRatio();

    if (isPrivate) {
      final waveRatio = _computeFluidWave(_fluidController.value);
      if (_blendToFluidController.isAnimating) {
        final t = Curves.easeInOutCubic.transform(_blendToFluidController.value);
        return (ui.lerpDouble(_fromRatio, waveRatio, t) ?? waveRatio).clamp(0.0, 1.0);
      }
      return waveRatio;
    } else {
      if (_settleController.isAnimating) {
        final t = Curves.easeOutCubic.transform(_settleController.value);
        return (ui.lerpDouble(_fromRatio, _targetRatio, t) ?? _targetRatio).clamp(0.0, 1.0);
      }
      return trueRatio;
    }
  }

  double _getTextOpacity() {
    if (_effectivePrivacyMode) {
      if (_blendToFluidController.isAnimating) {
        return (1.0 - Curves.easeOut.transform(_blendToFluidController.value)).clamp(0.0, 1.0);
      }
      return 0.0;
    } else {
      if (_settleController.isAnimating) {
        // Fade in smoothly as the gauge docks into position
        final t = ((_settleController.value - 0.40) / 0.60).clamp(0.0, 1.0);
        return Curves.easeIn.transform(t);
      }
      return 1.0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final netGain = widget.monthlyIncomeCents - widget.monthlyExpensesCents;
    final bool isPositive = netGain >= 0;
    const maroonLiquid = Color(0xFFA81D37); // Deep velvet imperial maroon
    const maroonText = Color(0xFFD63B59);   // High-contrast readable maroon tone

    // Calculate savings rate or overspent percentage
    final int badgePct;
    final String badgeLabel;
    if (isPositive) {
      badgePct = widget.savingsRatePct;
      badgeLabel = '$badgePct% saved';
    } else {
      if (widget.monthlyIncomeCents > 0) {
        badgePct = (((widget.monthlyExpensesCents - widget.monthlyIncomeCents) / widget.monthlyIncomeCents) * 100).round();
      } else {
        badgePct = 100;
      }
      badgeLabel = '$badgePct% overspent';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        borderRadius: 24,
        backgroundColor: AppColors.glassCard,
        borderGradient: AppGradients.specularBorder,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.auto_awesome,
                      size: 13,
                      color: AppColors.ink(0.65),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'NET WORTH',
                      style: TextStyle(
                        fontSize: 12.0,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                // Top Badge: Smooth morphing pill transitioning between neutral Protected vault badge
                // and visible savings/overspent status with animated width, color, and icon/text crossfade.
                AnimatedContainer(
                  duration: const Duration(milliseconds: 380),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(horizontal: 8.5, vertical: 3.5),
                  decoration: BoxDecoration(
                    color: _effectivePrivacyMode
                        ? AppColors.ink(0.06)
                        : (isPositive ? const Color(0xFF10B981) : maroonLiquid).withOpacity(0.16),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _effectivePrivacyMode
                          ? AppColors.ink(0.18)
                          : (isPositive ? const Color(0xFF10B981) : maroonLiquid).withOpacity(0.35),
                      width: 0.8,
                    ),
                  ),
                  child: AnimatedSize(
                    duration: const Duration(milliseconds: 380),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.center,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 240),
                      switchInCurve: Curves.easeOut,
                      switchOutCurve: Curves.easeIn,
                      transitionBuilder: (child, animation) {
                        return FadeTransition(
                          opacity: animation,
                          child: ScaleTransition(
                            scale: Tween<double>(begin: 0.88, end: 1.0).animate(animation),
                            child: child,
                          ),
                        );
                      },
                      child: _effectivePrivacyMode
                          ? Row(
                              key: const ValueKey('privacy_badge_content'),
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.shield_outlined,
                                  size: 11,
                                  color: AppColors.textPrimary.withOpacity(0.92),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Protected',
                                  style: TextStyle(
                                    fontFamily: 'PlusJakartaSans',
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary.withOpacity(0.92),
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ],
                            )
                          : Row(
                              key: const ValueKey('visible_badge_content'),
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isPositive ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
                                  size: 11,
                                  color: isPositive ? const Color(0xFF10B981) : maroonText,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  badgeLabel,
                                  style: TextStyle(
                                    fontFamily: 'PlusJakartaSans',
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: isPositive ? const Color(0xFF10B981) : maroonText,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            MorphingPrivacyAmount(
              cents: widget.totalNetBalanceCents,
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w800,
                letterSpacing: -1.0,
                color: AppColors.textPrimary,
              ),
              dotSize: 13.0,
              dotSpacing: 5.0,
              isPrivate: _effectivePrivacyMode,
            ),
            const SizedBox(height: 12),
            // Unified Cash Flow Split Capsule
            _buildCashFlowSplitCapsule(),
          ],
        ),
      ),
    );
  }

  // Authentic Account-Type Selector using GlassTabBar.bottom with stretch physics
  Widget _buildAccountStylePeriodSwitcher() {
    return Container(
      width: 98,
      height: 30,
      decoration: BoxDecoration(
        color: AppColors.isLight
            ? AppColors.ink(0.055)
            : const Color(0x0DFFFFFF),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: AppColors.ink(0.11),
          width: 0.85,
        ),
      ),
      child: RepaintBoundary(
        child: GlassTabBar.bottom(
        selectedIndex: _isToday ? 0 : 1,
        onTabSelected: (index) {
          HapticFeedback.selectionClick();
          final willBeToday = (index == 0);
          if (_isToday != willBeToday) {
            setState(() {
              _isToday = willBeToday;
              if (!_effectivePrivacyMode) {
                _fromRatio = _currentDisplayRatio;
                _targetRatio = _getTrueIncomeRatio();
                _settleController.forward(from: 0.0);
              }
            });
          }
        },
        horizontalPadding: 0,
        verticalPadding: 0,
        barHeight: 30,
        barBorderRadius: 15,
        indicatorBorderRadius: 14,
        indicatorExpansion: const EdgeInsets.symmetric(horizontal: 5, vertical: 6),
        settings: LiquidGlassSettings(
          glassColor: AppColors.isLight
              ? const Color(0x181D1B18)
              : const Color(0x0AFFFFFF),
          thickness: 24,
          blur: 1.5,
          chromaticAberration: AppColors.isLight ? 0.005 : 0.015,
          saturation: AppColors.isLight ? 1.1 : 1.6,
          lightIntensity: AppColors.isLight ? 0.35 : 0.15,
          ambientStrength: AppColors.isLight ? 0.35 : 0.2,
        ),
        indicatorColor: AppColors.isLight
            ? const Color(0xFFFFFFFF)
            : const Color(0x38FFFFFF),
        indicatorSettings: LiquidGlassSettings(
          glassColor: AppColors.isLight
              ? const Color(0xE8FFFFFF)
              : const Color(0x40FFFFFF),
          thickness: 24,
          blur: 2.0,
          chromaticAberration: AppColors.isLight ? 0.005 : 0.015,
          lightIntensity: AppColors.isLight ? 0.55 : 0.40,
          ambientStrength: AppColors.isLight ? 0.45 : 0.35,
        ),
        quality: GlassQuality.premium,
        backgroundQuality: GlassQuality.premium,
        selectedLabelColor:
            AppColors.isLight ? AppColors.textPrimary : Colors.white,
        unselectedLabelColor: AppColors.textSecondary,
        labelFontSize: 9.5,
        selectedLabelStyle: const TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w600,
          fontFamily: 'PlusJakartaSans',
          letterSpacing: -0.2,
        ),
        unselectedLabelStyle: const TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w500,
          fontFamily: 'PlusJakartaSans',
          letterSpacing: -0.2,
        ),
        tabs: const [
          GlassTab(label: 'Today'),
          GlassTab(label: 'Month'),
        ],
      ),
      ),
    );
  }

  Widget _buildCashFlowSplitCapsule() {
    const maroonLiquid = Color(0xFFA81D37); // Deep velvet imperial maroon
    const maroonText = Color(0xFFD63B59);   // High-contrast readable maroon tone
    final currentIncomeCents = _isToday ? widget.todayIncomeCents : widget.monthlyIncomeCents;
    final currentExpensesCents = _isToday ? widget.todayExpensesCents : widget.monthlyExpensesCents;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.ink(0.045),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.ink(0.12),
          width: 0.85,
        ),
      ),
      child: Column(
        children: [
          // 1. Mini-Header Row: "CASH FLOW" (left) & Account-Style Period Switcher (right)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                'CASH FLOW',
                style: TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 12.0,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  color: AppColors.textSecondary,
                ),
              ),
              _buildAccountStylePeriodSwitcher(),
            ],
          ),

          const SizedBox(height: 8),

          // 2. Numbers Row: +Income vs -Expenses
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              MorphingPrivacyAmount(
                cents: currentIncomeCents,
                prefix: '+\$',
                style: const TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF10B981), // Consistent Emerald
                  letterSpacing: -0.3,
                ),
                dotSize: 8.0,
                dotSpacing: 3.5,
                isPrivate: _effectivePrivacyMode,
              ),
              MorphingPrivacyAmount(
                cents: currentExpensesCents,
                prefix: '-\$',
                style: const TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: maroonText, // High-contrast readable maroon
                  letterSpacing: -0.3,
                ),
                dotSize: 8.0,
                dotSpacing: 3.5,
                isPrivate: _effectivePrivacyMode,
              ),
            ],
          ),

          const SizedBox(height: 8),

          // 3. Liquid in a Glass Tube Gauge with Smooth Fluid Split & Settle (isolated repaint!)
          RepaintBoundary(
            child: AnimatedBuilder(
            animation: Listenable.merge([
              _fluidController,
              _settleController,
              _blendToFluidController,
            ]),
            builder: (context, _) {
              final displayRatio = _computeCurrentRatio();
              _currentDisplayRatio = displayRatio;
              final textOpacity = _getTextOpacity();

              final hasIncome = displayRatio > 0.005;
              final hasExpense = (1.0 - displayRatio) > 0.005;
              final hasBoth = hasIncome && hasExpense;

              final int incomePct;
              final int expensePct;
              if (!hasIncome) {
                incomePct = 0;
                expensePct = 100;
              } else if (!hasExpense) {
                incomePct = 100;
                expensePct = 0;
              } else {
                incomePct = (displayRatio * 100).round().clamp(1, 99);
                expensePct = 100 - incomePct;
              }

              return Container(
                height: 20.0,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(100),
                  border: Border.all(
                    color: AppColors.ink(0.14),
                    width: 0.9,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.isLight
                          ? const Color(0x1E2B241A)
                          : Colors.black.withOpacity(0.40),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(100),
                  child: Stack(
                    children: [
                      // 1. Dual Liquid Volumes Layer with Sub-pixel Smooth LayoutBuilder
                      Positioned.fill(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final dividerWidth = hasBoth ? 2.5 : 0.0;
                            final contentWidth = math.max(0.0, constraints.maxWidth - dividerWidth);
                            final incomeWidth = hasIncome ? (contentWidth * displayRatio).clamp(0.0, contentWidth) : 0.0;
                            final expenseWidth = hasExpense ? (contentWidth - incomeWidth).clamp(0.0, contentWidth) : 0.0;

                            return Row(
                              children: [
                                // Income (Emerald) Volume
                                if (hasIncome)
                                  SizedBox(
                                    width: incomeWidth,
                                    height: double.infinity,
                                    child: Container(
                                      decoration: const BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            Color(0xFF34D399), // Emerald highlight
                                            Color(0xFF10B981), // Consistent Emerald core
                                            Color(0xFF059669), // Emerald deep base
                                          ],
                                          stops: [0.0, 0.40, 1.0],
                                        ),
                                      ),
                                      alignment: Alignment.centerLeft,
                                      padding: const EdgeInsets.only(left: 10),
                                      child: (incomeWidth > 36.0 && textOpacity > 0.01)
                                          ? FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                '$incomePct%',
                                                style: TextStyle(
                                                  fontFamily: 'PlusJakartaSans',
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: Colors.white.withValues(alpha: textOpacity),
                                                  letterSpacing: -0.2,
                                                ),
                                              ),
                                            )
                                          : null,
                                    ),
                                  ),
                                // Dividing meniscus line (only when both exist)
                                if (hasBoth)
                                  Container(
                                    width: dividerWidth,
                                    height: double.infinity,
                                    decoration: BoxDecoration(
                                      color: AppColors.background,
                                      border: Border(
                                        left: BorderSide(
                                          color: AppColors.ink(0.35),
                                          width: 0.8,
                                        ),
                                        right: BorderSide(
                                          color: AppColors.ink(0.35),
                                          width: 0.8,
                                        ),
                                      ),
                                    ),
                                  ),
                                // Expense (Maroon) Volume
                                if (hasExpense)
                                  SizedBox(
                                    width: expenseWidth,
                                    height: double.infinity,
                                    child: Container(
                                      color: maroonLiquid, // Deep velvet imperial maroon
                                      alignment: Alignment.centerRight,
                                      padding: const EdgeInsets.only(right: 10),
                                      child: (expenseWidth > 36.0 && textOpacity > 0.01)
                                          ? FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                '$expensePct%',
                                                style: TextStyle(
                                                  fontFamily: 'PlusJakartaSans',
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: Colors.white.withValues(alpha: textOpacity),
                                                  letterSpacing: -0.2,
                                                ),
                                              ),
                                            )
                                          : null,
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                      ),

                      // 2. Glass Tube Specular Gloss Reflection (Top highlight streak)
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: 7.0,
                        child: IgnorePointer(
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(100)),
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  AppColors.ink(0.20),
                                  AppColors.ink(0.0),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),

                      // 3. Glass Tube Bottom Refraction Rim
                      Positioned(
                        bottom: 0,
                        left: 0,
                        right: 0,
                        height: 2.0,
                        child: IgnorePointer(
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(100)),
                              color: AppColors.ink(0.06),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          ),
        ],
      ),
    );
  }
}
