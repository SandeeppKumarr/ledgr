import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../src/rust/api/expense.dart';
import 'account_card.dart';

class AccountsCarousel extends StatelessWidget {
  final List<Account> accounts;
  final VoidCallback onAddAccount;

  const AccountsCarousel({
    super.key,
    required this.accounts,
    required this.onAddAccount,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'ACCOUNTS & VAULTS',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                  color: AppColors.textSecondary,
                ),
              ),
              GestureDetector(
                onTap: onAddAccount,
                child: Row(
                  children: [
                    const Icon(Icons.add_rounded, size: 14, color: AppColors.cyan),
                    const SizedBox(width: 2),
                    Text(
                      '${accounts.length} linked',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.cyan,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 142,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            itemCount: accounts.length,
            itemBuilder: (context, index) {
              return AccountCard(account: accounts[index]);
            },
          ),
        ),
      ],
    );
  }
}
