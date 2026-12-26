import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/vault_haptics.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../data/repositories/vault_repository.dart';
import '../../../../domain/models/models.dart';
import '../../../widgets/glass_card.dart';
import '../../transactions/widgets/category_selector_bar.dart';

enum BudgetStatus { onTrack, atRisk, over }

/// Single source of truth for budget period pacing, elapsed calendar ratios,
/// run-rate projection, and semantic colors across all Budgets widgets.
class BudgetPaceMetrics {
  final BudgetStatus status;
  final int elapsedDays;
  final int totalDays;
  final int daysLeft;
  final double elapsedPct;
  final double spentPctRaw;
  final double spentPctClamped;
  final double paceDeltaPct;
  final int remainingCents;
  final int dailyAllowanceCents;
  final int projectedCents;
  final String periodShort;
  final String periodName;
  final String elapsedDayLabel;

  const BudgetPaceMetrics({
    required this.status,
    required this.elapsedDays,
    required this.totalDays,
    required this.daysLeft,
    required this.elapsedPct,
    required this.spentPctRaw,
    required this.spentPctClamped,
    required this.paceDeltaPct,
    required this.remainingCents,
    required this.dailyAllowanceCents,
    required this.projectedCents,
    required this.periodShort,
    required this.periodName,
    required this.elapsedDayLabel,
  });

  bool get isOver => status == BudgetStatus.over;
  bool get isAtRisk => status == BudgetStatus.atRisk;
  bool get isOnTrack => status == BudgetStatus.onTrack;

  /// True when over limit or spending more than 12% ahead of calendar pace.
  bool get needsAttention => isOver || paceDeltaPct > 0.12;

  String get statusLabel {
    switch (status) {
      case BudgetStatus.over:
        return 'OVER LIMIT';
      case BudgetStatus.atRisk:
        return 'PACING HOT';
      case BudgetStatus.onTrack:
        return 'ON TRACK';
    }
  }

  String get compactStatusLabel {
    switch (status) {
      case BudgetStatus.over:
        return 'Over limit';
      case BudgetStatus.atRisk:
        return 'Pacing hot';
      case BudgetStatus.onTrack:
        return 'On track';
    }
  }

  Color get statusTextColor {
    switch (status) {
      case BudgetStatus.over:
        return AppColors.coralText;
      case BudgetStatus.atRisk:
        return AppColors.amber;
      case BudgetStatus.onTrack:
        return AppColors.emerald;
    }
  }

  Color get statusAccentColor {
    switch (status) {
      case BudgetStatus.over:
        return AppColors.coral;
      case BudgetStatus.atRisk:
        return AppColors.amber;
      case BudgetStatus.onTrack:
        return AppColors.emerald;
    }
  }

  static BudgetPaceMetrics fromBudget(Budget budget, {DateTime? now}) {
    return compute(
      spentCents: budget.spentCents,
      limitCents: budget.limitCents,
      period: budget.period,
      now: now,
    );
  }

  static BudgetPaceMetrics compute({
    required int spentCents,
    required int limitCents,
    String period = 'MONTHLY',
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    final normPeriod = period.toUpperCase();

    final int totalDays;
    final int elapsedDays;
    final int daysLeft;
    final String periodShort;
    final String periodName;
    final String elapsedDayLabel;

    if (normPeriod == 'WEEKLY') {
      totalDays = 7;
      elapsedDays = current.weekday.clamp(1, 7);
      daysLeft = (7 - current.weekday).clamp(0, 6);
      periodShort = 'WK';
      periodName = 'week';
      elapsedDayLabel = 'Day $elapsedDays';
    } else if (normPeriod == 'YEARLY') {
      final startOfYear = DateTime(current.year, 1, 1);
      final startOfNextYear = DateTime(current.year + 1, 1, 1);
      final todayMidnight = DateTime(current.year, current.month, current.day);
      totalDays = startOfNextYear.difference(startOfYear).inDays;
      elapsedDays =
          (todayMidnight.difference(startOfYear).inDays + 1).clamp(1, totalDays);
      daysLeft = (totalDays - elapsedDays).clamp(0, totalDays);
      periodShort = 'YR';
      periodName = 'year';
      elapsedDayLabel = 'Day $elapsedDays';
    } else {
      totalDays = DateTime(current.year, current.month + 1, 0).day;
      elapsedDays = current.day.clamp(1, totalDays);
      daysLeft = (totalDays - current.day).clamp(0, totalDays);
      periodShort = 'MO';
      periodName = 'month';
      elapsedDayLabel = 'Day $elapsedDays';
    }

    final elapsedPct = (elapsedDays / totalDays).clamp(0.0, 1.0);
    final spentPctRaw = limitCents > 0
        ? spentCents / limitCents
        : (spentCents > 0 ? 1.0 : 0.0);
    final spentPctClamped = spentPctRaw.clamp(0.0, 1.0);
    final paceDeltaPct = spentPctRaw - elapsedPct;
    final remainingCents = limitCents - spentCents;
    final dailyAllowanceCents =
        (remainingCents > 0 && daysLeft > 0) ? (remainingCents / daysLeft).floor() : 0;
    final projectedCents =
        elapsedDays > 0 ? ((spentCents / elapsedDays) * totalDays).round() : spentCents;

    final BudgetStatus status;
    if (spentCents > limitCents && (limitCents > 0 || spentCents > 0)) {
      status = BudgetStatus.over;
    } else if (paceDeltaPct > 0.12 ||
        (spentPctRaw >= 0.85 && daysLeft > 0) ||
        (spentPctRaw >= 0.95 && limitCents > 0)) {
      status = BudgetStatus.atRisk;
    } else {
      status = BudgetStatus.onTrack;
    }

    return BudgetPaceMetrics(
      status: status,
      elapsedDays: elapsedDays,
      totalDays: totalDays,
      daysLeft: daysLeft,
      elapsedPct: elapsedPct,
      spentPctRaw: spentPctRaw,
      spentPctClamped: spentPctClamped,
      paceDeltaPct: paceDeltaPct,
      remainingCents: remainingCents,
      dailyAllowanceCents: dailyAllowanceCents,
      projectedCents: projectedCents,
      periodShort: periodShort,
      periodName: periodName,
      elapsedDayLabel: elapsedDayLabel,
    );
  }

  /// Resolves a readable category accent color even when a budget stores the
  /// stripped category name while custom categories include leading emojis.
  static Color resolveCategoryColor(String category) {
    final repo = VaultRepository.instance;
    final rawVal = repo.getCategoryColorValue(category);
    if (rawVal != VaultRepository.defaultCategoryColor) {
      return _ensureReadableIconColor(Color(rawVal));
    }
    final norm = VaultRepository.stripLeadingEmoji(category).toLowerCase();
    for (final entry in repo.expenseCategories) {
      if (VaultRepository.stripLeadingEmoji(entry).toLowerCase() == norm) {
        final matched = repo.getCategoryColorValue(entry);
        return _ensureReadableIconColor(Color(matched));
      }
    }
    return _ensureReadableIconColor(Color(rawVal));
  }

  static Color _ensureReadableIconColor(Color color) {
    // Velvet imperial maroon (#A81D37) is slightly dark for small glyph strokes on obsidian glass.
    if (color.toARGB32() == AppColors.coral.toARGB32()) {
      return AppColors.coralText;
    }
    return color;
  }

  static Widget buildSemanticBarFill(BudgetStatus status, double height) {
    switch (status) {
      case BudgetStatus.over:
        return Container(
          height: height,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFFCC2B49),
                AppColors.coral,
                Color(0xFF7D1328),
              ],
              stops: [0.0, 0.45, 1.0],
            ),
          ),
        );
      case BudgetStatus.atRisk:
        return Container(
          height: height,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFFFCD34D),
                AppColors.amber,
                Color(0xFFD97706),
              ],
              stops: [0.0, 0.45, 1.0],
            ),
          ),
        );
      case BudgetStatus.onTrack:
        return Container(
          height: height,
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
        );
    }
  }
}

/// Obsidian glass tube pacing bar with a crisp vertical white calendar-pace marker.
class BudgetGlassTubeBar extends StatelessWidget {
  final double progress;
  final double elapsedPct;
  final BudgetStatus status;
  final double tubeHeight;
  final double tickOverhang;

  const BudgetGlassTubeBar({
    super.key,
    required this.progress,
    required this.elapsedPct,
    required this.status,
    this.tubeHeight = 8.0,
    this.tickOverhang = 3.0,
  });

  @override
  Widget build(BuildContext context) {
    final totalHeight = tubeHeight + (tickOverhang * 2);
    final clampedProgress = progress.clamp(0.0, 1.0);
    final clampedElapsed = elapsedPct.clamp(0.02, 0.98);

    return SizedBox(
      height: totalHeight,
      width: double.infinity,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final trackWidth = constraints.maxWidth;
          final tickLeft = (trackWidth * clampedElapsed - 1.5)
              .clamp(0.0, math.max(0.0, trackWidth - 3.0))
              .toDouble();

          return Stack(
            alignment: Alignment.centerLeft,
            children: [
              // Outer glass tube casing
              Container(
                height: tubeHeight,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFF0B0E14),
                  borderRadius: BorderRadius.circular(100),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.13),
                    width: 0.85,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(100),
                  child: Stack(
                    children: [
                      if (clampedProgress > 0)
                        FractionallySizedBox(
                          widthFactor: clampedProgress,
                          child: BudgetPaceMetrics.buildSemanticBarFill(
                            status,
                            tubeHeight,
                          ),
                        ),
                      // Specular top gloss reflection
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: math.max(2.5, tubeHeight * 0.38),
                        child: IgnorePointer(
                          child: Container(
                            decoration: BoxDecoration(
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
                        height: 1.5,
                        child: IgnorePointer(
                          child: Container(
                            color: Colors.white.withValues(alpha: 0.05),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Real vertical white "TODAY" pace marker tick with dark casing halo
              Positioned(
                left: tickLeft,
                top: 0,
                bottom: 0,
                child: IgnorePointer(
                  child: Container(
                    width: 3.0,
                    decoration: BoxDecoration(
                      color: const Color(0xFF0B0E14).withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(2),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 0.6),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(2),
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

class BudgetCategoryItem extends StatelessWidget {
  final Budget budget;
  final VoidCallback onDelete;
  final VoidCallback? onTap;
  final DateTime? now;

  const BudgetCategoryItem({
    super.key,
    required this.budget,
    required this.onDelete,
    this.onTap,
    this.now,
  });

  @override
  Widget build(BuildContext context) {
    final metrics = BudgetPaceMetrics.fromBudget(budget, now: now);
    final catColor = BudgetPaceMetrics.resolveCategoryColor(budget.category);
    final catIcon = CategorySelectorBar.getCategoryIcon(budget.category);
    final hasCustomName = budget.name.trim().isNotEmpty &&
        budget.name.trim().toLowerCase() != budget.category.trim().toLowerCase();
    final title = hasCustomName ? budget.name.trim() : budget.category;
    final remainingColor = metrics.isOnTrack
        ? AppColors.textPrimary
        : metrics.statusTextColor;
    final pctUsedDisplay = (metrics.spentPctRaw * 100).round();

    final String paceSummary;
    if (metrics.isOver) {
      paceSummary =
          'Over by ${CurrencyFormatter.formatCents(-metrics.remainingCents)}';
    } else if (metrics.daysLeft == 0) {
      paceSummary = 'Last day of ${metrics.periodName}';
    } else {
      paceSummary =
          '${CurrencyFormatter.formatCents(metrics.dailyAllowanceCents)} / day left';
    }

    return RepaintBoundary(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Dismissible(
          key: Key(budget.id),
          direction: DismissDirection.endToStart,
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            decoration: BoxDecoration(
              color: AppColors.coral.withValues(alpha: 0.20),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.coralText.withValues(alpha: 0.36),
                width: 0.9,
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Delete',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.coralText,
                    letterSpacing: -0.1,
                  ),
                ),
                SizedBox(width: 6),
                Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.coralText,
                  size: 19,
                ),
              ],
            ),
          ),
          onDismissed: (_) => onDelete(),
          child: GlassCard(
            borderRadius: 20,
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 13),
            onTap: onTap == null
                ? null
                : () {
                    VaultHaptics.selection();
                    onTap!();
                  },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: Icon Squircle + Name/Period + Right Remaining / Spent
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: catColor.withValues(alpha: 0.13),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: catColor.withValues(alpha: 0.26),
                          width: 0.9,
                        ),
                      ),
                      child: Icon(catIcon, color: catColor, size: 19),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                    letterSpacing: -0.25,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5.5,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.06),
                                  borderRadius: BorderRadius.circular(5),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.11),
                                    width: 0.7,
                                  ),
                                ),
                                child: Text(
                                  metrics.periodShort,
                                  style: const TextStyle(
                                    fontSize: 9.0,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.6,
                                    color: AppColors.textSecondary,
                                    height: 1.0,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Container(
                                width: 5,
                                height: 5,
                                decoration: BoxDecoration(
                                  color: metrics.statusTextColor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  hasCustomName
                                      ? '${budget.category} · ${metrics.compactStatusLabel}'
                                      : metrics.compactStatusLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.0,
                                    fontWeight: FontWeight.w500,
                                    color: metrics.isOnTrack
                                        ? AppColors.textMuted
                                        : metrics.statusTextColor
                                            .withValues(alpha: 0.90),
                                    letterSpacing: -0.1,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${CurrencyFormatter.formatCents(metrics.remainingCents.abs())} ${metrics.remainingCents >= 0 ? 'left' : 'over'}',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                            color: remainingColor,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${CurrencyFormatter.formatCents(budget.spentCents)} / ${CurrencyFormatter.formatCents(budget.limitCents)}',
                          style: const TextStyle(
                            fontSize: 11.0,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 11),

                // Obsidian Glass Tube Bar with Period-Pace Tick
                BudgetGlassTubeBar(
                  progress: metrics.spentPctClamped,
                  elapsedPct: metrics.elapsedPct,
                  status: metrics.status,
                  tubeHeight: 8.0,
                  tickOverhang: 2.5,
                ),

                const SizedBox(height: 7),

                // Bottom micro-meta row
                Row(
                  children: [
                    Text(
                      '$pctUsedDisplay% used',
                      style: TextStyle(
                        fontSize: 11.0,
                        fontWeight: FontWeight.w600,
                        color: metrics.isOnTrack
                            ? AppColors.textMuted
                            : metrics.statusTextColor,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const Text(
                      '  ·  ',
                      style: TextStyle(
                        fontSize: 11.0,
                        color: AppColors.textMuted,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        paceSummary,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.0,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    if (onTap != null) ...[
                      const SizedBox(width: 6),
                      const Text(
                        'Edit',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(width: 1),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 13.5,
                        color: AppColors.textMuted,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
