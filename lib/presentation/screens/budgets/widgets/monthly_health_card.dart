import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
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
    final progressPct =
        (totalSpent / (totalLimit == 0 ? 1 : totalLimit)).clamp(0.0, 1.0);
    final remaining = (totalLimit - totalSpent).clamp(0, totalLimit);
    final isOverBudget = totalSpent > totalLimit;
    final isNearLimit = !isOverBudget && progressPct > 0.85;

    final Color statusColor;
    final Color statusBgColor;
    final Color statusBorderColor;
    final String statusLabel;
    final Widget progressFill;

    if (isOverBudget) {
      statusColor = AppColors.coralText;
      statusBgColor = AppColors.coral.withOpacity(0.16);
      statusBorderColor = AppColors.coral.withOpacity(0.36);
      statusLabel = 'OVER LIMIT';
      progressFill = Container(
        height: 10,
        color: AppColors.coral,
      );
    } else if (isNearLimit) {
      statusColor = AppColors.amber;
      statusBgColor = AppColors.amber.withOpacity(0.14);
      statusBorderColor = AppColors.amber.withOpacity(0.34);
      statusLabel = 'NEAR LIMIT';
      progressFill = Container(
        height: 10,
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
    } else {
      statusColor = AppColors.emerald;
      statusBgColor = AppColors.emerald.withOpacity(0.14);
      statusBorderColor = AppColors.emerald.withOpacity(0.34);
      statusLabel = 'ON TRACK';
      progressFill = Container(
        height: 10,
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

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        borderRadius: 24,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'MONTHLY BUDGET',
                  style: TextStyle(
                    fontSize: 12.0,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                    color: AppColors.textSecondary,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8.5,
                    vertical: 3.5,
                  ),
                  decoration: BoxDecoration(
                    color: statusBgColor,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: statusBorderColor,
                      width: 0.8,
                    ),
                  ),
                  child: Text(
                    statusLabel,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  CurrencyFormatter.formatCents(totalSpent),
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.0,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    'of ${CurrencyFormatter.formatCents(totalLimit)}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // Inner frosted obsidian progress capsule (matches NetWorthCard's cash-flow panel)
            Container(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.04),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.white.withOpacity(0.08),
                  width: 1.0,
                ),
              ),
              child: Column(
                children: [
                  Container(
                    height: 10,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: const Color(0xFF0B0D13),
                      borderRadius: BorderRadius.circular(100),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.12),
                        width: 0.9,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(100),
                      child: Stack(
                        children: [
                          if (progressPct > 0)
                            FractionallySizedBox(
                              widthFactor: progressPct,
                              child: progressFill,
                            ),
                          Positioned(
                            top: 0,
                            left: 0,
                            right: 0,
                            height: 4,
                            child: IgnorePointer(
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.white.withOpacity(0.18),
                                      Colors.white.withOpacity(0.0),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 9),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${(progressPct * 100).toInt()}% spent',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: statusColor,
                        ),
                      ),
                      Text(
                        '${CurrencyFormatter.formatCents(remaining)} left',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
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
    );
  }
}
