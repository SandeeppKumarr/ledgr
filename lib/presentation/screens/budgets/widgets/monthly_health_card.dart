import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../widgets/glass_card.dart';
import 'budget_category_item.dart';

class MonthlyHealthCard extends StatelessWidget {
  final int totalSpent;
  final int totalLimit;
  final int nonMonthlyCount;
  final DateTime? now;

  const MonthlyHealthCard({
    super.key,
    required this.totalSpent,
    required this.totalLimit,
    this.nonMonthlyCount = 0,
    this.now,
  });

  @override
  Widget build(BuildContext context) {
    final hasBudget = totalLimit > 0;
    final metrics = BudgetPaceMetrics.compute(
      spentCents: totalSpent,
      limitCents: totalLimit,
      period: 'MONTHLY',
      now: now,
    );

    final statusColor =
        hasBudget ? metrics.statusTextColor : AppColors.textSecondary;
    final statusAccent =
        hasBudget ? metrics.statusAccentColor : Colors.white;
    final statusLabel = hasBudget ? metrics.statusLabel : 'NO LIMITS';

    final Color projectedColor;
    if (!hasBudget) {
      projectedColor = AppColors.textMuted;
    } else if (metrics.projectedCents > totalLimit) {
      projectedColor = AppColors.coralText;
    } else if (metrics.projectedCents > (totalLimit * 0.90).round()) {
      projectedColor = AppColors.amber;
    } else {
      projectedColor = AppColors.emerald;
    }

    final heroAmountText = hasBudget
        ? CurrencyFormatter.formatCents(metrics.remainingCents.abs())
        : CurrencyFormatter.formatCents(0);
    final heroSuffix = hasBudget ? (metrics.isOver ? 'over' : 'left') : 'budgeted';

    final int elapsedPctInt = (metrics.elapsedPct * 100).round();
    final int spentPctInt = hasBudget ? (metrics.spentPctRaw * 100).round() : 0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
      child: RepaintBoundary(
        child: GlassCard(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
          borderRadius: 24,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Header Row: SAFE TO SPEND + Semantic Status Capsule
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.speed_rounded,
                        size: 13.5,
                        color: Colors.white.withValues(alpha: 0.62),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'SAFE TO SPEND',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      if (nonMonthlyCount > 0) ...[
                        const SizedBox(width: 6),
                        Text(
                          '· +$nonMonthlyCount wk/yr',
                          style: const TextStyle(
                            fontSize: 10.0,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textMuted,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8.5,
                      vertical: 4.0,
                    ),
                    decoration: BoxDecoration(
                      color: statusAccent.withValues(alpha: hasBudget ? 0.14 : 0.06),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color:
                            statusAccent.withValues(alpha: hasBudget ? 0.34 : 0.14),
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            color: statusColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          statusLabel,
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                            color: statusColor,
                            height: 1.0,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              // 2. Hero Remaining Figure
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            heroAmountText,
                            style: TextStyle(
                              fontSize: 31,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -1.1,
                              height: 1.05,
                              color: (hasBudget && metrics.isOver)
                                  ? AppColors.coralText
                                  : AppColors.textPrimary,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                          const SizedBox(width: 7),
                          Text(
                            heroSuffix,
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.2,
                              color: (hasBudget && metrics.isOver)
                                  ? AppColors.coralText.withValues(alpha: 0.90)
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 6),

              // 3. Daily Allowance Line
              _buildDailyAllowanceLine(hasBudget, metrics),

              const SizedBox(height: 14),

              // 4. Inner Frosted Obsidian Pace Capsule + 3-Stat Row
              Container(
                padding: const EdgeInsets.fromLTRB(13, 10, 13, 12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.045),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.11),
                    width: 0.9,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Aligned "Day XX" marker caption above TODAY pace tick
                    _TodayMarkerLabel(
                      elapsedPct: metrics.elapsedPct,
                      label: metrics.elapsedDayLabel,
                    ),
                    const SizedBox(height: 4),

                    // Obsidian Glass Tube Pacing Bar with REAL white TODAY tick
                    BudgetGlassTubeBar(
                      progress: hasBudget ? metrics.spentPctClamped : 0.0,
                      elapsedPct: metrics.elapsedPct,
                      status: hasBudget ? metrics.status : BudgetStatus.onTrack,
                      tubeHeight: 11.0,
                      tickOverhang: 3.5,
                    ),

                    const SizedBox(height: 7),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          hasBudget ? '$spentPctInt% used' : '0% used',
                          style: TextStyle(
                            fontSize: 11.0,
                            fontWeight: FontWeight.w600,
                            color: hasBudget
                                ? metrics.statusTextColor
                                : AppColors.textMuted,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        Text(
                          '$elapsedPctInt% of month elapsed',
                          style: const TextStyle(
                            fontSize: 11.0,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textMuted,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 11),
                    Container(
                      height: 0.8,
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                    const SizedBox(height: 11),

                    // 3-Column Stat Capsule: BUDGETED · SPENT · PROJECTED
                    Row(
                      children: [
                        Expanded(
                          child: _StatColumn(
                            label: 'BUDGETED',
                            value: CurrencyFormatter.formatCents(totalLimit),
                            valueColor: AppColors.textPrimary,
                          ),
                        ),
                        _verticalDivider(),
                        Expanded(
                          child: _StatColumn(
                            label: 'SPENT',
                            value: CurrencyFormatter.formatCents(totalSpent),
                            valueColor: AppColors.textPrimary,
                          ),
                        ),
                        _verticalDivider(),
                        Expanded(
                          child: _StatColumn(
                            label: 'PROJECTED',
                            value: CurrencyFormatter.formatCents(
                              hasBudget ? metrics.projectedCents : 0,
                            ),
                            valueColor: projectedColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDailyAllowanceLine(bool hasBudget, BudgetPaceMetrics metrics) {
    final daysSuffix = metrics.daysLeft == 0
        ? 'Last day of month'
        : '${metrics.daysLeft} ${metrics.daysLeft == 1 ? 'day' : 'days'} left in month';

    if (!hasBudget) {
      return Text(
        'Add a category limit to unlock daily pacing · $daysSuffix',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 12.0,
          fontWeight: FontWeight.w500,
          color: AppColors.textSecondary,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      );
    }

    if (metrics.isOver) {
      return Text.rich(
        TextSpan(
          style: const TextStyle(
            fontSize: 12.0,
            color: AppColors.textSecondary,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
          children: [
            const TextSpan(
              text: 'Pause discretionary spend',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.coralText,
              ),
            ),
            const TextSpan(
              text: '  ·  ',
              style: TextStyle(color: AppColors.textMuted),
            ),
            TextSpan(text: daysSuffix),
          ],
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }

    if (metrics.daysLeft == 0) {
      return Text.rich(
        TextSpan(
          style: const TextStyle(
            fontSize: 12.0,
            color: AppColors.textSecondary,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
          children: [
            TextSpan(
              text: '${CurrencyFormatter.formatCents(metrics.remainingCents)} today',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const TextSpan(
              text: '  ·  ',
              style: TextStyle(color: AppColors.textMuted),
            ),
            const TextSpan(text: 'Last day of month'),
          ],
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }

    return Text.rich(
      TextSpan(
        style: const TextStyle(
          fontSize: 12.0,
          color: AppColors.textSecondary,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
        children: [
          TextSpan(
            text:
                '${CurrencyFormatter.formatCents(metrics.dailyAllowanceCents)} / day',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const TextSpan(text: ' left'),
          const TextSpan(
            text: '  ·  ',
            style: TextStyle(color: AppColors.textMuted),
          ),
          TextSpan(text: daysSuffix),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _verticalDivider() {
    return Container(
      width: 0.8,
      height: 28,
      margin: const EdgeInsets.symmetric(horizontal: 6),
      color: Colors.white.withValues(alpha: 0.08),
    );
  }
}

class _TodayMarkerLabel extends StatelessWidget {
  final double elapsedPct;
  final String label;

  const _TodayMarkerLabel({
    required this.elapsedPct,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    const pillWidth = 52.0;
    return SizedBox(
      height: 15,
      width: double.infinity,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxW = constraints.maxWidth;
          final targetCenter = maxW * elapsedPct.clamp(0.02, 0.98);
          final left = (targetCenter - (pillWidth / 2))
              .clamp(0.0, (maxW - pillWidth).clamp(0.0, maxW));
          return Stack(
            children: [
              Positioned(
                left: left,
                width: pillWidth,
                top: 0,
                child: Center(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5.5, vertical: 1.5),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.24),
                        width: 0.6,
                      ),
                    ),
                    child: Text(
                      label.toUpperCase(),
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                        color: Colors.white.withValues(alpha: 0.92),
                        height: 1.0,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _StatColumn({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          maxLines: 1,
          style: const TextStyle(
            fontSize: 9.0,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.9,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            maxLines: 1,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.25,
              color: valueColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}
