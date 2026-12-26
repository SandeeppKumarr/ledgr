import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../state/vault_state.dart';
import '../../widgets/ambient_glow_orbs.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/ledgr_avatar.dart';
import 'widgets/edit_profile_sheet.dart';

/// Offline Account & Profile overview screen with avatar customization,
/// vault mode preview, snapshot stats, and privacy guarantees.
class ProfileScreen extends StatefulWidget {
  final VaultState vaultState;

  const ProfileScreen({
    super.key,
    required this.vaultState,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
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

  void _hapticLight() {
    if (widget.vaultState.hapticsEnabled) {
      HapticFeedback.lightImpact();
    }
  }

  Future<void> _openEditProfile() async {
    _hapticLight();
    await EditProfileSheet.show(context, widget.vaultState);
    await _loadVaultSize();
  }

  void _showCloudSoonToast() {
    _hapticLight();
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(
              Icons.cloud_outlined,
              size: 18,
              color: AppColors.amber,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Cloud Sync arrives in a future update. Your vault stays 100% local today.',
                style: TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: Colors.white.withValues(alpha: 0.90),
                ),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF11141B),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: Colors.white.withValues(alpha: 0.14),
            width: 1,
          ),
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  String _formatFileSize(int bytes) {
    if (bytes <= 0) return '0.0 KB';
    final kb = bytes / 1024.0;
    if (kb >= 1024) {
      return '${(kb / 1024.0).toStringAsFixed(2)} MB';
    }
    return '${kb.toStringAsFixed(1)} KB';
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
                final safeAvatar = vs.avatarIndex.clamp(0, LedgrAvatar.count - 1);
                final emblemNum = (safeAvatar + 1).toString().padLeft(2, '0');
                final emblemName = LedgrAvatar.names[safeAvatar];

                final activeAccounts = vs.accounts.length;
                final totalAccounts = vs.allAccounts.length;
                final archivedAccounts =
                    (totalAccounts - activeAccounts).clamp(0, 999);
                final totalTransactions =
                    vs.summary?.recentTransactions.length ?? 0;
                final activeBudgets = vs.summary?.budgets.length ?? 0;
                final expCategories = vs.expenseCategories.length;
                final incCategories = vs.incomeCategories.length;

                return Column(
                  children: [
                    // Pinned Header
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                      child: Row(
                        children: [
                          Material(
                            color: Colors.white.withValues(alpha: 0.06),
                            shape: CircleBorder(
                              side: BorderSide(
                                color: Colors.white.withValues(alpha: 0.14),
                                width: 1.0,
                              ),
                            ),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () {
                                _hapticLight();
                                Navigator.of(context).pop();
                              },
                              child: const SizedBox(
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
                          const Text(
                            'ACCOUNT',
                            style: TextStyle(
                              fontFamily: 'PlusJakartaSans',
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 2.6,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.06),
                              borderRadius: BorderRadius.circular(100),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.12),
                                width: 0.9,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: AppColors.emerald,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Text(
                                  'Offline',
                                  style: TextStyle(
                                    fontFamily: 'PlusJakartaSans',
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ],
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
                                // 1. Hero Profile GlassCard
                                GlassCard(
                                  borderRadius: 24,
                                  padding: const EdgeInsets.fromLTRB(
                                    20,
                                    22,
                                    20,
                                    20,
                                  ),
                                  child: Column(
                                    children: [
                                      GestureDetector(
                                        onTap: _openEditProfile,
                                        child: LedgrAvatar(
                                          index: safeAvatar,
                                          size: 84,
                                          isSelected: true,
                                        ),
                                      ),
                                      const SizedBox(height: 14),
                                      Text(
                                        vs.displayName,
                                        textAlign: TextAlign.center,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontFamily: 'PlusJakartaSans',
                                          fontSize: 21,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.4,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 11,
                                          vertical: 4.5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white
                                              .withValues(alpha: 0.055),
                                          borderRadius:
                                              BorderRadius.circular(100),
                                          border: Border.all(
                                            color: Colors.white
                                                .withValues(alpha: 0.11),
                                            width: 0.85,
                                          ),
                                        ),
                                        child: Text(
                                          '$emblemName · Emblem $emblemNum/${LedgrAvatar.count}',
                                          style: const TextStyle(
                                            fontFamily: 'PlusJakartaSans',
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w500,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      Material(
                                        color: Colors.white
                                            .withValues(alpha: 0.09),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(100),
                                          side: BorderSide(
                                            color: Colors.white
                                                .withValues(alpha: 0.18),
                                            width: 1.0,
                                          ),
                                        ),
                                        child: InkWell(
                                          onTap: _openEditProfile,
                                          borderRadius:
                                              BorderRadius.circular(100),
                                          child: const Padding(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 18,
                                              vertical: 9,
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.edit_outlined,
                                                  size: 15,
                                                  color: AppColors.textPrimary,
                                                ),
                                                SizedBox(width: 7),
                                                Text(
                                                  'Edit Profile',
                                                  style: TextStyle(
                                                    fontFamily:
                                                        'PlusJakartaSans',
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w600,
                                                    color:
                                                        AppColors.textPrimary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(height: 14),

                                // 2. Vault Status GlassCard
                                GlassCard(
                                  borderRadius: 24,
                                  padding: const EdgeInsets.all(18),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const _CardHeaderLabel(
                                        title: 'VAULT STATUS',
                                        trailing: _StatusDotLabel(
                                          color: AppColors.emerald,
                                          label: 'Local Only',
                                        ),
                                      ),
                                      const SizedBox(height: 14),
                                      Container(
                                        padding: const EdgeInsets.all(4),
                                        decoration: BoxDecoration(
                                          color: Colors.white
                                              .withValues(alpha: 0.045),
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          border: Border.all(
                                            color: Colors.white
                                                .withValues(alpha: 0.09),
                                            width: 0.9,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  vertical: 9,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: Colors.white
                                                      .withValues(alpha: 0.12),
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                  border: Border.all(
                                                    color: Colors.white
                                                        .withValues(
                                                            alpha: 0.20),
                                                    width: 0.9,
                                                  ),
                                                ),
                                                child: Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [
                                                    Container(
                                                      width: 6,
                                                      height: 6,
                                                      decoration:
                                                          const BoxDecoration(
                                                        shape: BoxShape.circle,
                                                        color:
                                                            AppColors.emerald,
                                                      ),
                                                    ),
                                                    const SizedBox(width: 7),
                                                    const Text(
                                                      'Offline Vault',
                                                      style: TextStyle(
                                                        fontFamily:
                                                            'PlusJakartaSans',
                                                        fontSize: 12.5,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: AppColors
                                                            .textPrimary,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            Expanded(
                                              child: InkWell(
                                                onTap: _showCloudSoonToast,
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                                child: Padding(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    vertical: 9,
                                                  ),
                                                  child: Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .center,
                                                    children: [
                                                      const Text(
                                                        'Cloud Sync',
                                                        style: TextStyle(
                                                          fontFamily:
                                                              'PlusJakartaSans',
                                                          fontSize: 12.5,
                                                          fontWeight:
                                                              FontWeight.w500,
                                                          color: AppColors
                                                              .textSecondary,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 6),
                                                      Container(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                          horizontal: 6,
                                                          vertical: 1.5,
                                                        ),
                                                        decoration:
                                                            BoxDecoration(
                                                          color: AppColors.amber
                                                              .withValues(
                                                                  alpha: 0.14),
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(
                                                                      100),
                                                          border: Border.all(
                                                            color: AppColors
                                                                .amber
                                                                .withValues(
                                                                    alpha:
                                                                        0.34),
                                                            width: 0.7,
                                                          ),
                                                        ),
                                                        child: const Text(
                                                          'SOON',
                                                          style: TextStyle(
                                                            fontFamily:
                                                                'PlusJakartaSans',
                                                            fontSize: 8.5,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                            letterSpacing: 0.5,
                                                            color:
                                                                AppColors.amber,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        'Your balances, accounts, and history stay 100% on this device inside an atomic local vault today. Optional encrypted Online Mode will plug directly into this slot later.',
                                        style: TextStyle(
                                          fontFamily: 'PlusJakartaSans',
                                          fontSize: 12.5,
                                          height: 1.48,
                                          color: Colors.white
                                              .withValues(alpha: 0.62),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(height: 14),

                                // 3. Vault Stats 2×2+ Grid GlassCard
                                GlassCard(
                                  borderRadius: 24,
                                  padding: const EdgeInsets.all(18),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const _CardHeaderLabel(
                                        title: 'VAULT STATS',
                                      ),
                                      const SizedBox(height: 14),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: _StatTile(
                                              label: 'Active Accounts',
                                              value: '$activeAccounts/20',
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: _StatTile(
                                              label: 'Archived Accounts',
                                              value: '$archivedAccounts',
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: _StatTile(
                                              label: 'Total Transactions',
                                              value: '$totalTransactions',
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: _StatTile(
                                              label: 'Active Budgets',
                                              value: '$activeBudgets',
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: _StatTile(
                                              label: 'Expense Categories',
                                              value: '$expCategories/20',
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: _StatTile(
                                              label: 'Income Categories',
                                              value: '$incCategories/20',
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 12,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white
                                              .withValues(alpha: 0.045),
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          border: Border.all(
                                            color: Colors.white
                                                .withValues(alpha: 0.085),
                                            width: 0.85,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 32,
                                              height: 32,
                                              decoration: BoxDecoration(
                                                color: Colors.white
                                                    .withValues(alpha: 0.06),
                                                borderRadius:
                                                    BorderRadius.circular(9),
                                                border: Border.all(
                                                  color: Colors.white
                                                      .withValues(alpha: 0.10),
                                                  width: 0.8,
                                                ),
                                              ),
                                              child: const Icon(
                                                Icons.storage_rounded,
                                                size: 16,
                                                color: AppColors.textPrimary,
                                              ),
                                            ),
                                            const SizedBox(width: 11),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  const Text(
                                                    'Local Vault File Size',
                                                    style: TextStyle(
                                                      fontFamily:
                                                          'PlusJakartaSans',
                                                      fontSize: 12.5,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color:
                                                          AppColors.textPrimary,
                                                    ),
                                                  ),
                                                  Text(
                                                    'ledgr_vault.json',
                                                    style: TextStyle(
                                                      fontFamily:
                                                          'PlusJakartaSans',
                                                      fontSize: 10.5,
                                                      color: Colors.white
                                                          .withValues(
                                                              alpha: 0.44),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Text(
                                              _formatFileSize(_vaultSizeBytes),
                                              style: const TextStyle(
                                                fontFamily: 'PlusJakartaSans',
                                                fontSize: 14.5,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.textPrimary,
                                                fontFeatures: [
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(height: 14),

                                // 4. Security & Privacy Info GlassCard
                                GlassCard(
                                  borderRadius: 24,
                                  padding: const EdgeInsets.all(18),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const _CardHeaderLabel(
                                        title: 'SECURITY & PRIVACY',
                                      ),
                                      const SizedBox(height: 14),
                                      const _GuaranteeRow(
                                        icon: Icons.wifi_off_rounded,
                                        title: 'Zero network requests',
                                        subtitle:
                                            'No cloud telemetry, analytics SDKs, or outbound connections.',
                                        accentEmerald: true,
                                      ),
                                      Divider(
                                        color:
                                            Colors.white.withValues(alpha: 0.07),
                                        height: 22,
                                        indent: 46,
                                      ),
                                      const _GuaranteeRow(
                                        icon: Icons.save_outlined,
                                        title: 'Atomic local JSON backups',
                                        subtitle:
                                            'Serialized writes protect your vault against partial corruption.',
                                      ),
                                      Divider(
                                        color:
                                            Colors.white.withValues(alpha: 0.07),
                                        height: 22,
                                        indent: 46,
                                      ),
                                      const _GuaranteeRow(
                                        icon: Icons.visibility_off_outlined,
                                        title: 'Privacy-masked Overview',
                                        subtitle:
                                            'Hide sensitive balances immediately with one tap from header or drawer.',
                                      ),
                                    ],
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
}

class _CardHeaderLabel extends StatelessWidget {
  final String title;
  final Widget? trailing;

  const _CardHeaderLabel({
    required this.title,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
            color: Colors.white.withValues(alpha: 0.48),
          ),
        ),
        if (trailing != null) ...[
          const Spacer(),
          trailing!,
        ],
      ],
    );
  }
}

class _StatusDotLabel extends StatelessWidget {
  final Color color;
  final String label;

  const _StatusDotLabel({
    required this.color,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;

  const _StatTile({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.045),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.085),
          width: 0.85,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'PlusJakartaSans',
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
              color: AppColors.textPrimary,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'PlusJakartaSans',
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: Colors.white.withValues(alpha: 0.50),
            ),
          ),
        ],
      ),
    );
  }
}

class _GuaranteeRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool accentEmerald;

  const _GuaranteeRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.accentEmerald = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: accentEmerald
                ? AppColors.emerald.withValues(alpha: 0.12)
                : Colors.white.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: accentEmerald
                  ? AppColors.emerald.withValues(alpha: 0.28)
                  : Colors.white.withValues(alpha: 0.10),
              width: 0.85,
            ),
          ),
          child: Icon(
            icon,
            size: 16,
            color: accentEmerald ? AppColors.emerald : AppColors.textPrimary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 11.8,
                  height: 1.4,
                  color: Colors.white.withValues(alpha: 0.52),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
