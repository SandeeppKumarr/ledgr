import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../domain/models/models.dart';
import '../../../widgets/glass_card.dart';

class AccountCard extends StatelessWidget {
  final Account account;
  final VoidCallback? onTap;

  const AccountCard({
    super.key,
    required this.account,
    this.onTap,
  });

  static Color getColorForType(String type) {
    switch (type.toUpperCase()) {
      case 'BANK':
        return AppColors.cyan;
      case 'CREDIT':
        return AppColors.coral;
      case 'HIGH_YIELD':
      case 'SAVINGS':
        return AppColors.emerald;
      case 'CASH':
        return AppColors.amber;
      case 'INVESTMENT':
        return AppColors.purple;
      default:
        return AppColors.cyan;
    }
  }

  static IconData getIconForType(String type) {
    switch (type.toUpperCase()) {
      case 'BANK':
        return Icons.account_balance_rounded;
      case 'CREDIT':
        return Icons.credit_card_rounded;
      case 'HIGH_YIELD':
      case 'SAVINGS':
        return Icons.savings_rounded;
      case 'CASH':
        return Icons.account_balance_wallet_rounded;
      case 'INVESTMENT':
        return Icons.trending_up_rounded;
      default:
        return Icons.account_balance_rounded;
    }
  }

  static String formatTypeLabel(String type) {
    switch (type.toUpperCase()) {
      case 'BANK':
        return 'CHECKING';
      case 'CREDIT':
        return 'CREDIT';
      case 'HIGH_YIELD':
      case 'SAVINGS':
        return 'SAVINGS';
      case 'CASH':
        return 'CASH';
      case 'INVESTMENT':
        return 'INVEST';
      default:
        return type.toUpperCase();
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = getColorForType(account.accountType);
    final icon = getIconForType(account.accountType);
    final label = formatTypeLabel(account.accountType);

    return Container(
      width: 220,
      margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        borderRadius: 20,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 18),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: color.withOpacity(0.24),
                      width: 0.8,
                    ),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  account.name,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  CurrencyFormatter.formatCents(account.balanceCents),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    color: AppColors.textPrimary,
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
