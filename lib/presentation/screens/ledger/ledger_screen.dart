import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  final Function(Transaction)? onTapTransactionPressed;
  final Function(Transaction)? onEditTransactionPressed;
  final Function(Transaction)? onDeleteTransactionPressed;
  final Function(List<String> ids, VoidCallback onCleared)? onDeleteMultiplePressed;
  final ValueChanged<bool>? onSelectionModeChanged;
  final ValueNotifier<int>? clearSelectionSignal;

  const LedgerScreen({
    super.key,
    required this.vaultState,
    required this.onLogEntryPressed,
    this.onTapTransactionPressed,
    this.onEditTransactionPressed,
    this.onDeleteTransactionPressed,
    this.onDeleteMultiplePressed,
    this.onSelectionModeChanged,
    this.clearSelectionSignal,
  });

  @override
  State<LedgerScreen> createState() => _LedgerScreenState();
}

class _LedgerScreenState extends State<LedgerScreen> {
  final ValueNotifier<String?> _openTileIdNotifier = ValueNotifier<String?>(null);
  final Set<String> _selectedIds = {};

  bool get _isSelectionMode => _selectedIds.isNotEmpty;

  @override
  void initState() {
    super.initState();
    widget.vaultState.addListener(_onVaultChanged);
    widget.clearSelectionSignal?.addListener(_onClearSignal);
  }

  void _onClearSignal() {
    if (_selectedIds.isNotEmpty && mounted) {
      setState(() => _selectedIds.clear());
      widget.onSelectionModeChanged?.call(false);
    }
  }

  void _onVaultChanged() {
    if (widget.vaultState.currentTabIndex != 1 && _selectedIds.isNotEmpty) {
      setState(() => _selectedIds.clear());
      widget.onSelectionModeChanged?.call(false);
    }
  }

  @override
  void dispose() {
    widget.vaultState.removeListener(_onVaultChanged);
    widget.clearSelectionSignal?.removeListener(_onClearSignal);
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

  void _toggleSelection(String id) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
    });
    widget.onSelectionModeChanged?.call(_selectedIds.isNotEmpty);
  }

  void _toggleSelectAll(List<Transaction> filtered) {
    HapticFeedback.selectionClick();
    setState(() {
      final allFilteredIds = filtered.map((t) => t.id).toSet();
      if (_selectedIds.length == allFilteredIds.length &&
          _selectedIds.containsAll(allFilteredIds)) {
        _selectedIds.clear();
      } else {
        _selectedIds
          ..clear()
          ..addAll(allFilteredIds);
      }
    });
  }

  void _clearSelection() {
    HapticFeedback.lightImpact();
    setState(() => _selectedIds.clear());
    widget.onSelectionModeChanged?.call(false);
  }

  Widget _buildSelectionHeader(List<Transaction> filtered) {
    final allSelected = filtered.isNotEmpty &&
        _selectedIds.length == filtered.length &&
        _selectedIds.containsAll(filtered.map((t) => t.id));

    return SizedBox(
      height: 67,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
        children: [
          Text(
            '${_selectedIds.length} selected',
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: Colors.white,
              fontFamily: 'PlusJakartaSans',
            ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: () => _toggleSelectAll(filtered),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Text(
                allSelected ? 'Deselect' : 'Select all',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.cyan,
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: _clearSelection,
            behavior: HitTestBehavior.opaque,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Text(
                'Cancel',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: () {
              HapticFeedback.mediumImpact();
              widget.onDeleteMultiplePressed?.call(
                _selectedIds.toList(),
                () {
                  if (mounted) {
                    setState(() => _selectedIds.clear());
                    widget.onSelectionModeChanged?.call(false);
                  }
                },
              );
            },
            behavior: HitTestBehavior.opaque,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0x33EF4444),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0x80EF4444),
                  width: 1.0,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x35EF4444),
                    blurRadius: 12,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: const Text(
                'Delete',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFFF6B6B),
                  fontFamily: 'PlusJakartaSans',
                ),
              ),
            ),
          ),
        ],
      ),
      ),
    );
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
              _isSelectionMode
                  ? _buildSelectionHeader(filtered)
                  : const SizedBox(height: 67, child: AppHeader()),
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
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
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
                                    isSelectionMode: _isSelectionMode,
                                    respectPrivacyMode: false,
                                    isSelected: _selectedIds.contains(tx.id),
                                    isPrevSelected: index > 0 && _selectedIds.contains(filtered[index - 1].id),
                                    isNextSelected: index < filtered.length - 1 && _selectedIds.contains(filtered[index + 1].id),
                                    onIconTap: () => _toggleSelection(tx.id),
                                    onTap: widget.onTapTransactionPressed != null
                                        ? () => widget.onTapTransactionPressed!(tx)
                                        : null,
                                    onEdit: () => widget.onEditTransactionPressed?.call(tx),
                                    onDelete: () => widget.onDeleteTransactionPressed?.call(tx),
                                  ),
                                  if (index < filtered.length - 1)
                                    Divider(
                                      height: 1,
                                      thickness: 0.6,
                                      color: Colors.white.withValues(alpha: 0.06),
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
