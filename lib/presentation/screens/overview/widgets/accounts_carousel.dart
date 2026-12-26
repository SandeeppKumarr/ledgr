import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/vault_haptics.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../domain/models/models.dart';
import '../../../../state/vault_state.dart';
import '../../../widgets/glass_card.dart';
import '../manage_accounts_screen.dart';
import 'account_card.dart';

class AccountsCarousel extends StatelessWidget {
  final List<Account> accounts;
  final VaultState vaultState;
  final VoidCallback onAddAccount;
  final Function(Account)? onEditAccount;
  final Function(Account)? onDeleteAccount;

  const AccountsCarousel({
    super.key,
    required this.accounts,
    required this.vaultState,
    required this.onAddAccount,
    this.onEditAccount,
    this.onDeleteAccount,
  });

  Widget _buildAddAccountCard(BuildContext context) {
    return Container(
      width: 130,
      margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: GlassCard(
        borderRadius: 20,
        backgroundColor: AppColors.glassCard,
        borderGradient: AppGradients.specularBorder,
        onTap: () {
          VaultHaptics.light();
          onAddAccount();
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.08),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withOpacity(0.18),
                  width: 0.9,
                ),
              ),
              child: const Icon(Icons.add_rounded, color: AppColors.textPrimary, size: 22),
            ),
            const SizedBox(height: 8),
            Text(
              'Add Account',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.white.withOpacity(0.85),
                letterSpacing: -0.1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header Row
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Text(
                'ACCOUNTS',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  color: AppColors.textSecondary,
                ),
              ),
              GestureDetector(
                onTap: () {
                  VaultHaptics.selection();
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ManageAccountsScreen(vaultState: vaultState),
                    ),
                  );
                },
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Icon(
                    Icons.edit_rounded,
                    size: 16,
                    color: Colors.white.withOpacity(0.75),
                  ),
                ),
              ),
            ],
          ),
        ),
        // Arrow 2: Exactly 16px from ACCOUNTS header to card top (12 + 4 card top margin = 16)
        const SizedBox(height: 12),
        SizedBox(
          height: 142,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            itemCount: accounts.length + 1,
            itemBuilder: (context, index) {
              if (index < accounts.length) {
                return RepaintBoundary(
                  child: AccountCard(
                    account: accounts[index],
                    vaultState: vaultState,
                    onEdit: () => onEditAccount?.call(accounts[index]),
                    onDelete: () => onDeleteAccount?.call(accounts[index]),
                  ),
                );
              }
              return RepaintBoundary(child: _buildAddAccountCard(context));
            },
          ),
        ),
      ],
    );
  }
}
