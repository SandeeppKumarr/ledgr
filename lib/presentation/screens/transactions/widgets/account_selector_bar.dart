import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../domain/models/models.dart';

class AccountSelectorBar extends StatelessWidget {
  final List<Account> accounts;
  final String selectedAccountId;
  final ValueChanged<String> onAccountSelected;
  final Map<String, int> accountBalances;
  final Color accentColor;

  const AccountSelectorBar({
    super.key,
    required this.accounts,
    required this.selectedAccountId,
    required this.onAccountSelected,
    this.accountBalances = const {},
    this.accentColor = Colors.white,
  });

  static IconData _getAccountIcon(String type) {
    switch (type.toUpperCase()) {
      case 'BANK':
      case 'CHECKING':
        return Icons.account_balance_rounded;
      case 'HIGH_YIELD':
      case 'SAVINGS':
        return Icons.savings_rounded;
      case 'CREDIT':
        return Icons.credit_card_rounded;
      case 'CASH':
        return Icons.account_balance_wallet_rounded;
      case 'INVESTMENT':
        return Icons.trending_up_rounded;
      default:
        return Icons.account_balance_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (accounts.isEmpty) {
      return Container(
        height: 48,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withOpacity(0.12)),
        ),
        child: Text(
          'No accounts found in vault',
          style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12),
        ),
      );
    }

    return SizedBox(
      height: 52,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: accounts.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final acc = accounts[index];
          final isSelected = acc.id == selectedAccountId;
          final accColor = Color(acc.colorValue);

          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              onAccountSelected(acc.id);
            },
            behavior: HitTestBehavior.opaque,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white.withOpacity(0.18)
                    : Colors.white.withOpacity(0.07),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isSelected
                      ? Colors.white.withOpacity(0.70)
                      : Colors.white.withOpacity(0.12),
                  width: isSelected ? 1.2 : 0.8,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: Colors.white.withOpacity(0.22),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: accColor.withOpacity(isSelected ? 0.22 : 0.14),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: accColor.withOpacity(0.30),
                        width: 0.8,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      _getAccountIcon(acc.accountType),
                      size: 17,
                      color: accColor,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        acc.name,
                        style: TextStyle(
                          color: Colors.white.withOpacity(isSelected ? 1.0 : 0.85),
                          fontSize: 12.5,
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                          fontFamily: 'PlusJakartaSans',
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        CurrencyFormatter.formatCents(accountBalances[acc.id] ?? acc.openingBalanceCents),
                        style: TextStyle(
                          color: (accountBalances[acc.id] ?? acc.openingBalanceCents) < 0
                              ? AppColors.coralText
                              : Colors.white.withOpacity(isSelected ? 0.80 : 0.55),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'PlusJakartaSans',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
