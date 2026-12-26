import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_colors.dart';
import '../../state/vault_state.dart';
import '../screens/overview/manage_accounts_screen.dart';
import '../screens/transactions/manage_categories_screen.dart';

/// Slide-in Obsidian Liquid Glass drawer opened from the top-left 3-line menu
/// (or by swiping from the left edge of the screen).
class LedgrDrawer extends StatelessWidget {
  final VaultState vaultState;
  final VoidCallback onClose;

  const LedgrDrawer({
    super.key,
    required this.vaultState,
    required this.onClose,
  });

  void _showProvisionSheet(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String message,
    String? badge,
  }) {
    HapticFeedback.lightImpact();
    onClose();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.65),
      builder: (ctx) {
        final bottomSafe = MediaQuery.of(ctx).viewPadding.bottom;
        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
              child: Container(
                padding: EdgeInsets.fromLTRB(22, 14, 22, (bottomSafe > 16 ? bottomSafe : 16) + 8),
                decoration: BoxDecoration(
                  color: const Color(0xE60E1117),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                  border: Border.all(color: Colors.white.withOpacity(0.14), width: 1.0),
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
                    color: Colors.white.withOpacity(0.22),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.12),
                        width: 1,
                      ),
                    ),
                    child: Icon(icon, size: 20, color: AppColors.textPrimary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontFamily: 'PlusJakartaSans',
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (badge != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.emerald.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(100),
                        border: Border.all(
                          color: AppColors.emerald.withOpacity(0.35),
                          width: 0.8,
                        ),
                      ),
                      child: Text(
                        badge,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: AppColors.emerald,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                message,
                style: TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 13.5,
                  height: 1.5,
                  color: Colors.white.withOpacity(0.72),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: Material(
                  color: Colors.white.withOpacity(0.12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: Colors.white.withOpacity(0.18), width: 1),
                  ),
                  child: InkWell(
                    onTap: () => Navigator.of(ctx).pop(),
                    borderRadius: BorderRadius.circular(14),
                    child: const Center(
                      child: Text(
                        'Got it',
                        style: TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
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

  void _openManageAccounts(BuildContext context) {
    HapticFeedback.lightImpact();
    onClose();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ManageAccountsScreen(vaultState: vaultState),
      ),
    );
  }

  void _openManageCategories(BuildContext context, {required bool isIncome}) {
    HapticFeedback.lightImpact();
    onClose();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ManageCategoriesScreen(
          vaultState: vaultState,
          isIncome: isIncome,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = (MediaQuery.of(context).size.width * 0.80).clamp(270.0, 324.0);
    final isPrivate = vaultState.isPrivacyMode;

    return RepaintBoundary(
      child: Drawer(
        width: width,
        backgroundColor: Colors.transparent,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.horizontal(right: Radius.circular(28)),
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.horizontal(right: Radius.circular(28)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.horizontal(
                  right: Radius.circular(28),
                ),
                border: Border(
                  right: BorderSide(
                    color: Colors.white.withOpacity(0.14),
                    width: 1.0,
                  ),
                ),
                gradient: const LinearGradient(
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Drawer Profile Header (ready for future avatar picker & online mode)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 16, 18),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            padding: const EdgeInsets.all(2.5),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withOpacity(0.22),
                                width: 1.2,
                              ),
                            ),
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Colors.white.withOpacity(0.12),
                                    const Color(0xFF151921),
                                  ],
                                ),
                              ),
                              child: const Icon(
                                Icons.person_outline_rounded,
                                size: 22,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Ledgr Vault',
                                  style: TextStyle(
                                    fontFamily: 'PlusJakartaSans',
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.07),
                                    borderRadius: BorderRadius.circular(100),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.12),
                                      width: 0.8,
                                    ),
                                  ),
                                  child: const Text(
                                    'Offline mode',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    Divider(
                      color: Colors.white.withOpacity(0.08),
                      height: 1,
                      indent: 20,
                      endIndent: 20,
                    ),

                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
                        physics: const ClampingScrollPhysics(),
                        children: [
                          const _DrawerSectionLabel('ACCOUNT'),
                          _DrawerTile(
                            icon: Icons.account_circle_outlined,
                            label: 'View Account',
                            subtitle: 'Profile & sync status',
                            onTap: () => _showProvisionSheet(
                              context,
                              icon: Icons.account_circle_outlined,
                              title: 'View Account',
                              badge: 'Offline',
                              message:
                                  'You are currently using Ledgr in Offline Vault mode — all data stays on this device.\n\nA future Online Mode switch will appear here for cloud backup and cross-device sync.',
                            ),
                          ),
                          _DrawerTile(
                            icon: Icons.badge_outlined,
                            label: 'Edit Account',
                            subtitle: 'Name & 10 avatar styles',
                            onTap: () => _showProvisionSheet(
                              context,
                              icon: Icons.badge_outlined,
                              title: 'Edit Account',
                              badge: 'Coming next',
                              message:
                                  'Customize your display name and choose from 10 aesthetic generated avatars for the top-right slot.\n\nReady to hook up as soon as your Nano Banana 3 avatars are added to assets/images/.',
                            ),
                          ),

                          const SizedBox(height: 14),
                          const _DrawerSectionLabel('VAULT'),
                          _DrawerTile(
                            icon: Icons.account_balance_wallet_outlined,
                            label: 'Manage Accounts',
                            subtitle: '${vaultState.accounts.length}/20 active',
                            onTap: () => _openManageAccounts(context),
                          ),
                          _DrawerTile(
                            icon: Icons.label_outline_rounded,
                            label: 'Expense Categories',
                            subtitle: '${vaultState.expenseCategories.length}/20 used',
                            onTap: () => _openManageCategories(
                              context,
                              isIncome: false,
                            ),
                          ),
                          _DrawerTile(
                            icon: Icons.savings_outlined,
                            label: 'Income Categories',
                            subtitle: '${vaultState.incomeCategories.length}/20 used',
                            onTap: () => _openManageCategories(
                              context,
                              isIncome: true,
                            ),
                          ),

                          const SizedBox(height: 14),
                          const _DrawerSectionLabel('PREFERENCES'),
                          _DrawerTile(
                            icon: isPrivate
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            label: 'Hidden Mode',
                            subtitle: isPrivate ? 'Balances masked' : 'Balances visible',
                            trailing: Switch.adaptive(
                              value: isPrivate,
                              activeColor: AppColors.emerald,
                              onChanged: (_) {
                                HapticFeedback.selectionClick();
                                vaultState.togglePrivacyMode();
                              },
                            ),
                            onTap: () {
                              HapticFeedback.selectionClick();
                              vaultState.togglePrivacyMode();
                            },
                          ),
                          _DrawerTile(
                            icon: Icons.settings_outlined,
                            label: 'Settings',
                            subtitle: 'Currency, backup, offline/online mode',
                            onTap: () => _showProvisionSheet(
                              context,
                              icon: Icons.settings_outlined,
                              title: 'Settings',
                              badge: 'Provision',
                              message:
                                  'This screen will hold Currency, Export / Backup, App Lock, and the optional Offline ↔ Online Mode toggle.',
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Quiet Footer
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                      child: Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.emerald,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'LEDGR · LOCAL VAULT',
                            style: TextStyle(
                              fontFamily: 'PlusJakartaSans',
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.0,
                              color: Colors.white.withOpacity(0.45),
                            ),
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
      ),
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
          color: Colors.white.withOpacity(0.38),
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
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.09),
                      width: 0.8,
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
                        style: const TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style: TextStyle(
                            fontFamily: 'PlusJakartaSans',
                            fontSize: 11.5,
                            color: Colors.white.withOpacity(0.50),
                          ),
                        ),
                    ],
                  ),
                ),
                trailing ??
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: Colors.white.withOpacity(0.28),
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
