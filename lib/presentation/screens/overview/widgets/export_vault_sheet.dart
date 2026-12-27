import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/vault_files.dart';
import '../../../../core/utils/vault_haptics.dart';
import '../../../../state/vault_state.dart';

/// Embedded Export Vault Backup content designed to render directly inside
/// MainShell's signature morphing liquid glass card (`MorphCardMode.exportVault`).
class ExportVaultSheet extends StatelessWidget {
  final VaultState vaultState;
  final VoidCallback onClose;
  final void Function({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
  }) onToast;

  const ExportVaultSheet({
    super.key,
    required this.vaultState,
    required this.onClose,
    required this.onToast,
  });

  Future<void> _exportJson() async {
    VaultHaptics.light();
    final payload = vaultState.exportJsonBackup();
    final kb = (payload.length / 1024.0).toStringAsFixed(1);
    onClose();
    try {
      final saved = await VaultFiles.saveBackup(text: payload, csv: false);
      if (!saved) return;
      onToast(
        icon: Icons.check_circle_outline_rounded,
        iconColor: AppColors.emerald,
        title: 'JSON Backup Saved',
        subtitle: 'Full vault snapshot ($kb KB) saved to device.',
      );
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: payload));
      onToast(
        icon: Icons.copy_rounded,
        iconColor: AppColors.emerald,
        title: 'JSON Backup Copied',
        subtitle: 'File picker unavailable — copied ($kb KB) to clipboard.',
      );
    }
  }

  Future<void> _exportCsv() async {
    VaultHaptics.light();
    final csv = vaultState.exportCsvTransactions();
    final count = vaultState.summary?.recentTransactions.length ?? 0;
    onClose();
    try {
      final saved = await VaultFiles.saveBackup(text: csv, csv: true);
      if (!saved) return;
      onToast(
        icon: Icons.check_circle_outline_rounded,
        iconColor: AppColors.emerald,
        title: 'CSV Backup Saved',
        subtitle: '$count entries saved to device storage.',
      );
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: csv));
      onToast(
        icon: Icons.copy_rounded,
        iconColor: AppColors.emerald,
        title: 'CSV Copied to Clipboard',
        subtitle: 'File picker unavailable — $count entries copied.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final txCount = vaultState.summary?.recentTransactions.length ?? 0;
    final recCount = vaultState.recurringRules.length;
    final splitCount = vaultState.splitEntries.length;
    final goalCount = vaultState.savingsGoals.length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Export Vault Backup',
            style: TextStyle(
              fontFamily: 'PlusJakartaSans',
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$txCount entries · $recCount recurring · $splitCount splits · $goalCount goals',
            style: TextStyle(
              fontSize: 12.2,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          _ExportTile(
            icon: Icons.data_object_rounded,
            title: 'JSON Full Backup',
            subtitle: 'Accounts, transactions, budgets, recurring, splits & goals',
            onTap: _exportJson,
          ),
          const SizedBox(height: 10),
          _ExportTile(
            icon: Icons.table_chart_outlined,
            title: 'CSV Transactions',
            subtitle: 'Spreadsheet-ready ledger of all entries',
            onTap: _exportCsv,
          ),
        ],
      ),
    );
  }
}

class _ExportTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ExportTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.ink(0.06),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppColors.ink(0.12), width: 0.9),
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
                  color: AppColors.ink(0.08),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: AppColors.ink(0.12), width: 0.8),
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
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 11.4,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.ios_share_rounded,
                size: 16,
                color: AppColors.ink(0.50),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
