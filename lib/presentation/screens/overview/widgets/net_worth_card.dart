import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../widgets/glass_card.dart';

class NetWorthCard extends StatelessWidget {
  final int totalNetBalanceCents;
  final int monthlyIncomeCents;
  final int monthlyExpensesCents;
  final int savingsRatePct;

  const NetWorthCard({
    super.key,
    required this.totalNetBalanceCents,
    required this.monthlyIncomeCents,
    required this.monthlyExpensesCents,
    required this.savingsRatePct,
  });

  @override
  Widget build(BuildContext context) {
    final netGain = monthlyIncomeCents - monthlyExpensesCents;
    final bool isPositive = netGain >= 0;

    // Calculate savings rate or overspent percentage
    final int badgePct;
    final String badgeLabel;
    if (isPositive) {
      badgePct = savingsRatePct;
      badgeLabel = '$badgePct% saved';
    } else {
      if (monthlyIncomeCents > 0) {
        badgePct = (((monthlyExpensesCents - monthlyIncomeCents) / monthlyIncomeCents) * 100).round();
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
                    color: (isPositive ? AppColors.emerald : AppColors.coral).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: (isPositive ? AppColors.emerald : AppColors.coral).withOpacity(0.3),
                      width: 0.8,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isPositive ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
                        size: 11,
                        color: isPositive ? AppColors.emerald : AppColors.coral,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        badgeLabel,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: isPositive ? AppColors.emerald : AppColors.coral,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              CurrencyFormatter.formatCents(totalNetBalanceCents),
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

  Widget _buildCashFlowSplitCapsule() {
    final totalFlow = monthlyIncomeCents + monthlyExpensesCents;
    final double incomeRatio;
    final double expenseRatio;
    if (totalFlow > 0) {
      incomeRatio = (monthlyIncomeCents / totalFlow).clamp(0.0, 1.0);
      expenseRatio = (monthlyExpensesCents / totalFlow).clamp(0.0, 1.0);
    } else {
      incomeRatio = 0.5;
      expenseRatio = 0.5;
    }

    final incomePct = (incomeRatio * 100).round();
    final expensePct = (expenseRatio * 100).round();
    final hasBoth = monthlyIncomeCents > 0 && monthlyExpensesCents > 0;
    final isPrivacy = CurrencyFormatter.isPrivacyMode;

    final incomeText = isPrivacy
        ? '+\$••••••'
        : '+${CurrencyFormatter.formatCents(monthlyIncomeCents)}';
    final expenseText = isPrivacy
        ? '-\$••••••'
        : '-${CurrencyFormatter.formatCents(monthlyExpensesCents)}';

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
          // Top Row: +Income (left), "THIS MONTH" chip (center), -Expenses (right)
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
                  color: AppColors.emerald,
                  letterSpacing: -0.3,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.10),
                    width: 0.8,
                  ),
                ),
                child: const Text(
                  'THIS MONTH',
                  style: TextStyle(
                    fontFamily: 'PlusJakartaSans',
                    fontSize: 9.0,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              Text(
                expenseText,
                style: const TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.coral,
                  letterSpacing: -0.3,
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Liquid in a Glass Tube Gauge
          Container(
            height: 20.0,
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFF0B0D13),
              borderRadius: BorderRadius.circular(100),
              border: Border.all(
                color: Colors.white.withOpacity(0.18),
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
                                    Color(0xFF5FFFC0), // Glossy top sheen
                                    Color(0xFF00F5A0), // Vivid emerald core
                                    Color(0xFF009C5A), // Deep liquid base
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
                                          color: Color(0xFF032B1C),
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
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0xFFFF8AA5), // Glossy top sheen
                                    Color(0xFFFF5277), // Vivid coral core
                                    Color(0xFFC41840), // Deep liquid base
                                  ],
                                  stops: [0.0, 0.40, 1.0],
                                ),
                              ),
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
                              Colors.white.withOpacity(0.32),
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
                    height: 2.5,
                    child: IgnorePointer(
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(100)),
                          color: Colors.white.withOpacity(0.08),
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
