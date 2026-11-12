import 'package:flutter/material.dart';
import '../../../state/vault_state.dart';
import '../../widgets/ambient_glow_orbs.dart';
import 'widgets/accounts_carousel.dart';
import 'widgets/app_header.dart';
import 'widgets/net_worth_card.dart';
import 'widgets/quick_actions_row.dart';
import 'widgets/recent_activity_section.dart';

class OverviewScreen extends StatelessWidget {
  final VaultState vaultState;
  final VoidCallback onLogEntryPressed;
  final VoidCallback onAddAccountPressed;
  final Function(int) onNavigateTab;

  const OverviewScreen({
    super.key,
    required this.vaultState,
    required this.onLogEntryPressed,
    required this.onAddAccountPressed,
    required this.onNavigateTab,
  });

  @override
  Widget build(BuildContext context) {
    final summary = vaultState.summary;
    final totalBalance = summary?.totalNetBalanceCents ?? 0;
    final income = summary?.monthlyIncomeCents ?? 0;
    final expenses = summary?.monthlyExpensesCents ?? 0;
    final savingsPct = summary?.savingsRatePct ?? 0;
    final accounts = summary?.accounts ?? [];
    final transactions = summary?.recentTransactions ?? [];

    return Stack(
      children: [
        const AmbientGlowOrbs(),
        SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Fixed Top Section
              const AppHeader(),
              const SizedBox(height: 4),
              NetWorthCard(
                totalNetBalanceCents: totalBalance,
                monthlyIncomeCents: income,
                monthlyExpensesCents: expenses,
                savingsRatePct: savingsPct,
              ),
              const SizedBox(height: 12),
              QuickActionsRow(
                onLogEntry: onLogEntryPressed,
                onTransfer: onLogEntryPressed,
                onAnalytics: () => onNavigateTab(2),
                onBudgets: () => onNavigateTab(3),
              ),
              const SizedBox(height: 14),

              // Scrollable Section: Accounts & Everything Below
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AccountsCarousel(
                        accounts: accounts,
                        onAddAccount: onAddAccountPressed,
                      ),
                      const SizedBox(height: 24),
                      RecentActivitySection(
                        transactions: transactions,
                        accounts: accounts,
                        onViewAll: () => onNavigateTab(1),
                      ),
                      const SizedBox(height: 110),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
