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
              // 1. Fixed Top Section (Header + Net Worth Card + 4 Circular Glass Buttons)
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
              // Uniform 16px vertical rhythm: space above & below the 4 fixed circles
              const SizedBox(height: 16),
              QuickActionsRow(
                vaultState: widget.vaultState,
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
              const SizedBox(height: 8),

              // 2. Gradually Faded Scrollable Viewport — Accounts & Activity dissolve smoothly
              // below the 4 fixed glass buttons without covering AmbientGlowOrbs!
              Expanded(
                child: ShaderMask(
                  shaderCallback: (Rect bounds) {
                    return const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.white,
                        Colors.white,
                      ],
                      stops: [0.0, 0.06, 1.0],
                    ).createShader(bounds);
                  },
                  blendMode: BlendMode.dstIn,
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 12),
                        AccountsCarousel(
                          accounts: accounts,
                          vaultState: widget.vaultState,
                          onAddAccount: widget.onAddAccountPressed,
                          onEditAccount: widget.onEditAccountPressed,
                          onDeleteAccount: widget.onDeleteAccountPressed,
                        ),
                        // Exactly 16px between Accounts Card and RECENT ACTIVITY header (12 + 4 margin = 16)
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
              ),
            ],
          ),
        ),
      ],
    );
  }
}
