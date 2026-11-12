import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../widgets/glass_card.dart';

class MonthlyHealthCard extends StatelessWidget {
  final int totalSpent;
  final int totalLimit;

  const MonthlyHealthCard({
    super.key,
    required this.totalSpent,
    required this.totalLimit,
  });

  @override
  Widget build(BuildContext context) {
    final progressPct = (totalSpent / (totalLimit == 0 ? 1 : totalLimit)).clamp(0.0, 1.0);
    final remaining = (totalLimit - totalSpent).clamp(0, totalLimit);
    final isOverBudget = totalSpent > totalLimit;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: GlassCard(
        padding: const EdgeInsets.all(22),
        borderRadius: 24,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'MONTHLY SPENDING HEALTH',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: AppColors.textSecondary,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: (isOverBudget ? AppColors.coral : AppColors.emerald).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: (isOverBudget ? AppColors.coral : AppColors.emerald).withOpacity(0.3),
                      width: 0.8,
                    ),
                  ),
                  child: Text(
                    isOverBudget ? 'OVER LIMIT' : 'ON TRACK',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: isOverBudget ? AppColors.coral : AppColors.emerald,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  CurrencyFormatter.formatCents(totalSpent),
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    'of ${CurrencyFormatter.formatCents(totalLimit)}',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Stack(
                children: [
                  Container(
                    height: 8,
                    color: Colors.white.withOpacity(0.08),
                  ),
                  FractionallySizedBox(
                    widthFactor: progressPct,
                    child: Container(
                      height: 8,
                      decoration: BoxDecoration(
                        gradient: progressPct > 0.85
                            ? AppGradients.coralGlow
                            : AppGradients.cyanGlow,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.cyan.withOpacity(0.5),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${(progressPct * 100).toInt()}% consumed',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.cyan,
                  ),
                ),
                Text(
                  '${CurrencyFormatter.formatCents(remaining)} left',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
