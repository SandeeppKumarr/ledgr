import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../domain/models/models.dart';
import '../../../widgets/glass_card.dart';

class BudgetCategoryItem extends StatelessWidget {
  final Budget budget;
  final VoidCallback onDelete;

  const BudgetCategoryItem({
    super.key,
    required this.budget,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final catPct = (budget.spentCents / (budget.limitCents == 0 ? 1 : budget.limitCents)).clamp(0.0, 1.0);
    final isNearLimit = catPct > 0.8;
    final remaining = budget.limitCents - budget.spentCents;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Dismissible(
        key: Key(budget.id),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 20),
          decoration: BoxDecoration(
            color: AppColors.coral.withOpacity(0.25),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Icon(Icons.delete_outline_rounded, color: AppColors.coral),
        ),
        onDismissed: (_) => onDelete(),
        child: GlassCard(
          padding: const EdgeInsets.all(16),
          borderRadius: 20,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    budget.name.isNotEmpty
                        ? '${budget.name} (${budget.category})'
                        : budget.category,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    '${CurrencyFormatter.formatCents(budget.spentCents)} / ${CurrencyFormatter.formatCents(budget.limitCents)}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isNearLimit ? AppColors.coral : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Stack(
                  children: [
                    Container(
                      height: 6,
                      color: Colors.white.withOpacity(0.08),
                    ),
                    FractionallySizedBox(
                      widthFactor: catPct,
                      child: Container(
                        height: 6,
                        decoration: BoxDecoration(
                          gradient: isNearLimit
                              ? AppGradients.coralGlow
                              : AppGradients.emeraldGlow,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${(catPct * 100).toInt()}% spent',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: isNearLimit ? AppColors.coral : AppColors.textMuted,
                    ),
                  ),
                  Text(
                    '${CurrencyFormatter.formatCents(remaining.abs())} ${remaining >= 0 ? 'left' : 'over'}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isNearLimit ? AppColors.coral : AppColors.emerald,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
