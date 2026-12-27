import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/vault_files.dart';
import '../../../../core/utils/vault_haptics.dart';
import '../../../domain/models/models.dart';
import '../../../state/vault_state.dart';
import '../../widgets/ambient_glow_orbs.dart';
import '../../widgets/glass_card.dart';
import '../recurring/recurring_screen.dart';
import '../split/split_screen.dart';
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
  final VoidCallback? onExportPressed;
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
    this.onExportPressed,
    this.onMenuPressed,
    this.onAvatarPressed,
  });

  @override
  State<OverviewScreen> createState() => _OverviewScreenState();
}

class _OverviewScreenState extends State<OverviewScreen> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _viewportKey = GlobalKey();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _showToast(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: iconColor, size: 19),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: AppColors.ink(0.65),
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.sheetSurface,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 96),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: AppColors.ink(0.14),
            width: 1,
          ),
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showExportModal(BuildContext context) {
    VaultHaptics.light();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.65),
      builder: (ctx) {
        final bottomSafe = MediaQuery.of(ctx).viewPadding.bottom;
        return Container(
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            (bottomSafe > 16 ? bottomSafe : 16) + 8,
          ),
          decoration: BoxDecoration(
            color: AppColors.isLight
                ? const Color(0xF0F7F6F3)
                : const Color(0xEB0E1117),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(
              top: BorderSide(
                color: AppColors.ink(0.14),
                width: 1.0,
              ),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.ink(0.24),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Export Vault Backup',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Save directly to your device via Android’s file picker.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.ink(0.60),
                ),
              ),
              const SizedBox(height: 16),
              _buildExportOptionTile(
                icon: Icons.data_object_rounded,
                title: 'JSON Backup',
                subtitle: 'Full accounts, transactions, budgets & preferences',
                onTap: () async {
                  VaultHaptics.light();
                  final payload = widget.vaultState.exportJsonBackup();
                  final kb = (payload.length / 1024.0).toStringAsFixed(1);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  try {
                    final saved = await VaultFiles.saveBackup(
                      text: payload,
                      csv: false,
                    );
                    if (!context.mounted || !saved) return;
                    _showToast(
                      context,
                      icon: Icons.check_circle_outline_rounded,
                      iconColor: AppColors.emerald,
                      title: 'JSON Backup Saved',
                      subtitle: 'Full vault snapshot ($kb KB) saved to device.',
                    );
                  } catch (_) {
                    await Clipboard.setData(ClipboardData(text: payload));
                    if (!context.mounted) return;
                    _showToast(
                      context,
                      icon: Icons.copy_rounded,
                      iconColor: AppColors.emerald,
                      title: 'JSON Backup Copied',
                      subtitle: 'File picker unavailable — copied ($kb KB) to clipboard.',
                    );
                  }
                },
              ),
              const SizedBox(height: 10),
              _buildExportOptionTile(
                icon: Icons.table_chart_outlined,
                title: 'CSV Transactions',
                subtitle: 'Spreadsheet-ready ledger of all entries',
                onTap: () async {
                  VaultHaptics.light();
                  final csv = widget.vaultState.exportCsvTransactions();
                  final count =
                      widget.vaultState.summary?.recentTransactions.length ?? 0;
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  try {
                    final saved = await VaultFiles.saveBackup(
                      text: csv,
                      csv: true,
                    );
                    if (!context.mounted || !saved) return;
                    _showToast(
                      context,
                      icon: Icons.check_circle_outline_rounded,
                      iconColor: AppColors.emerald,
                      title: 'CSV Backup Saved',
                      subtitle: '$count entries saved to device storage.',
                    );
                  } catch (_) {
                    await Clipboard.setData(ClipboardData(text: csv));
                    if (!context.mounted) return;
                    _showToast(
                      context,
                      icon: Icons.copy_rounded,
                      iconColor: AppColors.emerald,
                      title: 'CSV Copied to Clipboard',
                      subtitle: 'File picker unavailable — $count entries copied.',
                    );
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildExportOptionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: AppColors.ink(0.05),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: AppColors.ink(0.11),
          width: 1.0,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.ink(0.07),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: AppColors.ink(0.10),
                    width: 0.8,
                  ),
                ),
                child: Icon(icon, size: 19, color: AppColors.textPrimary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.ink(0.55),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.copy_rounded,
                size: 16,
                color: AppColors.ink(0.45),
              ),
            ],
          ),
        ),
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
    final accounts = summary?.accounts ?? const [];
    final allAccounts = summary?.allAccounts ?? const [];
    final accountsById = summary?.accountsById;
    final transactions = summary?.recentTransactions ?? const [];
    final todayIncome = summary?.todayIncomeCents ?? 0;
    final todayExpenses = summary?.todayExpensesCents ?? 0;

    return Stack(
      children: [
        const AmbientGlowOrbs(),
        SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Fixed Top Section (Header w/ Privacy Toggle + Net Worth Card + 4 Circular Glass Buttons)
              AppHeader(
                onMenuPressed: widget.onMenuPressed,
                onAvatarPressed: widget.onAvatarPressed,
                showPrivacyToggle: true,
                isPrivacyMode: widget.vaultState.isPrivacyMode,
                onPrivacyToggle: () => widget.vaultState.togglePrivacyMode(),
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
                  VaultHaptics.light();
                  _showToast(
                    context,
                    icon: Icons.qr_code_scanner_rounded,
                    iconColor: AppColors.textPrimary,
                    title: 'Receipt Scanner',
                    subtitle: 'Offline OCR scanning is coming soon.',
                  );
                },
                onRecurring: () {
                  VaultHaptics.light();
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          RecurringScreen(vaultState: widget.vaultState),
                    ),
                  );
                },
                onSplit: () {
                  VaultHaptics.light();
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          SplitScreen(vaultState: widget.vaultState),
                    ),
                  );
                },
                onExport: () {
                  if (widget.onExportPressed != null) {
                    widget.onExportPressed!();
                  } else {
                    _showExportModal(context);
                  }
                },
              ),
              const SizedBox(height: 16),

              // 2. Clipped Scrollable Viewport — Account & Recent Activity cards keep their
              // rounded top corners and glass border intact as they scroll underneath.
              Expanded(
                child: ClipRect(
                  key: _viewportKey,
                  child: ScrollViewportBoundary(
                    controller: _scrollController,
                    viewportKey: _viewportKey,
                    child: SingleChildScrollView(
                      controller: _scrollController,
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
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
                          accountsById: accountsById,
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
              ),
            ],
          ),
        ),
      ],
    );
  }
}
