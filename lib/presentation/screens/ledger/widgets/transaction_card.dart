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
          color: const Color(0x22EF4444),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color(0x55EF4444),
            width: 1.0,
          ),
        ),
        child: const Icon(
          Icons.delete_outline_rounded,
          color: Color(0xFFF87171),
          size: 22,
        ),
      ),
      onDismissed: (_) => onDelete(),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: GlassCard(
          padding: const EdgeInsets.all(14),
          borderRadius: 20,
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
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Text(
                          transaction.category,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                            color: AppColors.textMuted,
                            letterSpacing: -0.1,
                          ),
                        ),
                        if (transaction.notes.isNotEmpty) ...[
                          const Text(
                            '  •  ',
                            style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                          ),
                          Expanded(
                            child: Text(
                              transaction.notes,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textMuted,
                                letterSpacing: -0.1,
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
                  fontSize: 15.5,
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
        color = const Color(0xFF93C5FD);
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
        color = AppColors.textSecondary;
        break;
    }
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: color.withOpacity(0.16),
        shape: BoxShape.circle,
        border: Border.all(
          color: color.withOpacity(0.28),
          width: 0.8,
        ),
      ),
      child: Icon(icon, color: color, size: 20),
    );
  }
}
