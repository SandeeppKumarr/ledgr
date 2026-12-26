import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/vault_haptics.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../domain/models/models.dart';
import '../../transactions/widgets/category_selector_bar.dart';
import 'budget_category_item.dart';

/// Compact actionable intelligence strip below [MonthlyHealthCard]:
/// 1) Needs Attention — budgets that are over limit or pacing >12% hot.
/// 2) Unbudgeted Spending This Month — one-tap pills to create a limit.
///
/// Renders [SizedBox.shrink] when there are no alerts or unbudgeted categories.
class BudgetAlertsStrip extends StatelessWidget {
  final List<Budget> budgets;
  final List<UnbudgetedCategorySpend> unbudgetedSpends;
  final ValueChanged<Budget> onBudgetTap;
  final ValueChanged<String> onAddUnbudgetedTap;
  final DateTime? now;

  const BudgetAlertsStrip({
    super.key,
    required this.budgets,
    required this.unbudgetedSpends,
    required this.onBudgetTap,
    required this.onAddUnbudgetedTap,
    this.now,
  });

  @override
  Widget build(BuildContext context) {
    final alertEntries = <({Budget budget, BudgetPaceMetrics metrics})>[];
    for (final b in budgets) {
      final metrics = BudgetPaceMetrics.fromBudget(b, now: now);
      if (metrics.needsAttention) {
        alertEntries.add((budget: b, metrics: metrics));
      }
    }
    alertEntries.sort((a, b) {
      if (a.metrics.isOver != b.metrics.isOver) {
        return a.metrics.isOver ? -1 : 1;
      }
      return b.metrics.paceDeltaPct.compareTo(a.metrics.paceDeltaPct);
    });

    final hasAlerts = alertEntries.isNotEmpty;
    final hasUnbudgeted = unbudgetedSpends.isNotEmpty;

    if (!hasAlerts && !hasUnbudgeted) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasAlerts) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: alertEntries.first.metrics.isOver
                          ? AppColors.coralText
                          : AppColors.amber,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 7),
                  const Text(
                    'NEEDS ATTENTION',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.15,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.10),
                        width: 0.7,
                      ),
                    ),
                    child: Text(
                      '${alertEntries.length}',
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            if (alertEntries.length == 1)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _AlertCard(
                  budget: alertEntries.first.budget,
                  metrics: alertEntries.first.metrics,
                  fullWidth: true,
                  onTap: () => onBudgetTap(alertEntries.first.budget),
                ),
              )
            else
              SizedBox(
                height: 58,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: alertEntries.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final entry = alertEntries[index];
                    return _AlertCard(
                      budget: entry.budget,
                      metrics: entry.metrics,
                      fullWidth: false,
                      onTap: () => onBudgetTap(entry.budget),
                    );
                  },
                ),
              ),
          ],
          if (hasAlerts && hasUnbudgeted) const SizedBox(height: 14),
          if (hasUnbudgeted) ...[
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'UNBUDGETED THIS MONTH',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.15,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    'Tap to cap',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: unbudgetedSpends.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final item = unbudgetedSpends[index];
                  return _UnbudgetedPill(
                    item: item,
                    onTap: () => onAddUnbudgetedTap(item.category),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AlertCard extends StatelessWidget {
  final Budget budget;
  final BudgetPaceMetrics metrics;
  final bool fullWidth;
  final VoidCallback onTap;

  const _AlertCard({
    required this.budget,
    required this.metrics,
    required this.fullWidth,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = metrics.statusTextColor;
    final tint = metrics.statusAccentColor;
    final displayTitle =
        budget.name.trim().isNotEmpty ? budget.name.trim() : budget.category;
    final deltaPct = (metrics.paceDeltaPct * 100).round();
    final insight = metrics.isOver
        ? 'Over by ${CurrencyFormatter.formatCents(-metrics.remainingCents)}'
        : '+$deltaPct% ahead of pace';

    final cardContent = Container(
      width: fullWidth ? double.infinity : 212,
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: accent.withValues(alpha: 0.28),
          width: 0.9,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: tint.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: accent.withValues(alpha: 0.24),
                width: 0.7,
              ),
            ),
            child: Icon(
              metrics.isOver
                  ? Icons.error_outline_rounded
                  : Icons.trending_up_rounded,
              size: 16,
              color: accent,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.15,
                  ),
                ),
                const SizedBox(height: 1.5),
                Text(
                  insight,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.0,
                    fontWeight: FontWeight.w600,
                    color: accent,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          Icon(
            Icons.chevron_right_rounded,
            size: 16,
            color: accent.withValues(alpha: 0.75),
          ),
        ],
      ),
    );

    return GestureDetector(
      onTap: () {
        VaultHaptics.selection();
        onTap();
      },
      behavior: HitTestBehavior.opaque,
      child: cardContent,
    );
  }
}

class _UnbudgetedPill extends StatelessWidget {
  final UnbudgetedCategorySpend item;
  final VoidCallback onTap;

  const _UnbudgetedPill({
    required this.item,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final catColor = BudgetPaceMetrics.resolveCategoryColor(item.category);
    final catIcon = CategorySelectorBar.getCategoryIcon(item.category);

    return GestureDetector(
      onTap: () {
        VaultHaptics.selection();
        onTap();
      },
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 36,
        padding: const EdgeInsets.fromLTRB(10, 0, 7, 0),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.12),
            width: 0.9,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(catIcon, size: 13.5, color: catColor.withValues(alpha: 0.90)),
            const SizedBox(width: 6),
            Text(
              item.category,
              style: const TextStyle(
                fontSize: 12.0,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
                letterSpacing: -0.1,
              ),
            ),
            const Text(
              ' · ',
              style: TextStyle(
                fontSize: 12.0,
                color: AppColors.textMuted,
              ),
            ),
            Text(
              CurrencyFormatter.formatCents(item.spentCents),
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.16),
                  width: 0.7,
                ),
              ),
              child: const Text(
                '+ Limit',
                style: TextStyle(
                  fontSize: 10.0,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  height: 1.0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
