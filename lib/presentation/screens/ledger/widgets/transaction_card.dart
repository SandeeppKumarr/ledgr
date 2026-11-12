import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../domain/models/models.dart';
import '../../../widgets/glass_card.dart';

class TransactionCard extends StatelessWidget {
  final Transaction transaction;
  final VoidCallback onDelete;

  const TransactionCard({
    super.key,
    required this.transaction,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isIncome = transaction.txType == 'INCOME';

    return Dismissible(
      key: Key(transaction.id),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 10),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppColors.coral.withOpacity(0.25),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: AppColors.coral.withOpacity(0.4),
            width: 1,
          ),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: AppColors.coral, size: 24),
      ),
      onDismissed: (_) => onDelete(),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: GlassCard(
          padding: const EdgeInsets.all(14),
          borderRadius: 18,
          child: Row(
            children: [
              _buildCategoryIcon(transaction.category),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      transaction.payee,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text(
                          transaction.category,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textMuted,
                          ),
                        ),
                        if (transaction.notes.isNotEmpty) ...[
                          const Text(' • ', style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
                          Expanded(
                            child: Text(
                              transaction.notes,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              Text(
                '${isIncome ? '+' : '-'}${CurrencyFormatter.formatCents(transaction.amountCents)}',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                  color: isIncome ? AppColors.emerald : AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryIcon(String category) {
    IconData icon;
    Color color;
    switch (category.toLowerCase()) {
      case 'income':
      case 'salary':
        icon = Icons.arrow_downward_rounded;
        color = AppColors.emerald;
        break;
      case 'dining':
      case 'food':
        icon = Icons.restaurant_rounded;
        color = AppColors.amber;
        break;
      case 'groceries':
        icon = Icons.shopping_basket_rounded;
        color = AppColors.cyan;
        break;
      case 'housing':
      case 'rent':
        icon = Icons.home_rounded;
        color = AppColors.purple;
        break;
      case 'tech':
      case 'shopping':
        icon = Icons.shopping_bag_rounded;
        color = AppColors.coral;
        break;
      default:
        icon = Icons.receipt_rounded;
        color = AppColors.cyanDark;
        break;
    }
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: color.withOpacity(0.25),
          width: 1,
        ),
      ),
      child: Icon(icon, color: color, size: 20),
    );
  }
}
