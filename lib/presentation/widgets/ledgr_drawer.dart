import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_colors.dart';
import '../../state/vault_state.dart';
import '../screens/overview/manage_accounts_screen.dart';
import '../screens/settings/profile_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/settings/widgets/edit_profile_sheet.dart';
import '../screens/transactions/manage_categories_screen.dart';
import 'ledgr_avatar.dart';

/// Slide-in Anodized Titanium frosted obsidian drawer opened from the top-left
/// menu button (or by swiping from the left edge).
class LedgrDrawer extends StatelessWidget {
  final VaultState vaultState;
  final VoidCallback onClose;

  const LedgrDrawer({
    super.key,
    required this.vaultState,
    required this.onClose,
  });

  void _hapticLight() {
    if (vaultState.hapticsEnabled) {
      HapticFeedback.lightImpact();
    }
  }

  void _hapticSelection() {
    if (vaultState.hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
  }

  void _pushScreen(BuildContext context, Widget screen) {
    _hapticLight();
    final navigator = Navigator.of(context);
    onClose();
    navigator.push(MaterialPageRoute(builder: (_) => screen));
  }

  void _openEditProfile(BuildContext context) {
    _hapticLight();
    final navigator = Navigator.of(context);
    final rootContext = navigator.context;
    onClose();
    EditProfileSheet.show(rootContext, vaultState);
  }

  @override
  Widget build(BuildContext context) {
    final width = (MediaQuery.of(context).size.width * 0.80).clamp(270.0, 324.0);

    return RepaintBoundary(
      child: Drawer(
        width: width,
        backgroundColor: Colors.transparent,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.horizontal(right: Radius.circular(28)),
        ),
        child: ClipRRect(
          borderRadius:
              const BorderRadius.horizontal(right: Radius.circular(28)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.horizontal(
                  right: Radius.circular(28),
                ),
                border: Border(
                  right: BorderSide(
                    color: AppColors.glassBorderLight,
                    width: 1.0,
                  ),
                ),
                gradient: AppColors.isLight
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xF5FBF8F3),
                          Color(0xF5F5F1E9),
                          Color(0xF8EFE9DF),
                        ],
                        stops: [0.0, 0.45, 1.0],
                      )
                    : const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xDE131720),
                          Color(0xE60F1218),
                          Color(0xEE0B0E14),
                        ],
                        stops: [0.0, 0.42, 1.0],
                      ),
              ),
              child: SafeArea(
                child: AnimatedBuilder(
                  animation: vaultState,
                  builder: (context, _) {
                    final isPrivate = vaultState.isPrivacyMode;
                    final safeAvatar = vaultState.avatarIndex
                        .clamp(0, LedgrAvatar.count - 1);
                    final emblemName = LedgrAvatar.names[safeAvatar];
                    final activeAccounts = vaultState.accounts.length;
                    final entryCount =
                        vaultState.summary?.recentTransactions.length ?? 0;
                    final budgetCount = vaultState.summary?.budgets.length ?? 0;
                    final expCount = vaultState.expenseCategories.length;
                    final incCount = vaultState.incomeCategories.length;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Top Profile Card
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                          child: Material(
                            color: AppColors.ink(0.04),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                              side: BorderSide(
                                color: AppColors.ink(0.09),
                                width: 0.9,
                              ),
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: () => _pushScreen(
                                context,
                                ProfileScreen(vaultState: vaultState),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  12,
                                  12,
                                  10,
                                  12,
                                ),
                                child: Row(
                                  children: [
                                    LedgrAvatar(
                                      index: safeAvatar,
                                      size: 50,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            vaultState.displayName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontFamily: 'PlusJakartaSans',
                                              fontSize: 15.5,
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: -0.2,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 5),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 2.5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.white
                                                  .withValues(alpha: 0.06),
                                              borderRadius:
                                                  BorderRadius.circular(100),
                                              border: Border.all(
                                                color: Colors.white
                                                    .withValues(alpha: 0.11),
                                                width: 0.8,
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Container(
                                                  width: 5.5,
                                                  height: 5.5,
                                                  decoration:
                                                      BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    color: AppColors.emerald,
                                                  ),
                                                ),
                                                const SizedBox(width: 5.5),
                                                Text(
                                                  'Offline Vault',
                                                  style: TextStyle(
                                                    fontFamily:
                                                        'PlusJakartaSans',
                                                    fontSize: 10.2,
                                                    fontWeight: FontWeight.w600,
                                                    color:
                                                        AppColors.textSecondary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      size: 18,
                                      color:
                                          AppColors.ink(0.34),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),

                        // Compact Vault Pulse Strip
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: AppColors.ink(0.045),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppColors.ink(0.09),
                                width: 0.85,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: _PulseStat(
                                    label: 'Accounts',
                                    value: '$activeAccounts',
                                  ),
                                ),
                                _PulseDivider(),
                                Expanded(
                                  child: _PulseStat(
                                    label: 'Entries',
                                    value: '$entryCount',
                                  ),
                                ),
                                _PulseDivider(),
                                Expanded(
                                  child: _PulseStat(
                                    label: 'Budgets',
                                    value: '$budgetCount',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        Divider(
                          color: AppColors.ink(0.07),
                          height: 1,
                          indent: 18,
                          endIndent: 18,
                        ),

                        Expanded(
                          child: ListView(
                            padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
                            physics: const ClampingScrollPhysics(),
                            children: [
                              const _DrawerSectionLabel('ACCOUNT'),
                              _DrawerTile(
                                icon: Icons.account_circle_outlined,
                                label: 'View Account',
                                subtitle: 'Profile, mode & vault stats',
                                onTap: () => _pushScreen(
                                  context,
                                  ProfileScreen(vaultState: vaultState),
                                ),
                              ),
                              _DrawerTile(
                                icon: Icons.badge_outlined,
                                label: 'Edit Profile & Avatar',
                                subtitle: '$emblemName · 10 emblem styles',
                                onTap: () => _openEditProfile(context),
                              ),
                              const SizedBox(height: 14),
                              const _DrawerSectionLabel('VAULT'),
                              _DrawerTile(
                                icon: Icons.account_balance_wallet_outlined,
                                label: 'Manage Accounts',
                                subtitle: '$activeAccounts/20 active',
                                onTap: () => _pushScreen(
                                  context,
                                  ManageAccountsScreen(vaultState: vaultState),
                                ),
                              ),
                              _DrawerTile(
                                icon: Icons.label_outline_rounded,
                                label: 'Expense Categories',
                                subtitle: '$expCount/20 used',
                                onTap: () => _pushScreen(
                                  context,
                                  ManageCategoriesScreen(
                                    vaultState: vaultState,
                                    isIncome: false,
                                  ),
                                ),
                              ),
                              _DrawerTile(
                                icon: Icons.savings_outlined,
                                label: 'Income Categories',
                                subtitle: '$incCount/20 used',
                                onTap: () => _pushScreen(
                                  context,
                                  ManageCategoriesScreen(
                                    vaultState: vaultState,
                                    isIncome: true,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              const _DrawerSectionLabel('PREFERENCES'),
                              _DrawerTile(
                                icon: isPrivate
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                label: 'Hidden Mode',
                                subtitle: isPrivate
                                    ? 'Overview balances masked'
                                    : 'Overview balances visible',
                                trailing: Switch.adaptive(
                                  value: isPrivate,
                                  activeTrackColor:
                                      AppColors.emerald.withValues(alpha: 0.45),
                                  activeThumbColor: AppColors.emerald,
                                  onChanged: (_) {
                                    _hapticSelection();
                                    vaultState.togglePrivacyMode();
                                  },
                                ),
                                onTap: () {
                                  _hapticSelection();
                                  vaultState.togglePrivacyMode();
                                },
                              ),
                              _DrawerTile(
                                icon: vaultState.isLightMode
                                    ? Icons.light_mode_rounded
                                    : Icons.dark_mode_rounded,
                                label: 'Paper Light Mode',
                                subtitle: vaultState.isLightMode
                                    ? 'Warm archival paper theme'
                                    : 'Anodized titanium dark theme',
                                trailing: Switch.adaptive(
                                  value: vaultState.isLightMode,
                                  activeTrackColor:
                                      AppColors.emerald.withValues(alpha: 0.45),
                                  activeThumbColor: AppColors.emerald,
                                  onChanged: (_) {
                                    _hapticSelection();
                                    vaultState.toggleLightMode();
                                  },
                                ),
                                onTap: () {
                                  _hapticSelection();
                                  vaultState.toggleLightMode();
                                },
                              ),
                              _DrawerTile(
                                icon: Icons.settings_outlined,
                                label: 'Settings',
                                subtitle: 'Display, currency, backup & mode',
                                onTap: () => _pushScreen(
                                  context,
                                  SettingsScreen(vaultState: vaultState),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Quiet Footer
                        Divider(
                          color: AppColors.ink(0.06),
                          height: 1,
                          indent: 18,
                          endIndent: 18,
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                          child: Row(
                            children: [
                              Image.asset(
                                AppColors.isLight
                                    ? 'assets/images/ledgr_lockup_light_mode.png'
                                    : 'assets/images/ledgr_lockup_dark_mode.png',
                                height: 15,
                                fit: BoxFit.contain,
                                filterQuality: FilterQuality.medium,
                                semanticLabel: 'Ledgr',
                              ),
                              const SizedBox(width: 8),
                              Container(
                                width: 5,
                                height: 5,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppColors.emerald,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'LOCAL VAULT · v1.0.0',
                                style: TextStyle(
                                  fontFamily: 'PlusJakartaSans',
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.9,
                                  color: AppColors.ink(0.44),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PulseStat extends StatelessWidget {
  final String label;
  final String value;

  const _PulseStat({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 1.5),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontSize: 10,
            fontWeight: FontWeight.w500,
            color: AppColors.ink(0.48),
          ),
        ),
      ],
    );
  }
}

class _PulseDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 24,
      color: AppColors.ink(0.08),
    );
  }
}

class _DrawerSectionLabel extends StatelessWidget {
  final String text;
  const _DrawerSectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 6),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: 'PlusJakartaSans',
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
          color: AppColors.ink(0.38),
        ),
      ),
    );
  }
}

class _DrawerTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback onTap;

  const _DrawerTile({
    required this.icon,
    required this.label,
    this.subtitle,
    this.trailing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9.5),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.ink(0.06),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.ink(0.10),
                      width: 0.85,
                    ),
                  ),
                  child: Icon(
                    icon,
                    size: 18,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontSize: 13.8,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'PlusJakartaSans',
                            fontSize: 11.3,
                            color: AppColors.ink(0.48),
                          ),
                        ),
                    ],
                  ),
                ),
                trailing ??
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: AppColors.ink(0.28),
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
