import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../domain/models/models.dart';
import '../../../widgets/glass_card.dart';

class RecentActivitySection extends StatelessWidget {
  final List<Transaction> transactions;
  final List<Account> accounts;
  final VoidCallback onViewAll;

  const RecentActivitySection({
    super.key,
    required this.transactions,
    this.accounts = const [],
    required this.onViewAll,
  });

  Account? _findAccount(String accountId) {
    try {
      return accounts.firstWhere((a) => a.id == accountId);
    } catch (_) {
      return null;
    }
  }

  String _formatDate(int timestampMs) {
    if (timestampMs <= 0) return 'Recent';
    final date = DateTime.fromMillisecondsSinceEpoch(timestampMs);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final txDate = DateTime(date.year, date.month, date.day);

    final diffDays = today.difference(txDate).inDays;

    final hour = date.hour == 0 ? 12 : (date.hour > 12 ? date.hour - 12 : date.hour);
    final minute = date.minute.toString().padLeft(2, '0');
    final ampm = date.hour >= 12 ? 'PM' : 'AM';
    final timeStr = '$hour:$minute $ampm';

    if (diffDays == 0) {
      return 'Today, $timeStr';
    } else if (diffDays == 1) {
      return 'Yesterday';
    } else if (diffDays < 7 && diffDays > 0) {
      const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      return weekdays[date.weekday - 1];
    } else {
      const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${months[date.month - 1]} ${date.day}';
    }
  }

  Widget _buildCategoryIcon(String category, String txType) {
    IconData icon;
    Color iconColor;
    Color bgColor;

    final cat = category.toLowerCase();
    if (txType == 'INCOME' || cat.contains('income') || cat.contains('salary') || cat.contains('client')) {
      icon = Icons.payments_rounded;
      iconColor = const Color(0xFF10B981);
      bgColor = const Color(0x2810B981);
    } else if (cat.contains('dining') || cat.contains('coffee') || cat.contains('food') || cat.contains('restaurant')) {
      icon = Icons.coffee_rounded;
      iconColor = const Color(0xFFC084FC);
      bgColor = const Color(0x28A855F7);
    } else if (cat.contains('hardware') || cat.contains('tech') || cat.contains('apple') || cat.contains('device')) {
      icon = Icons.devices_rounded;
      iconColor = const Color(0xFFE2E8F0);
      bgColor = const Color(0xFF232A36);
    } else if (cat.contains('groceries') || cat.contains('market')) {
      icon = Icons.shopping_basket_rounded;
      iconColor = const Color(0xFF38BDF8);
      bgColor = const Color(0x2838BDF8);
    } else if (cat.contains('travel') || cat.contains('uber') || cat.contains('transport')) {
      icon = Icons.directions_car_rounded;
      iconColor = const Color(0xFFFB923C);
      bgColor = const Color(0x28FB923C);
    } else if (cat.contains('housing') || cat.contains('rent')) {
      icon = Icons.home_rounded;
      iconColor = const Color(0xFF818CF8);
      bgColor = const Color(0x28818CF8);
    } else if (cat.contains('shopping')) {
      icon = Icons.shopping_bag_rounded;
      iconColor = const Color(0xFFF472B6);
      bgColor = const Color(0x28F472B6);
    } else {
      icon = Icons.receipt_long_rounded;
      iconColor = const Color(0xFF94A3B8);
      bgColor = const Color(0xFF1E2530);
    }

    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: bgColor,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: iconColor, size: 21),
    );
  }

  Widget _buildTransactionRow(Transaction tx) {
    final isIncome = tx.txType == 'INCOME';
    final account = _findAccount(tx.accountId);

    final accountName = account?.name ?? 'Account';
    final categoryDisplay = tx.category.isNotEmpty ? tx.category : 'General';
    final subtitleText = '$accountName  •  $categoryDisplay';

    final isPrivate = CurrencyFormatter.isPrivacyMode;
    final formattedAmount = CurrencyFormatter.formatCents(tx.amountCents);
    final amountText = isPrivate
        ? '\$••••••'
        : (isIncome ? '+$formattedAmount' : '-$formattedAmount');
    final amountColor = isIncome ? const Color(0xFF10B981) : AppColors.textPrimary;

    final dateText = _formatDate(tx.timestampMs);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          _buildCategoryIcon(tx.category, tx.txType),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  tx.payee,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.3,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  subtitleText,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: AppColors.textMuted,
                    letterSpacing: -0.1,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                amountText,
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: amountColor,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                dateText,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w400,
                  color: AppColors.textMuted,
                  letterSpacing: -0.1,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayItems = transactions.take(4).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'RECENT ACTIVITY',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                  color: AppColors.textSecondary,
                ),
              ),
              GestureDetector(
                onTap: onViewAll,
                child: const Text(
                  'View All',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.cyan,
                  ),
                ),
              ),
            ],
          ),
        ),
        // Arrow 4: Exactly 16px from RECENT ACTIVITY header to Transaction Card top
        const SizedBox(height: 16),
        if (transactions.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Center(
              child: Text(
                'No transactions logged yet',
                style: TextStyle(color: AppColors.textMuted, fontSize: 13),
              ),
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: GlassCard(
              borderRadius: 24,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Column(
                children: [
                  for (int i = 0; i < displayItems.length; i++) ...[
                    _buildTransactionRow(displayItems[i]),
                    if (i < displayItems.length - 1)
                      Divider(
                        height: 1,
                        thickness: 0.6,
                        color: Colors.white.withOpacity(0.06),
                        indent: 58,
                      ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}
