import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../domain/models/models.dart';
import '../../../state/vault_state.dart';
import '../../widgets/ambient_glow_orbs.dart';
import '../../widgets/glass_card.dart';
import '../overview/widgets/app_header.dart';
import '../overview/widgets/recent_activity_section.dart';
import 'widgets/filter_chips_row.dart';
import 'widgets/search_filter_bar.dart';

class LedgerScreen extends StatefulWidget {
  final VaultState vaultState;
  final VoidCallback onLogEntryPressed;
  final Function(Transaction)? onEditTransactionPressed;
  final Function(Transaction)? onDeleteTransactionPressed;

  const LedgerScreen({
    super.key,
    required this.vaultState,
    required this.onLogEntryPressed,
    this.onEditTransactionPressed,
    this.onDeleteTransactionPressed,
  });

  @override
  State<LedgerScreen> createState() => _LedgerScreenState();
}

class _LedgerScreenState extends State<LedgerScreen> {
  final ValueNotifier<String?> _openTileIdNotifier = ValueNotifier<String?>(null);

  @override
  void dispose() {
    _openTileIdNotifier.dispose();
    super.dispose();
  }

  Account? _findAccount(List<Account> accounts, String? accountId) {
    if (accountId == null || accountId.isEmpty) return null;
    try {
      return accounts.firstWhere((a) => a.id == accountId);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final summary = widget.vaultState.summary;
    final allTransactions = summary?.recentTransactions ?? [];
    final allAccounts = summary?.allAccounts ?? [];

    final filtered = allTransactions.where((tx) {
      if (widget.vaultState.selectedFilter == 'Expenses' && tx.txType != 'EXPENSE') return false;
      if (widget.vaultState.selectedFilter == 'Income' && tx.txType != 'INCOME') return false;
      if (widget.vaultState.selectedFilter == 'Transfers' && tx.txType != 'TRANSFER') return false;
      if (widget.vaultState.searchQuery.isNotEmpty) {
        final q = widget.vaultState.searchQuery.toLowerCase();
        final fromAccName = _findAccount(allAccounts, tx.accountId)?.name.toLowerCase() ?? '';
        final toAccName = _findAccount(allAccounts, tx.toAccountId)?.name.toLowerCase() ?? '';
        return tx.payee.toLowerCase().contains(q) ||
            tx.category.toLowerCase().contains(q) ||
            tx.notes.toLowerCase().contains(q) ||
            fromAccName.contains(q) ||
            toAccName.contains(q);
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
              const AppHeader(),
              const SizedBox(height: 4),

              SearchFilterBar(onChanged: widget.vaultState.setSearchQuery),

              FilterChipsRow(
                selectedFilter: widget.vaultState.selectedFilter,
                onFilterSelected: widget.vaultState.setFilter,
              ),

              Expanded(
                child: filtered.isEmpty
                    ? const Center(
                        child: Text(
                          'No transactions found',
                          style: TextStyle(color: AppColors.textMuted, fontSize: 14),
                        ),
                      )
                    : SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                        child: GlassCard(
                          borderRadius: 24,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: List.generate(filtered.length, (index) {
                              final tx = filtered[index];
                              final acc = _findAccount(allAccounts, tx.accountId);
                              final toAcc = _findAccount(allAccounts, tx.toAccountId);
                              return Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SwipeableTransactionTile(
                                    key: ValueKey(tx.id),
                                    transaction: tx,
                                    account: acc,
                                    toAccount: toAcc,
                                    openTileIdNotifier: _openTileIdNotifier,
                                    onEdit: () => widget.onEditTransactionPressed?.call(tx),
                                    onDelete: () => widget.onDeleteTransactionPressed?.call(tx),
                                  ),
                                  if (index < filtered.length - 1)
                                    Divider(
                                      height: 1,
                                      thickness: 0.6,
                                      color: Colors.white.withOpacity(0.06),
                                      indent: 58,
                                    ),
                                ],
                              );
                            }),
                          ),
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
