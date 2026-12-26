import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../domain/models/models.dart';
import '../../../widgets/glass_card.dart';

class AnalyticsKpiHeroCard extends StatelessWidget {
  final AnalyticsSummary? summary;
  final String periodLabel;

  const AnalyticsKpiHeroCard({
    super.key,
    required this.summary,
    required this.periodLabel,
  });

  @override
  Widget build(BuildContext context) {
    final incomeCents = summary?.totalIncomeCents ?? 0;
    final expenseCents = summary?.totalExpensesCents ?? 0;
    final netCents = incomeCents - expenseCents;
    final avgMonthlyCents = summary?.avgMonthlyExpenseCents ?? 0;
    final txCount = summary?.txCount ?? 0;
    final savingsRatePct = summary?.savingsRatePct ?? 0;
    final totalFlow = incomeCents + expenseCents;
    final hasActivity = totalFlow > 0;
    final isPositive = netCents >= 0;

    final Color heroColor;
    if (!hasActivity || netCents == 0) {
      heroColor = AppColors.textPrimary;
    } else if (isPositive) {
      heroColor = AppColors.emerald;
    } else {
      heroColor = AppColors.coralText;
    }

    final Color badgeTint;
    final Color badgeTextColor;
    final String badgeText;
    final IconData? badgeIcon;
    if (!hasActivity) {
      badgeTint = Colors.white;
      badgeTextColor = AppColors.textSecondary;
      badgeText = 'No activity';
      badgeIcon = null;
    } else if (netCents == 0) {
      badgeTint = Colors.white;
      badgeTextColor = AppColors.textSecondary;
      badgeText = 'Break even';
      badgeIcon = Icons.remove_rounded;
    } else if (isPositive) {
      badgeTint = AppColors.emerald;
      badgeTextColor = AppColors.emerald;
      badgeText = '$savingsRatePct% saved';
      badgeIcon = Icons.arrow_upward_rounded;
    } else {
      badgeTint = AppColors.coral;
      badgeTextColor = AppColors.coralText;
      badgeText = incomeCents > 0
          ? '${savingsRatePct.abs()}% overspent'
          : 'Overspent';
      badgeIcon = Icons.arrow_downward_rounded;
    }

    final targetRatio = hasActivity
        ? (incomeCents / totalFlow).clamp(0.0, 1.0)
        : 0.5;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GlassCard(
        borderRadius: 24,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header + Semantic Savings Rate Capsule
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.query_stats_rounded,
                      size: 13.5,
                      color: Colors.white.withValues(alpha: 0.62),
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'NET CASH FLOW',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3.5,
                  ),
                  decoration: BoxDecoration(
                    color: badgeTint.withValues(
                      alpha: (!hasActivity || netCents == 0) ? 0.06 : 0.16,
                    ),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: badgeTint.withValues(
                        alpha: (!hasActivity || netCents == 0) ? 0.12 : 0.34,
                      ),
                      width: 0.85,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (badgeIcon != null) ...[
                        Icon(badgeIcon, size: 11, color: badgeTextColor),
                        const SizedBox(width: 3),
                      ],
                      Text(
                        badgeText,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: badgeTextColor,
                          letterSpacing: -0.1,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Hero Tabular Net Cashflow Value
            SizedBox(
              width: double.infinity,
              child: Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    CurrencyFormatter.formatCents(
                      netCents,
                      showSign: netCents != 0,
                    ),
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1.1,
                      color: heroColor,
                      height: 1.1,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              !hasActivity
                  ? 'No cash flow recorded across $periodLabel window'
                  : (netCents > 0
                      ? 'Net surplus across $periodLabel window'
                      : (netCents < 0
                          ? 'Net deficit across $periodLabel window'
                          : 'Break even across $periodLabel window')),
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
                letterSpacing: -0.1,
              ),
            ),
            const SizedBox(height: 16),

            // Signature Dual-Tone Glass Tube Gauge (matching NetWorthCard)
            RepaintBoundary(
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(end: targetRatio),
                duration: const Duration(milliseconds: 420),
                curve: Curves.easeOutCubic,
                builder: (context, ratio, _) {
                  return _buildGlassTubeGauge(
                    hasActivity: hasActivity,
                    ratio: ratio,
                  );
                },
              ),
            ),
            const SizedBox(height: 14),

            // 2×2 Frosted Obsidian Metric Capsule
            Container(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.08),
                  width: 0.9,
                ),
              ),
              child: Column(
                children: [
                  IntrinsicHeight(
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildMetricCell(
                            label: 'INCOME',
                            value: CurrencyFormatter.formatCents(
                              incomeCents,
                              showSign: incomeCents > 0,
                            ),
                            valueColor: AppColors.emerald,
                            dotColor: AppColors.emerald,
                          ),
                        ),
                        Container(
                          width: 0.8,
                          color: Colors.white.withValues(alpha: 0.06),
                        ),
                        Expanded(
                          child: _buildMetricCell(
                            label: 'EXPENSES',
                            value: expenseCents > 0
                                ? CurrencyFormatter.formatCents(-expenseCents)
                                : CurrencyFormatter.formatCents(0),
                            valueColor: AppColors.coralText,
                            dotColor: AppColors.coralText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Divider(
                    height: 1,
                    thickness: 0.8,
                    color: Colors.white.withValues(alpha: 0.06),
                  ),
                  IntrinsicHeight(
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildMetricCell(
                            label: periodLabel == '1M'
                                ? 'DAILY AVG'
                                : 'AVG / MONTH',
                            value: CurrencyFormatter.formatCents(
                              periodLabel == '1M'
                                  ? (summary?.avgDailySpendCents ?? 0)
                                  : avgMonthlyCents,
                            ),
                            valueColor: AppColors.textPrimary,
                          ),
                        ),
                        Container(
                          width: 0.8,
                          color: Colors.white.withValues(alpha: 0.06),
                        ),
                        Expanded(
                          child: _buildMetricCell(
                            label: 'ENTRIES',
                            value: '$txCount',
                            valueColor: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGlassTubeGauge({
    required bool hasActivity,
    required double ratio,
  }) {
    final hasIncome = hasActivity && ratio > 0.005;
    final hasExpense = hasActivity && (1.0 - ratio) > 0.005;
    final hasBoth = hasIncome && hasExpense;

    final int incomePct;
    final int expensePct;
    if (!hasActivity) {
      incomePct = 0;
      expensePct = 0;
    } else if (!hasIncome) {
      incomePct = 0;
      expensePct = 100;
    } else if (!hasExpense) {
      incomePct = 100;
      expensePct = 0;
    } else {
      incomePct = (ratio * 100).round().clamp(1, 99);
      expensePct = 100 - incomePct;
    }

    return Container(
      height: 20,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF0B0E14),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.14),
          width: 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.40),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(100),
        child: Stack(
          children: [
            if (!hasActivity)
              const Center(
                child: Text(
                  'No inflow or outflow',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                    letterSpacing: 0.2,
                  ),
                ),
              )
            else
              Positioned.fill(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final dividerWidth = hasBoth ? 2.5 : 0.0;
                    final contentWidth =
                        math.max(0.0, constraints.maxWidth - dividerWidth);
                    final incomeWidth = hasIncome
                        ? (contentWidth * ratio).clamp(0.0, contentWidth)
                        : 0.0;
                    final expenseWidth = hasExpense
                        ? (contentWidth - incomeWidth).clamp(0.0, contentWidth)
                        : 0.0;

                    return Row(
                      children: [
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
                                    Color(0xFF34D399),
                                    AppColors.emerald,
                                    AppColors.emeraldDark,
                                  ],
                                  stops: [0.0, 0.40, 1.0],
                                ),
                              ),
                              alignment: Alignment.centerLeft,
                              padding: const EdgeInsets.only(left: 10),
                              child: incomeWidth > 38
                                  ? FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        '$incomePct%',
                                        style: const TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF022C1E),
                                          letterSpacing: -0.2,
                                          fontFeatures: [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    )
                                  : null,
                            ),
                          ),
                        if (hasBoth)
                          Container(
                            width: dividerWidth,
                            height: double.infinity,
                            decoration: BoxDecoration(
                              color: const Color(0xFF0B0E14),
                              border: Border(
                                left: BorderSide(
                                  color: Colors.white.withValues(alpha: 0.35),
                                  width: 0.8,
                                ),
                                right: BorderSide(
                                  color: Colors.white.withValues(alpha: 0.35),
                                  width: 0.8,
                                ),
                              ),
                            ),
                          ),
                        if (hasExpense)
                          SizedBox(
                            width: expenseWidth,
                            height: double.infinity,
                            child: Container(
                              color: AppColors.coral,
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 10),
                              child: expenseWidth > 38
                                  ? FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        '$expensePct%',
                                        style: const TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                          letterSpacing: -0.2,
                                          fontFeatures: [
                                            FontFeature.tabularFigures(),
                                          ],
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
            // Top specular gloss highlight
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 7,
              child: IgnorePointer(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(100),
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withValues(alpha: 0.20),
                        Colors.white.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Bottom refraction rim
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              height: 2,
              child: IgnorePointer(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(100),
                    ),
                    color: Colors.white.withValues(alpha: 0.06),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCell({
    required String label,
    required String value,
    required Color valueColor,
    Color? dotColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              if (dotColor != null) ...[
                Container(
                  width: 5.5,
                  height: 5.5,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.9,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: valueColor,
                letterSpacing: -0.3,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
