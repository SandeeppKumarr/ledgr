import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/vault_haptics.dart';
import '../../../../domain/models/models.dart';
import '../../../state/vault_state.dart';
import '../../widgets/ambient_glow_orbs.dart';
import '../../widgets/glass_card.dart';
import '../overview/widgets/app_header.dart';
import '../overview/widgets/recent_activity_section.dart';
import 'ledger_index.dart';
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
  final VoidCallback? onMenuPressed;
  final VoidCallback? onAvatarPressed;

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
    this.onMenuPressed,
    this.onAvatarPressed,
  });

  @override
  State<LedgerScreen> createState() => _LedgerScreenState();
}

class _LedgerScreenState extends State<LedgerScreen> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _viewportKey = GlobalKey();
  final ValueNotifier<String?> _openTileIdNotifier = ValueNotifier<String?>(null);
  final Set<String> _selectedIds = {};
  List<Transaction>? _indexedTransactions;
  Map<String, Account>? _indexedAccounts;
  LedgerIndex? _ledgerIndex;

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
    _scrollController.dispose();
    _openTileIdNotifier.dispose();
    super.dispose();
  }

  void _toggleSelection(String id) {
    VaultHaptics.selection();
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
    VaultHaptics.selection();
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
    VaultHaptics.light();
    setState(() => _selectedIds.clear());
    widget.onSelectionModeChanged?.call(false);
  }

  Widget _buildSelectionHeader(List<Transaction> filtered) {
    final allSelected = filtered.isNotEmpty &&
        _selectedIds.length == filtered.length &&
        _selectedIds.containsAll(filtered.map((t) => t.id));

    return SizedBox(
      height: 60,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
        child: Row(
          children: [
            Text(
              '${_selectedIds.length} selected',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
                color: AppColors.textPrimary,
                fontFamily: 'PlusJakartaSans',
              ),
            ),
            const Spacer(),
            GestureDetector(
              onTap: () => _toggleSelectAll(filtered),
              behavior: HitTestBehavior.opaque,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.12),
                    width: 1.0,
                  ),
                ),
                child: Text(
                  allSelected ? 'Deselect' : 'Select all',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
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
                VaultHaptics.medium();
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
                  color: const Color(0x22EF4444),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0x55EF4444),
                    width: 1.0,
                  ),
                ),
                child: const Text(
                  'Delete',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFF87171),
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
    final allTransactions = summary?.recentTransactions ?? const [];
    final accountById = summary?.accountsById ?? const <String, Account>{};
    if (!identical(_indexedTransactions, allTransactions) ||
        !identical(_indexedAccounts, accountById) ||
        _ledgerIndex == null) {
      _indexedTransactions = allTransactions;
      _indexedAccounts = accountById;
      _ledgerIndex = LedgerIndex(allTransactions, accountById);
    }
    final results = _ledgerIndex!.filter(
      widget.vaultState.selectedFilter,
      widget.vaultState.searchQuery,
      null, // No custom date range filter per user preference
    );
    final filtered = results.transactions;
    final filteredTotalCents = results.totalCents;

    return Stack(
      children: [
        const AmbientGlowOrbs(),
        SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Fixed Top Section (Header + Search + Filter Chips)
              _isSelectionMode
                  ? _buildSelectionHeader(filtered)
                  : SizedBox(
                      height: 60,
                      child: AppHeader(
                        onMenuPressed: widget.onMenuPressed ??
                            () => Scaffold.maybeOf(context)?.openDrawer(),
                        onAvatarPressed: widget.onAvatarPressed ??
                            () => Scaffold.maybeOf(context)?.openDrawer(),
                      ),
                    ),
              const SizedBox(height: 4),

              SearchFilterBar(
                query: widget.vaultState.searchQuery,
                onChanged: widget.vaultState.setSearchQuery,
              ),

              FilterChipsRow(
                selectedFilter: widget.vaultState.selectedFilter,
                onFilterSelected: widget.vaultState.setFilter,
              ),

              if (filtered.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 0, 22, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${filtered.length} ${filtered.length == 1 ? 'entry' : 'entries'}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      Text(
                        CurrencyFormatter.formatCents(
                          filteredTotalCents,
                          showSign: widget.vaultState.selectedFilter != 'Transfers' &&
                              filteredTotalCents != 0,
                        ),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: widget.vaultState.selectedFilter == 'Transfers'
                              ? AppColors.textSecondary
                              : (filteredTotalCents >= 0
                                  ? AppColors.emerald
                                  : AppColors.coralText),
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),

              // 2. Clipped Scrollable Viewport — GlassCard keeps its curved top corners
              // and 1px specular border intact underneath the pinned top chrome.
              Expanded(
                child: filtered.isEmpty
                    ? const Center(
                        child: Text(
                          'No transactions found',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 14,
                          ),
                        ),
                      )
                    : ClipRect(
                        key: _viewportKey,
                        child: ScrollViewportBoundary(
                          controller: _scrollController,
                          viewportKey: _viewportKey,
                          child: SingleChildScrollView(
                            controller: _scrollController,
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
                            child: GlassCard(
                              borderRadius: 24,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 4,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: List.generate(filtered.length, (index) {
                                  final tx = filtered[index];
                                  final acc = accountById[tx.accountId];
                                  final toAcc = tx.toAccountId == null
                                      ? null
                                      : accountById[tx.toAccountId!];
                                  return Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      RepaintBoundary(
                                        child: SwipeableTransactionTile(
                                        key: ValueKey(tx.id),
                                        transaction: tx,
                                        account: acc,
                                        toAccount: toAcc,
                                        openTileIdNotifier: _openTileIdNotifier,
                                        isSelectionMode: _isSelectionMode,
                                        respectPrivacyMode: false,
                                        isSelected: _selectedIds.contains(tx.id),
                                        isPrevSelected: index > 0 &&
                                            _selectedIds.contains(filtered[index - 1].id),
                                        isNextSelected: index < filtered.length - 1 &&
                                            _selectedIds.contains(filtered[index + 1].id),
                                        onIconTap: () => _toggleSelection(tx.id),
                                        onTap: widget.onTapTransactionPressed != null
                                            ? () => widget.onTapTransactionPressed!(tx)
                                            : null,
                                        onEdit: () =>
                                            widget.onEditTransactionPressed?.call(tx),
                                        onDelete: () =>
                                            widget.onDeleteTransactionPressed?.call(tx),
                                      ),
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
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
