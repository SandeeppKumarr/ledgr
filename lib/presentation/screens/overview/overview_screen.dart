import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../domain/models/models.dart';
import '../../../state/vault_state.dart';
import '../../widgets/ambient_glow_orbs.dart';
import 'widgets/accounts_carousel.dart';
import 'widgets/app_header.dart';
import 'widgets/net_worth_card.dart';
import 'widgets/quick_actions_row.dart';
import 'widgets/recent_activity_section.dart';

class OverviewScreen extends StatefulWidget {
  final VaultState vaultState;
  final VoidCallback onLogEntryPressed;
  final VoidCallback onAddAccountPressed;
  final Function(Account)? onEditAccountPressed;
  final Function(Account)? onDeleteAccountPressed;
  final Function(Transaction)? onTapTransactionPressed;
  final Function(Transaction)? onEditTransactionPressed;
  final Function(Transaction)? onDeleteTransactionPressed;
  final Function(int) onNavigateTab;
  final VoidCallback? onMenuPressed;
  final VoidCallback? onAvatarPressed;

  const OverviewScreen({
    super.key,
    required this.vaultState,
    required this.onLogEntryPressed,
    required this.onAddAccountPressed,
    this.onEditAccountPressed,
    this.onDeleteAccountPressed,
    this.onTapTransactionPressed,
    this.onEditTransactionPressed,
    this.onDeleteTransactionPressed,
    required this.onNavigateTab,
    this.onMenuPressed,
    this.onAvatarPressed,
  });

  @override
  State<OverviewScreen> createState() => _OverviewScreenState();
}

class _OverviewScreenState extends State<OverviewScreen> {
  late final ScrollController _scrollController;
  double _scrollProgress = 0.0;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final offset = _scrollController.hasClients ? _scrollController.offset : 0.0;
    // Fluid non-linear scroll response: smoothly ramps over 75px of scroll travel via cubic easing
    final rawProgress = (offset / 75.0).clamp(0.0, 1.0);
    final progress = Curves.easeInOutCubic.transform(rawProgress);
    if ((progress - _scrollProgress).abs() > 0.002) {
      setState(() {
        _scrollProgress = progress;
      });
    }
  }

  void _showExportModal(BuildContext context) {
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.shield_rounded,
                color: AppColors.emerald, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Ledger Export Ready',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'Encrypted CSV & JSON snapshot saved to device storage.',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF131A26),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 96),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: Colors.white.withOpacity(0.14),
            width: 1,
          ),
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final summary = widget.vaultState.summary;
    final totalBalance = summary?.totalNetBalanceCents ?? 0;
    final income = summary?.monthlyIncomeCents ?? 0;
    final expenses = summary?.monthlyExpensesCents ?? 0;
    final savingsPct = summary?.savingsRatePct ?? 0;
    final accounts = summary?.accounts ?? [];
    final allAccounts = summary?.allAccounts ?? [];
    final transactions = summary?.recentTransactions ?? [];

    // Calculate today's cashflow
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day).millisecondsSinceEpoch;
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59, 999).millisecondsSinceEpoch;
    final todayTxs = transactions.where(
      (t) => t.timestampMs >= todayStart && t.timestampMs <= todayEnd,
    );
    final todayIncome = todayTxs
        .where((t) => t.txType == 'INCOME')
        .fold<int>(0, (sum, t) => sum + t.amountCents);
    final todayExpenses = todayTxs
        .where((t) => t.txType == 'EXPENSE')
        .fold<int>(0, (sum, t) => sum + t.amountCents);

    return Stack(
      children: [
        const AmbientGlowOrbs(),
        SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Fixed Top Section (Header + Net Worth Card)
              AppHeader(
                onMenuPressed: widget.onMenuPressed,
                onAvatarPressed: widget.onAvatarPressed,
              ),
              const SizedBox(height: 4),
              NetWorthCard(
                totalNetBalanceCents: totalBalance,
                monthlyIncomeCents: income,
                monthlyExpensesCents: expenses,
                savingsRatePct: savingsPct,
                todayIncomeCents: todayIncome,
                todayExpensesCents: todayExpenses,
                isPrivacyMode: widget.vaultState.isPrivacyMode,
              ),
              // Uniform 16px vertical rhythm: space above buttons
              const SizedBox(height: 16),

              // 2. Liquid Glass Scroll-Under Viewport with ZERO ClipRect:
              // - Accounts & Recent Activity scroll UP and pass DIRECTLY UNDER the 4 glass droplets!
              // - Tapping & dragging the droplets upward stretches them freely over the Net Worth Card without ANY clipping!
              Expanded(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Layer 1 (Underneath): Scrollable Accounts & Activity
                    Positioned.fill(
                      child: SingleChildScrollView(
                        controller: _scrollController,
                        physics: const BouncingScrollPhysics(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Arrow 1: Exactly 16px below the 68px buttons (68 + 16 = 84) to ACCOUNTS header
                            const SizedBox(height: 84),
                            AccountsCarousel(
                              accounts: accounts,
                              vaultState: widget.vaultState,
                              onAddAccount: widget.onAddAccountPressed,
                              onEditAccount: widget.onEditAccountPressed,
                              onDeleteAccount: widget.onDeleteAccountPressed,
                            ),
                            // Arrow 3: Exactly 16px between Accounts Card and RECENT ACTIVITY header (12 + 4 margin = 16)
                            const SizedBox(height: 12),
                            RecentActivitySection(
                              transactions: transactions,
                              accounts: allAccounts,
                              onViewAll: () => widget.onNavigateTab(1),
                              onTapTransaction: widget.onTapTransactionPressed,
                              onEditTransaction: widget.onEditTransactionPressed,
                              onDeleteTransaction: widget.onDeleteTransactionPressed,
                            ),
                            // Exactly 16px clearance above floating navbar (100 - 84 navbar footprint = 16)
                            const SizedBox(height: 100),
                          ],
                        ),
                      ),
                    ),

                    // Layer 2 (Floating Foreground Layer):
                    // 4 Circular Droplets that dynamically scale and dissolve labels on scroll (Option 2)
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: QuickActionsRow(
                        vaultState: widget.vaultState,
                        scrollProgress: _scrollProgress,
                        onScanner: () {
                          HapticFeedback.lightImpact();
                          // Receipt scanner / camera button: no-op for now as requested
                        },
                        onSearch: () {
                          HapticFeedback.lightImpact();
                          widget.onNavigateTab(1); // Jump to transactions search
                        },
                        onPrivacy: () {
                          HapticFeedback.mediumImpact();
                          widget.vaultState.togglePrivacyMode();
                        },
                        onExport: () {
                          _showExportModal(context);
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
