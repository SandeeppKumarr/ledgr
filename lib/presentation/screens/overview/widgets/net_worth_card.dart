import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' hide GlassCard;
import '../../../../core/theme/app_colors.dart';
import '../../../widgets/glass_card.dart';
import '../../../widgets/morphing_privacy_amount.dart';

class NetWorthCard extends StatefulWidget {
  final int totalNetBalanceCents;
  final int monthlyIncomeCents;
  final int monthlyExpensesCents;
  final int savingsRatePct;
  final int todayIncomeCents;
  final int todayExpensesCents;

  const NetWorthCard({
    super.key,
    required this.totalNetBalanceCents,
    required this.monthlyIncomeCents,
    required this.monthlyExpensesCents,
    required this.savingsRatePct,
    this.todayIncomeCents = 0,
    this.todayExpensesCents = 0,
  });

  @override
  State<NetWorthCard> createState() => _NetWorthCardState();
}

class _NetWorthCardState extends State<NetWorthCard> {
  bool _isToday = false;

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
                      color: AppColors.cyan.withOpacity(0.8),
                    ),
                    const SizedBox(width: 5),
                    const Text(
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
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: (isPositive ? const Color(0xFF10B981) : maroonLiquid).withOpacity(0.16),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: (isPositive ? const Color(0xFF10B981) : maroonLiquid).withOpacity(0.35),
                      width: 0.8,
                    ),
                  ),
                  child: Row(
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
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: isPositive ? const Color(0xFF10B981) : maroonText,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            MorphingPrivacyAmount(
              cents: widget.totalNetBalanceCents,
              style: const TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w800,
                letterSpacing: -1.0,
                color: AppColors.textPrimary,
              ),
              dotSize: 13.0,
              dotSpacing: 5.0,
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
        color: const Color(0x0DFFFFFF),
        borderRadius: BorderRadius.circular(15),
      ),
      child: GlassTabBar.bottom(
        selectedIndex: _isToday ? 0 : 1,
        onTabSelected: (index) {
          HapticFeedback.selectionClick();
          setState(() => _isToday = (index == 0));
        },
        horizontalPadding: 0,
        verticalPadding: 0,
        barHeight: 30,
        barBorderRadius: 15,
        indicatorBorderRadius: 14,
        indicatorExpansion: const EdgeInsets.symmetric(horizontal: 5, vertical: 6),
        settings: const LiquidGlassSettings(
          glassColor: Color(0x0AFFFFFF),
          thickness: 24,
          blur: 1.5,
          chromaticAberration: 0.015,
          saturation: 1.6,
          lightIntensity: 0.15,
          ambientStrength: 0.2,
        ),
        indicatorColor: const Color(0x38FFFFFF),
        indicatorSettings: const LiquidGlassSettings(
          glassColor: Color(0x40FFFFFF),
          thickness: 24,
          blur: 2.0,
          chromaticAberration: 0.015,
          lightIntensity: 0.40,
          ambientStrength: 0.35,
        ),
        quality: GlassQuality.premium,
        backgroundQuality: GlassQuality.premium,
        springDescription: GlassSpring.snappy(
          duration: const Duration(milliseconds: 550),
        ),
        selectedLabelColor: Colors.white,
        unselectedLabelColor: const Color(0xFF8E93A2),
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
    );
  }

  Widget _buildCashFlowSplitCapsule() {
    const maroonLiquid = Color(0xFFA81D37); // Deep velvet imperial maroon
    const maroonText = Color(0xFFD63B59);   // High-contrast readable maroon tone
    final currentIncomeCents = _isToday ? widget.todayIncomeCents : widget.monthlyIncomeCents;
    final currentExpensesCents = _isToday ? widget.todayExpensesCents : widget.monthlyExpensesCents;
    final totalFlow = currentIncomeCents + currentExpensesCents;

    final double incomeRatio;
    final double expenseRatio;
    if (totalFlow > 0) {
      incomeRatio = (currentIncomeCents / totalFlow).clamp(0.0, 1.0);
      expenseRatio = (currentExpensesCents / totalFlow).clamp(0.0, 1.0);
    } else {
      incomeRatio = 0.5;
      expenseRatio = 0.5;
    }

    final incomePct = (incomeRatio * 100).round();
    final expensePct = (expenseRatio * 100).round();
    final hasBoth = currentIncomeCents > 0 && currentExpensesCents > 0;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withOpacity(0.08),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          // 1. Mini-Header Row: "CASH FLOW" (left) & Account-Style Period Switcher (right)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Text(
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

          // 2. Numbers Row: +Income (left, 100% breathing room) vs -Expenses (right, 100% breathing room)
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
              ),
            ],
          ),

          const SizedBox(height: 8),

          // 3. Liquid in a Glass Tube Gauge
          Container(
            height: 20.0,
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFF0B0D13),
              borderRadius: BorderRadius.circular(100),
              border: Border.all(
                color: Colors.white.withOpacity(0.14),
                width: 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.40),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(100),
              child: Stack(
                children: [
                  // 1. Dual Liquid Volumes Layer
                  Positioned.fill(
                    child: Row(
                      children: [
                        if (incomeRatio > 0)
                          Flexible(
                            flex: (incomeRatio * 1000).toInt(),
                            child: Container(
                              height: double.infinity,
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
                              child: incomeRatio >= 0.10
                                  ? FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        '$incomePct%',
                                        style: const TextStyle(
                                          fontFamily: 'PlusJakartaSans',
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF022C1E),
                                          letterSpacing: -0.2,
                                        ),
                                      ),
                                    )
                                  : null,
                            ),
                          ),
                        if (hasBoth)
                          Container(
                            width: 2.5,
                            height: double.infinity,
                            decoration: BoxDecoration(
                              color: const Color(0xFF090B10),
                              border: Border(
                                left: BorderSide(
                                  color: Colors.white.withOpacity(0.35),
                                  width: 0.8,
                                ),
                                right: BorderSide(
                                  color: Colors.white.withOpacity(0.35),
                                  width: 0.8,
                                ),
                              ),
                            ),
                          ),
                        if (expenseRatio > 0)
                          Flexible(
                            flex: (expenseRatio * 1000).toInt(),
                            child: Container(
                              height: double.infinity,
                              color: maroonLiquid, // Deep velvet imperial maroon
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 10),
                              child: expenseRatio >= 0.10
                                  ? FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        '$expensePct%',
                                        style: const TextStyle(
                                          fontFamily: 'PlusJakartaSans',
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                          letterSpacing: -0.2,
                                        ),
                                      ),
                                    )
                                  : null,
                            ),
                          ),
                      ],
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
                              Colors.white.withOpacity(0.20),
                              Colors.white.withOpacity(0.0),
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
                          color: Colors.white.withOpacity(0.06),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
