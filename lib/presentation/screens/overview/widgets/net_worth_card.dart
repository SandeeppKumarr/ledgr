import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../widgets/glass_card.dart';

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
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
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
            Text(
              CurrencyFormatter.formatCents(widget.totalNetBalanceCents),
              style: const TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w800,
                letterSpacing: -1.0,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            // Unified Cash Flow Split Capsule
            _buildCashFlowSplitCapsule(),
          ],
        ),
      ),
    );
  }

  // Account Type Selector-style sliding frosted glass period switcher
  Widget _buildAccountStylePeriodSwitcher() {
    return Container(
      width: 124,
      height: 28,
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        color: const Color(0x0DFFFFFF),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: Colors.white.withOpacity(0.08),
          width: 0.8,
        ),
      ),
      child: Stack(
        children: [
          // 1. Sliding Frosted Glass Indicator Pill (mirrors Account Type GlassTabBar indicator)
          AnimatedAlign(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            alignment: _isToday ? Alignment.centerLeft : Alignment.centerRight,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              heightFactor: 1.0,
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0x38FFFFFF),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.22),
                    width: 0.8,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.white.withOpacity(0.08),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 2. Interactive Clickable Labels Row
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    if (!_isToday) {
                      HapticFeedback.selectionClick();
                      setState(() => _isToday = true);
                    }
                  },
                  behavior: HitTestBehavior.opaque,
                  child: Center(
                    child: Text(
                      'Today',
                      style: TextStyle(
                        fontFamily: 'PlusJakartaSans',
                        fontSize: 10.0,
                        fontWeight: _isToday ? FontWeight.w700 : FontWeight.w600,
                        color: _isToday ? Colors.white : const Color(0xFF8E93A2),
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    if (_isToday) {
                      HapticFeedback.selectionClick();
                      setState(() => _isToday = false);
                    }
                  },
                  behavior: HitTestBehavior.opaque,
                  child: Center(
                    child: Text(
                      'Month',
                      style: TextStyle(
                        fontFamily: 'PlusJakartaSans',
                        fontSize: 10.0,
                        fontWeight: !_isToday ? FontWeight.w700 : FontWeight.w600,
                        color: !_isToday ? Colors.white : const Color(0xFF8E93A2),
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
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
    final isPrivacy = CurrencyFormatter.isPrivacyMode;

    final incomeText = isPrivacy
        ? '+\$••••••'
        : '+${CurrencyFormatter.formatCents(currentIncomeCents)}';
    final expenseText = isPrivacy
        ? '-\$••••••'
        : '-${CurrencyFormatter.formatCents(currentExpensesCents)}';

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
                  fontSize: 10.0,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.9,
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
              Text(
                incomeText,
                style: const TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF10B981), // Consistent Emerald
                  letterSpacing: -0.3,
                ),
              ),
              Text(
                expenseText,
                style: const TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: maroonText, // High-contrast readable maroon
                  letterSpacing: -0.3,
                ),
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
