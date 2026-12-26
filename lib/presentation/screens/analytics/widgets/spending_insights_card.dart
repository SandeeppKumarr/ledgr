import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/vault_haptics.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../domain/models/models.dart';
import '../../../widgets/glass_card.dart';
import '../../transactions/widgets/category_selector_bar.dart';

class SpendingInsightsCard extends StatelessWidget {
  final AnalyticsSummary? summary;
  final String periodLabel;
  final ValueChanged<Transaction>? onTapLargestExpense;

  static final DateFormat _dateFormat = DateFormat('MMM d, y');

  const SpendingInsightsCard({
    super.key,
    required this.summary,
    required this.periodLabel,
    this.onTapLargestExpense,
  });

  String _cleanCategory(String raw) {
    final stripped = CategorySelectorBar.stripLeadingEmoji(raw).trim();
    return stripped.isNotEmpty ? stripped : raw;
  }

  @override
  Widget build(BuildContext context) {
    final data = summary;
    final rows = <_InsightEntry>[];

    if (data != null && data.totalExpensesCents > 0) {
      // 1. Daily Burn Rate
      rows.add(
        _InsightEntry(
          icon: Icons.local_fire_department_outlined,
          iconColor: AppColors.amber,
          title: 'Daily burn rate',
          subtitle: 'Average spend across $periodLabel window',
          value: '${CurrencyFormatter.formatCents(data.avgDailySpendCents)}/day',
          valueColor: AppColors.textPrimary,
        ),
      );
    }

    if (data != null && data.categoryBreakdown.isNotEmpty) {
      // 2. Top Category Concentration
      final top = data.categoryBreakdown.first;
      final cleanName = _cleanCategory(top.category);
      rows.add(
        _InsightEntry(
          icon: Icons.donut_small_outlined,
          iconColor: const Color(0xFF5FA8D3),
          title: 'Top category',
          subtitle:
              '$cleanName represents ${top.percentage.round()}% of spending',
          value: CurrencyFormatter.formatCents(top.totalCents),
          valueColor: AppColors.textPrimary,
        ),
      );
    }

    final largest = data?.largestExpense;
    if (largest != null) {
      // 3. Largest Single Expense
      final payee = largest.payee.trim().isNotEmpty
          ? largest.payee.trim()
          : _cleanCategory(largest.category);
      final dateStr = _dateFormat.format(
        DateTime.fromMillisecondsSinceEpoch(largest.timestampMs),
      );
      rows.add(
        _InsightEntry(
          icon: Icons.north_east_rounded,
          iconColor: AppColors.coralText,
          title: 'Largest expense',
          subtitle: '$payee · $dateStr',
          value: CurrencyFormatter.formatCents(largest.amountCents),
          valueColor: AppColors.coralText,
          onTap: onTapLargestExpense != null
              ? () {
                  VaultHaptics.light();
                  onTapLargestExpense!(largest);
                }
              : null,
        ),
      );
    }

    if (data != null && data.monthlyCashflow.length >= 2) {
      // 4. Savings Momentum (latest month vs prior month net cashflow)
      final latest = data.monthlyCashflow.last;
      final prior = data.monthlyCashflow[data.monthlyCashflow.length - 2];
      final delta = latest.netCents - prior.netCents;
      final isUp = delta > 0;
      final isDown = delta < 0;

      rows.add(
        _InsightEntry(
          icon: isDown
              ? Icons.trending_down_rounded
              : Icons.trending_up_rounded,
          iconColor: isUp
              ? AppColors.emerald
              : (isDown ? AppColors.coralText : AppColors.textSecondary),
          title: 'Savings momentum',
          subtitle: isUp
              ? '${latest.monthName} net improved vs ${prior.monthName}'
              : (isDown
                  ? '${latest.monthName} net dipped vs ${prior.monthName}'
                  : '${latest.monthName} net held flat vs ${prior.monthName}'),
          value: delta == 0
              ? 'Flat'
              : CurrencyFormatter.formatCents(delta, showSign: true),
          valueColor: isUp
              ? AppColors.emerald
              : (isDown ? AppColors.coralText : AppColors.textSecondary),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GlassCard(
        padding: const EdgeInsets.all(20),
        borderRadius: 24,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'SPENDING INSIGHTS',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            if (rows.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.05),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.10),
                            width: 1,
                          ),
                        ),
                        child: Icon(
                          Icons.insights_rounded,
                          size: 20,
                          color: Colors.white.withValues(alpha: 0.45),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Log entries to see spending insights',
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.045),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.09),
                    width: 0.9,
                  ),
                ),
                child: Column(
                  children: [
                    for (int i = 0; i < rows.length; i++) ...[
                      _buildInsightRow(rows[i]),
                      if (i < rows.length - 1)
                        Divider(
                          height: 1,
                          thickness: 0.6,
                          color: Colors.white.withValues(alpha: 0.06),
                          indent: 50,
                          endIndent: 6,
                        ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildInsightRow(_InsightEntry entry) {
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 11),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: entry.iconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: entry.iconColor.withValues(alpha: 0.24),
                width: 0.85,
              ),
            ),
            child: Icon(entry.icon, size: 17, color: entry.iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  entry.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.15,
                  ),
                ),
                const SizedBox(height: 1.5),
                Text(
                  entry.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.2,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            entry.value,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: entry.valueColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (entry.onTap != null) ...[
            const SizedBox(width: 3),
            Icon(
              Icons.chevron_right_rounded,
              size: 16,
              color: Colors.white.withValues(alpha: 0.28),
            ),
          ],
        ],
      ),
    );

    if (entry.onTap == null) return content;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        splashColor: Colors.white.withValues(alpha: 0.06),
        highlightColor: Colors.white.withValues(alpha: 0.04),
        onTap: entry.onTap,
        child: content,
      ),
    );
  }
}

class _InsightEntry {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String value;
  final Color valueColor;
  final VoidCallback? onTap;

  const _InsightEntry({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.valueColor,
    this.onTap,
  });
}
