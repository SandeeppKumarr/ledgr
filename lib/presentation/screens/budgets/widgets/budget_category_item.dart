import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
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
    final catPct =
        (budget.spentCents / (budget.limitCents == 0 ? 1 : budget.limitCents))
            .clamp(0.0, 1.0);
    final isOverLimit = budget.spentCents > budget.limitCents;
    final isNearLimit = !isOverLimit && catPct > 0.8;
    final remaining = budget.limitCents - budget.spentCents;

    final Color statusTextColor;
    final Widget barFill;

    if (isOverLimit) {
      statusTextColor = AppColors.coralText;
      barFill = Container(
        height: 7,
        color: AppColors.coral,
      );
    } else if (isNearLimit) {
      statusTextColor = AppColors.amber;
      barFill = Container(
        height: 7,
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
      statusTextColor = AppColors.emerald;
      barFill = Container(
        height: 7,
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
      padding: const EdgeInsets.only(bottom: 12),
      child: Dismissible(
        key: Key(budget.id),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 20),
          decoration: BoxDecoration(
            color: const Color(0x22EF4444),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: const Color(0x55EF4444),
              width: 0.9,
            ),
          ),
          child: const Icon(
            Icons.delete_rounded,
            color: Color(0xFFF87171),
            size: 20,
          ),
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
                  Expanded(
                    child: Text(
                      budget.name.isNotEmpty
                          ? '${budget.name} (${budget.category})'
                          : budget.category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${CurrencyFormatter.formatCents(budget.spentCents)} / ${CurrencyFormatter.formatCents(budget.limitCents)}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: (isOverLimit || isNearLimit)
                          ? statusTextColor
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 11),
              Container(
                height: 7,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFF0B0D13),
                  borderRadius: BorderRadius.circular(100),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.10),
                    width: 0.8,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(100),
                  child: Stack(
                    children: [
                      if (catPct > 0)
                        FractionallySizedBox(
                          widthFactor: catPct,
                          child: barFill,
                        ),
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: 3,
                        child: IgnorePointer(
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.white.withOpacity(0.16),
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
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${(catPct * 100).toInt()}% spent',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: (isOverLimit || isNearLimit)
                          ? statusTextColor
                          : AppColors.textMuted,
                    ),
                  ),
                  Text(
                    '${CurrencyFormatter.formatCents(remaining.abs())} ${remaining >= 0 ? 'left' : 'over'}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: statusTextColor,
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
