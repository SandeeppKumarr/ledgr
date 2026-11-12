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
  final Function(int) onNavigateTab;

  const OverviewScreen({
    super.key,
    required this.vaultState,
    required this.onLogEntryPressed,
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
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              const SliverToBoxAdapter(child: AppHeader()),
              const SliverToBoxAdapter(child: SizedBox(height: 12)),
              SliverToBoxAdapter(
                child: NetWorthCard(
                  totalNetBalanceCents: totalBalance,
                  monthlyIncomeCents: income,
                  monthlyExpensesCents: expenses,
                  savingsRatePct: savingsPct,
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 22)),
              SliverToBoxAdapter(
                child: QuickActionsRow(
                  onLogEntry: onLogEntryPressed,
                  onTransfer: onLogEntryPressed,
                  onBudgets: () => onNavigateTab(2),
                  onAnalytics: () => onNavigateTab(3),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 28)),
              SliverToBoxAdapter(
                child: AccountsCarousel(
                  accounts: accounts,
                  onAddAccount: onLogEntryPressed,
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 28)),
              SliverToBoxAdapter(
                child: RecentActivitySection(
                  transactions: transactions,
                  onViewAll: () => onNavigateTab(1),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 110)),
            ],
          ),
        ),
      ],
    );
  }
}
