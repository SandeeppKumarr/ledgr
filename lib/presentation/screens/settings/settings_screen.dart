import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/vault_files.dart';
import '../../../state/vault_state.dart';
import '../../widgets/ambient_glow_orbs.dart';
import '../../widgets/glass_card.dart';

/// Complete live Settings screen in the Anodized Titanium + smoked GlassCard
/// design language. Persists preferences directly to `ledgr_vault.json`.
class SettingsScreen extends StatefulWidget {
  final VaultState vaultState;

  const SettingsScreen({
    super.key,
    required this.vaultState,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _viewportKey = GlobalKey();
  int _vaultSizeBytes = 0;

  @override
  void initState() {
    super.initState();
    _loadVaultSize();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadVaultSize() async {
    final size = await widget.vaultState.getVaultFileSizeBytes();
    if (mounted) {
      setState(() => _vaultSizeBytes = size);
    }
  }

  void _hapticSelection({bool force = false}) {
    if (force || widget.vaultState.hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
  }

  void _hapticLight() {
    if (widget.vaultState.hapticsEnabled) {
      HapticFeedback.lightImpact();
    }
  }

  String _formatKb(int bytes) {
    if (bytes <= 0) return '0.0 KB';
    final kb = bytes / 1024.0;
    if (kb >= 1024) {
      return '${(kb / 1024.0).toStringAsFixed(2)} MB';
    }
    return '${kb.toStringAsFixed(1)} KB';
  }

  void _showToast({
    required IconData icon,
    required Color iconColor,
    required String title,
    String? subtitle,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, size: 18, color: iconColor),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontFamily: 'PlusJakartaSans',
                        fontSize: 11.5,
                        color: AppColors.ink(0.62),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.sheetSurface,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: AppColors.ink(0.14),
            width: 1.0,
          ),
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _exportJson() async {
    _hapticLight();
    final jsonText = widget.vaultState.exportJsonBackup();
    final kb = (jsonText.length / 1024.0).toStringAsFixed(1);
    try {
      final saved = await VaultFiles.saveBackup(text: jsonText, csv: false);
      if (!mounted || !saved) return;
      _showToast(
        icon: Icons.check_circle_outline_rounded,
        iconColor: AppColors.emerald,
        title: 'JSON Backup Saved',
        subtitle: 'Full vault snapshot ($kb KB) saved via file picker.',
      );
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: jsonText));
      if (!mounted) return;
      _showToast(
        icon: Icons.copy_rounded,
        iconColor: AppColors.emerald,
        title: 'JSON Backup Copied',
        subtitle: 'File picker unavailable — copied ($kb KB) to clipboard.',
      );
    }
  }

  Future<void> _exportCsv() async {
    _hapticLight();
    final csvText = widget.vaultState.exportCsvTransactions();
    final count = widget.vaultState.summary?.recentTransactions.length ?? 0;
    try {
      final saved = await VaultFiles.saveBackup(text: csvText, csv: true);
      if (!mounted || !saved) return;
      _showToast(
        icon: Icons.check_circle_outline_rounded,
        iconColor: AppColors.emerald,
        title: 'CSV Transactions Saved',
        subtitle: '$count entries saved via file picker.',
      );
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: csvText));
      if (!mounted) return;
      _showToast(
        icon: Icons.copy_rounded,
        iconColor: AppColors.emerald,
        title: 'CSV Transactions Copied',
        subtitle: 'File picker unavailable — $count entries copied.',
      );
    }
  }

  void _showResetConfirmSheet() {
    _hapticLight();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.65),
      builder: (ctx) {
        final bottomSafe = MediaQuery.of(ctx).viewPadding.bottom;
        return RepaintBoundary(
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
              child: Container(
                padding: EdgeInsets.fromLTRB(
                  20,
                  12,
                  20,
                  (bottomSafe > 16 ? bottomSafe : 16.0) + 6.0,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xEB0E1117),
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(28)),
                  border: Border(
                    top: BorderSide(
                      color: AppColors.ink(0.14),
                      width: 1.0,
                    ),
                    left: BorderSide(
                      color: AppColors.ink(0.10),
                      width: 1.0,
                    ),
                    right: BorderSide(
                      color: AppColors.ink(0.10),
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
                        width: 40,
                        height: 4.5,
                        decoration: BoxDecoration(
                          color: AppColors.ink(0.28),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Reset Demo Data?',
                      style: TextStyle(
                        fontFamily: 'PlusJakartaSans',
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'This replaces all current accounts, transactions, budgets, and categories with the default starter vault. Export a JSON backup first if you want to keep anything.',
                      style: TextStyle(
                        fontFamily: 'PlusJakartaSans',
                        fontSize: 13.5,
                        height: 1.45,
                        color: AppColors.ink(0.68),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        Expanded(
                          child: Material(
                            color: AppColors.ink(0.08),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: BorderSide(
                                color: AppColors.ink(0.14),
                                width: 0.9,
                              ),
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () {
                                _hapticLight();
                                Navigator.of(ctx).pop();
                              },
                              child: SizedBox(
                                height: 46,
                                child: Center(
                                  child: Text(
                                    'Cancel',
                                    style: TextStyle(
                                      fontFamily: 'PlusJakartaSans',
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Material(
                            color: const Color(0x2CEF4444),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: const BorderSide(
                                color: Color(0x78EF4444),
                                width: 1.0,
                              ),
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () async {
                                Navigator.of(ctx).pop();
                                if (widget.vaultState.hapticsEnabled) {
                                  HapticFeedback.mediumImpact();
                                }
                                await widget.vaultState.resetDemoData();
                                await _loadVaultSize();
                                if (!mounted) return;
                                _showToast(
                                  icon: Icons.restart_alt_rounded,
                                  iconColor: AppColors.coralText,
                                  title: 'Demo Vault Restored',
                                  subtitle:
                                      'Starter accounts, budgets, and entries reloaded.',
                                );
                              },
                              child: const SizedBox(
                                height: 46,
                                child: Center(
                                  child: Text(
                                    'Reset Data',
                                    style: TextStyle(
                                      fontFamily: 'PlusJakartaSans',
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFFFF6B6B),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          const AmbientGlowOrbs(),
          SafeArea(
            bottom: false,
            child: AnimatedBuilder(
              animation: widget.vaultState,
              builder: (context, _) {
                final vs = widget.vaultState;
                final activeAccounts = vs.accounts.length;
                final archivedAccounts =
                    (vs.allAccounts.length - activeAccounts).clamp(0, 999);
                final txCount = vs.summary?.recentTransactions.length ?? 0;
                final budgetCount = vs.summary?.budgets.length ?? 0;
                final expCatCount = vs.expenseCategories.length;
                final incCatCount = vs.incomeCategories.length;
                final isJpy = vs.currencyCode == 'JPY';

                return Column(
                  children: [
                    // Pinned Header
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                      child: Row(
                        children: [
                          Material(
                            color: AppColors.ink(0.06),
                            shape: CircleBorder(
                              side: BorderSide(
                                color: AppColors.ink(0.14),
                                width: 1.0,
                              ),
                            ),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () {
                                _hapticLight();
                                Navigator.of(context).pop();
                              },
                              child: SizedBox(
                                width: 40,
                                height: 40,
                                child: Center(
                                  child: Icon(
                                    Icons.arrow_back_ios_new_rounded,
                                    size: 16,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Text(
                            'SETTINGS',
                            style: TextStyle(
                              fontFamily: 'PlusJakartaSans',
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 2.6,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Curved-top Scroll Viewport
                    Expanded(
                      child: ClipRect(
                        key: _viewportKey,
                        child: ScrollViewportBoundary(
                          controller: _scrollController,
                          viewportKey: _viewportKey,
                          child: SingleChildScrollView(
                            controller: _scrollController,
                            physics: const ClampingScrollPhysics(),
                            padding: EdgeInsets.fromLTRB(
                              16,
                              6,
                              16,
                              MediaQuery.of(context).viewPadding.bottom + 28,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // 1. DISPLAY & BEHAVIOR
                                const _SectionLabel('DISPLAY & BEHAVIOR'),
                                GlassCard(
                                  borderRadius: 24,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 6,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      _SwitchRow(
                                        icon: vs.isLightMode
                                            ? Icons.light_mode_rounded
                                            : Icons.dark_mode_rounded,
                                        title: 'Paper Light Mode',
                                        subtitle: vs.isLightMode
                                            ? 'Warm off-white archival paper & ink'
                                            : 'Neutral Anodized Titanium dark vault',
                                        value: vs.isLightMode,
                                        onChanged: (val) {
                                          _hapticSelection();
                                          vs.updatePreferences(
                                            isLightMode: val,
                                          );
                                        },
                                      ),
                                      _rowDivider(),
                                      _SwitchRow(
                                        icon: Icons.visibility_off_outlined,
                                        title: 'Start in Hidden Mode',
                                        subtitle:
                                            'Mask Overview balances when opening the app',
                                        value: vs.defaultHiddenMode,
                                        onChanged: (val) {
                                          _hapticSelection();
                                          vs.updatePreferences(
                                            defaultHiddenMode: val,
                                          );
                                        },
                                      ),
                                      _rowDivider(),
                                      _SwitchRow(
                                        icon: Icons.exposure_zero_rounded,
                                        title: 'Show Decimals (Cents)',
                                        subtitle: isJpy
                                            ? 'JPY displays whole yen values'
                                            : 'Include fractional cents in totals & entries',
                                        value: vs.showCents,
                                        onChanged: (val) {
                                          _hapticSelection();
                                          vs.updatePreferences(showCents: val);
                                        },
                                      ),
                                      _rowDivider(),
                                      _SwitchRow(
                                        icon: Icons.vibration_rounded,
                                        title: 'Haptic Feedback',
                                        subtitle:
                                            'Subtle tactile confirmation on controls',
                                        value: vs.hapticsEnabled,
                                        onChanged: (val) {
                                          _hapticSelection(force: val);
                                          vs.updatePreferences(
                                            hapticsEnabled: val,
                                          );
                                        },
                                      ),
                                      _rowDivider(),
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                          2,
                                          12,
                                          2,
                                          12,
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                const _IconBadge(
                                                  icon: Icons
                                                      .currency_exchange_rounded,
                                                ),
                                                const SizedBox(width: 12),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        'Currency',
                                                        style: TextStyle(
                                                          fontFamily:
                                                              'PlusJakartaSans',
                                                          fontSize: 14,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: AppColors
                                                              .textPrimary,
                                                        ),
                                                      ),
                                                      Text(
                                                        'Updates formatting across all views',
                                                        style: TextStyle(
                                                          fontFamily:
                                                              'PlusJakartaSans',
                                                          fontSize: 11.5,
                                                          color: Colors.white
                                                              .withValues(
                                                                  alpha: 0.48),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 12),
                                            Wrap(
                                              spacing: 8,
                                              runSpacing: 8,
                                              children: CurrencyFormatter
                                                  .currencySymbols.entries
                                                  .map((entry) {
                                                final isSelected =
                                                    vs.currencyCode ==
                                                        entry.key;
                                                return Material(
                                                  color: isSelected
                                                      ? Colors.white
                                                          .withValues(
                                                              alpha: 0.14)
                                                      : Colors.white
                                                          .withValues(
                                                              alpha: 0.045),
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            12),
                                                    side: BorderSide(
                                                      color: isSelected
                                                          ? Colors.white
                                                              .withValues(
                                                                  alpha: 0.28)
                                                          : Colors.white
                                                              .withValues(
                                                                  alpha: 0.09),
                                                      width: isSelected
                                                          ? 1.0
                                                          : 0.85,
                                                    ),
                                                  ),
                                                  child: InkWell(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            12),
                                                    onTap: () {
                                                      if (isSelected) return;
                                                      _hapticSelection();
                                                      vs.updatePreferences(
                                                        currencyCode: entry.key,
                                                      );
                                                    },
                                                    child: Padding(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                        horizontal: 13,
                                                        vertical: 8,
                                                      ),
                                                      child: Text(
                                                        '${entry.key} ${entry.value}',
                                                        style: TextStyle(
                                                          fontFamily:
                                                              'PlusJakartaSans',
                                                          fontSize: 12.5,
                                                          fontWeight: isSelected
                                                              ? FontWeight.w700
                                                              : FontWeight.w500,
                                                          color: isSelected
                                                              ? AppColors
                                                                  .textPrimary
                                                              : AppColors
                                                                  .textSecondary,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                );
                                              }).toList(),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(height: 18),

                                // 2. DATA & BACKUP
                                const _SectionLabel('DATA & BACKUP'),
                                GlassCard(
                                  borderRadius: 24,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 6,
                                  ),
                                  child: Column(
                                    children: [
                                      _ActionRow(
                                        icon: Icons.data_object_rounded,
                                        title: 'Export JSON Backup',
                                        subtitle:
                                            'Copy full vault snapshot to clipboard',
                                        trailing: Icon(
                                          Icons.content_copy_rounded,
                                          size: 16,
                                          color: Colors.white
                                              .withValues(alpha: 0.42),
                                        ),
                                        onTap: _exportJson,
                                      ),
                                      _rowDivider(),
                                      _ActionRow(
                                        icon: Icons.table_chart_outlined,
                                        title: 'Export CSV Transactions',
                                        subtitle:
                                            'Copy spreadsheet-ready ledger rows',
                                        trailing: Icon(
                                          Icons.content_copy_rounded,
                                          size: 16,
                                          color: Colors.white
                                              .withValues(alpha: 0.42),
                                        ),
                                        onTap: _exportCsv,
                                      ),
                                      _rowDivider(),
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                          2,
                                          12,
                                          2,
                                          10,
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                const _IconBadge(
                                                  icon: Icons
                                                      .monitor_heart_outlined,
                                                ),
                                                const SizedBox(width: 12),
                                                Expanded(
                                                  child: Text(
                                                    'Vault Diagnostics',
                                                    style: TextStyle(
                                                      fontFamily:
                                                          'PlusJakartaSans',
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color:
                                                          AppColors.textPrimary,
                                                    ),
                                                  ),
                                                ),
                                                InkWell(
                                                  onTap: () {
                                                    _hapticLight();
                                                    _loadVaultSize();
                                                  },
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  child: Padding(
                                                    padding:
                                                        const EdgeInsets.all(4),
                                                    child: Icon(
                                                      Icons.refresh_rounded,
                                                      size: 16,
                                                      color: Colors.white
                                                          .withValues(
                                                              alpha: 0.42),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 12),
                                            Container(
                                              width: double.infinity,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 12,
                                                vertical: 11,
                                              ),
                                              decoration: BoxDecoration(
                                                color: Colors.white
                                                    .withValues(alpha: 0.04),
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                                border: Border.all(
                                                  color: Colors.white
                                                      .withValues(alpha: 0.08),
                                                  width: 0.85,
                                                ),
                                              ),
                                              child: Column(
                                                children: [
                                                  _DiagnosticRow(
                                                    label: 'Storage Footprint',
                                                    value: _formatKb(
                                                      _vaultSizeBytes,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 7),
                                                  const _DiagnosticRow(
                                                    label: 'Vault Schema',
                                                    value: 'Core V2',
                                                  ),
                                                  const SizedBox(height: 7),
                                                  _DiagnosticRow(
                                                    label: 'Accounts',
                                                    value:
                                                        '$activeAccounts active · $archivedAccounts archived',
                                                  ),
                                                  const SizedBox(height: 7),
                                                  _DiagnosticRow(
                                                    label: 'Records',
                                                    value:
                                                        '$txCount entries · $budgetCount budgets',
                                                  ),
                                                  const SizedBox(height: 7),
                                                  _DiagnosticRow(
                                                    label: 'Categories',
                                                    value:
                                                        '$expCatCount exp · $incCatCount inc',
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(height: 18),

                                // 3. MODE & PRIVACY
                                const _SectionLabel('MODE & PRIVACY'),
                                GlassCard(
                                  borderRadius: 24,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 6,
                                  ),
                                  child: Column(
                                    children: [
                                      _ActionRow(
                                        icon: Icons.shield_outlined,
                                        iconColor: AppColors.emerald,
                                        iconBgColor: AppColors.emerald
                                            .withValues(alpha: 0.12),
                                        iconBorderColor: AppColors.emerald
                                            .withValues(alpha: 0.28),
                                        title: 'Offline Vault',
                                        subtitle:
                                            '100% on-device storage · Zero network calls',
                                        trailing: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3.5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.emerald
                                                .withValues(alpha: 0.14),
                                            borderRadius:
                                                BorderRadius.circular(100),
                                            border: Border.all(
                                              color: AppColors.emerald
                                                  .withValues(alpha: 0.34),
                                              width: 0.8,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Container(
                                                width: 5,
                                                height: 5,
                                                decoration:
                                                    BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: AppColors.emerald,
                                                ),
                                              ),
                                              const SizedBox(width: 5),
                                              Text(
                                                'Active',
                                                style: TextStyle(
                                                  fontFamily: 'PlusJakartaSans',
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.emerald,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        onTap: null,
                                      ),
                                      _rowDivider(),
                                      _ActionRow(
                                        icon: Icons.cloud_off_outlined,
                                        title: 'Online Sync',
                                        subtitle:
                                            'Optional encrypted backup & multi-device sync',
                                        trailing: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3.5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.amber
                                                .withValues(alpha: 0.14),
                                            borderRadius:
                                                BorderRadius.circular(100),
                                            border: Border.all(
                                              color: AppColors.amber
                                                  .withValues(alpha: 0.34),
                                              width: 0.8,
                                            ),
                                          ),
                                          child: Text(
                                            'Coming Soon',
                                            style: TextStyle(
                                              fontFamily: 'PlusJakartaSans',
                                              fontSize: 10,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.amber,
                                            ),
                                          ),
                                        ),
                                        onTap: () {
                                          _hapticLight();
                                          _showToast(
                                            icon: Icons.cloud_outlined,
                                            iconColor: AppColors.amber,
                                            title: 'Online Sync Coming Soon',
                                            subtitle:
                                                'Ledgr stays completely offline in v1.0.0.',
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(height: 18),

                                // 4. DANGER ZONE
                                const _SectionLabel('DANGER ZONE'),
                                GlassCard(
                                  borderRadius: 24,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 6,
                                  ),
                                  child: _ActionRow(
                                    icon: Icons.restart_alt_rounded,
                                    iconColor: const Color(0xFFF87171),
                                    iconBgColor: const Color(0x22EF4444),
                                    iconBorderColor: const Color(0x55EF4444),
                                    title: 'Reset Demo Data',
                                    titleColor: const Color(0xFFF87171),
                                    subtitle:
                                        'Restore starter accounts, budgets & entries',
                                    trailing: const Icon(
                                      Icons.chevron_right_rounded,
                                      size: 18,
                                      color: Color(0x88F87171),
                                    ),
                                    onTap: _showResetConfirmSheet,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _rowDivider() {
    return Divider(
      color: AppColors.ink(0.07),
      height: 1,
      indent: 48,
      endIndent: 2,
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: 'PlusJakartaSans',
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
          color: AppColors.ink(0.44),
        ),
      ),
    );
  }
}

class _IconBadge extends StatelessWidget {
  final IconData icon;
  final Color? color;
  final Color? bgColor;
  final Color? borderColor;

  const _IconBadge({
    required this.icon,
    this.color,
    this.bgColor,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: bgColor ?? AppColors.ink(0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: borderColor ?? AppColors.ink(0.10),
          width: 0.85,
        ),
      ),
      child: Icon(
        icon,
        size: 17,
        color: color ?? AppColors.textPrimary,
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SwitchRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 10),
        child: Row(
          children: [
            _IconBadge(icon: icon),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 11.5,
                      color: AppColors.ink(0.48),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Switch.adaptive(
              value: value,
              activeTrackColor: AppColors.emerald.withValues(alpha: 0.45),
              activeThumbColor: AppColors.emerald,
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  final IconData icon;
  final Color? iconColor;
  final Color? iconBgColor;
  final Color? iconBorderColor;
  final String title;
  final Color? titleColor;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _ActionRow({
    required this.icon,
    this.iconColor,
    this.iconBgColor,
    this.iconBorderColor,
    required this.title,
    this.titleColor,
    required this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final rowContent = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 11),
      child: Row(
        children: [
          _IconBadge(
            icon: icon,
            color: iconColor,
            bgColor: iconBgColor,
            borderColor: iconBorderColor,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'PlusJakartaSans',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: titleColor ?? AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontFamily: 'PlusJakartaSans',
                    fontSize: 11.5,
                    color: AppColors.ink(0.48),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          trailing ??
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: AppColors.ink(0.30),
              ),
        ],
      ),
    );

    if (onTap == null) return rowContent;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: rowContent,
      ),
    );
  }
}

class _DiagnosticRow extends StatelessWidget {
  final String label;
  final String value;

  const _DiagnosticRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: AppColors.ink(0.50),
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontSize: 11.8,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
