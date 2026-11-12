import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../state/vault_state.dart';
import '../../widgets/ambient_glow_orbs.dart';
import 'widgets/filter_chips_row.dart';
import 'widgets/search_filter_bar.dart';
import 'widgets/transaction_card.dart';

class LedgerScreen extends StatelessWidget {
  final VaultState vaultState;
  final VoidCallback onLogEntryPressed;

  const LedgerScreen({
    super.key,
    required this.vaultState,
    required this.onLogEntryPressed,
  });

  @override
  Widget build(BuildContext context) {
    final summary = vaultState.summary;
    final allTransactions = summary?.recentTransactions ?? [];
    
    final filtered = allTransactions.where((tx) {
      if (vaultState.selectedFilter == 'Expenses' && tx.txType != 'EXPENSE') return false;
      if (vaultState.selectedFilter == 'Income' && tx.txType != 'INCOME') return false;
      if (vaultState.selectedFilter == 'Transfers' && tx.txType != 'TRANSFER') return false;
      if (vaultState.searchQuery.isNotEmpty) {
        final q = vaultState.searchQuery.toLowerCase();
        return tx.payee.toLowerCase().contains(q) ||
            tx.category.toLowerCase().contains(q) ||
            tx.notes.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    return Stack(
      children: [
        const AmbientGlowOrbs(
          primaryColor: AppColors.cyan,
          secondaryColor: AppColors.purpleDeep,
        ),
        SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Transaction Ledger',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline_rounded, color: AppColors.cyan, size: 28),
                      onPressed: onLogEntryPressed,
                    ),
                  ],
                ),
              ),

              // Search Filter Bar
              SearchFilterBar(onChanged: vaultState.setSearchQuery),

              // Horizontal Filter Chips
              FilterChipsRow(
                selectedFilter: vaultState.selectedFilter,
                onFilterSelected: vaultState.setFilter,
              ),

              // Transaction List
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          'No transactions found',
                          style: TextStyle(color: AppColors.textMuted, fontSize: 14),
                        ),
                      )
                    : ListView.builder(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final tx = filtered[index];
                          return TransactionCard(
                            transaction: tx,
                            onDelete: () => vaultState.deleteTx(tx.id),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ],
    );
  }
}
