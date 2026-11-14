import '../../../../domain/models/models.dart';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../state/vault_state.dart';

class AddAccountSheet extends StatefulWidget {
  final VaultState vaultState;
  final VoidCallback? onClose;
  final bool isEmbedded;
  final Account? initialAccount;

  const AddAccountSheet({
    super.key,
    required this.vaultState,
    this.onClose,
    this.isEmbedded = false,
    this.initialAccount,
  });

  @override
  State<AddAccountSheet> createState() => _AddAccountSheetState();
}

class _AddAccountSheetState extends State<AddAccountSheet> {
  final _nameController = TextEditingController();
  final _balanceController = TextEditingController();
  final _subtitleController = TextEditingController();

  static const List<Color> _accountColors = [
    AppColors.cyan,
    AppColors.emerald,
    AppColors.coral,
    AppColors.amber,
    AppColors.purple,
  ];

  String _selectedType = 'BANK';
  int _selectedColorValue = 0xFF00F2FE;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _populateFromAccount(widget.initialAccount);
  }

  @override
  void didUpdateWidget(AddAccountSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialAccount != oldWidget.initialAccount) {
      _populateFromAccount(widget.initialAccount);
    }
  }

  void _populateFromAccount(Account? acc) {
    if (acc != null) {
      _nameController.text = acc.name;
      final dollars = acc.openingBalanceCents / 100.0;
      _balanceController.text = dollars.toStringAsFixed(2);
      _subtitleController.text = acc.subtitle;
      _selectedType = acc.accountType;
      _selectedColorValue = acc.colorValue;
    } else {
      _nameController.clear();
      _balanceController.clear();
      _subtitleController.clear();
      _selectedType = 'BANK';
      _selectedColorValue = _accountColors.first.value;
    }
  }

  static const List<Map<String, dynamic>> _accountTypes = [
    {
      'type': 'BANK',
      'label': 'Checking',
      'shortLabel': 'Checking',
      'icon': Icons.account_balance_rounded,
      'color': AppColors.cyan,
    },
    {
      'type': 'HIGH_YIELD',
      'label': 'Savings',
      'shortLabel': 'Savings',
      'icon': Icons.savings_rounded,
      'color': AppColors.emerald,
    },
    {
      'type': 'CREDIT',
      'label': 'Credit Card',
      'shortLabel': 'Credit',
      'icon': Icons.credit_card_rounded,
      'color': AppColors.coral,
    },
    {
      'type': 'CASH',
      'label': 'Cash Wallet',
      'shortLabel': 'Cash',
      'icon': Icons.account_balance_wallet_rounded,
      'color': AppColors.amber,
    },
    {
      'type': 'INVESTMENT',
      'label': 'Investment',
      'shortLabel': 'Invest',
      'icon': Icons.trending_up_rounded,
      'color': AppColors.purple,
    },
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _balanceController.dispose();
    _subtitleController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      HapticFeedback.vibrate();
      return;
    }

    final balanceText = _balanceController.text.replaceAll(',', '').trim();
    final balanceDollars = double.tryParse(balanceText) ?? 0.0;
    final balanceCents = (balanceDollars * 100).round();

    setState(() => _isSubmitting = true);
    HapticFeedback.heavyImpact();

    final subtitleText = _subtitleController.text.trim();
    final bool isEditing = widget.initialAccount != null;
    final success = isEditing
        ? await widget.vaultState.updateAccount(
            id: widget.initialAccount!.id,
            name: name,
            accountType: _selectedType,
            openingBalanceCents: balanceCents,
            colorValue: _selectedColorValue,
            subtitle: subtitleText,
          )
        : await widget.vaultState.createAccount(
            name: name,
            accountType: _selectedType,
            openingBalanceCents: balanceCents,
            currency: 'USD',
            subtitle: subtitleText,
            colorValue: _selectedColorValue,
          );

    if (mounted) {
      setState(() => _isSubmitting = false);
      if (success) {
        if (widget.onClose != null) {
          widget.onClose!();
        } else {
          Navigator.of(context).pop();
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedInfo = _accountTypes.firstWhere(
      (t) => t['type'] == _selectedType,
      orElse: () => _accountTypes.first,
    );
    final accentColor = Color(_selectedColorValue);

    final content = SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Drag Indicator
          Container(
            width: double.infinity,
            padding: const EdgeInsets.only(top: 4, bottom: 6),
            child: Center(
              child: Container(
                width: 40,
                height: 4.5,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.60),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
          const SizedBox(height: 2),

          // Header: Clean Title
          Text(
            widget.initialAccount != null ? 'Edit Account' : 'Add Account',
            style: const TextStyle(
              fontSize: 18.5,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: Colors.white,
              fontFamily: 'PlusJakartaSans',
            ),
          ),
          const SizedBox(height: 10),

          // 1. Account Type (Navbar-style GlassTabBar with draggable pill & spring physics)
          Text(
            'ACCOUNT TYPE',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: Colors.white.withOpacity(0.90),
            ),
          ),
          const SizedBox(height: 6),
          Container(
            height: 52,
            decoration: BoxDecoration(
              color: const Color(0x0DFFFFFF),
              borderRadius: BorderRadius.circular(16),
            ),
            child: GlassTabBar.bottom(
                selectedIndex: _accountTypes
                    .indexWhere((t) => t['type'] == _selectedType)
                    .clamp(0, _accountTypes.length - 1),
                onTabSelected: (index) {
                  HapticFeedback.selectionClick();
                  setState(() => _selectedType = _accountTypes[index]['type'] as String);
                },
                horizontalPadding: 0,
                verticalPadding: 0,
                barHeight: 52,
                barBorderRadius: 16,
                settings: const LiquidGlassSettings(
                  glassColor: Color(0x0AFFFFFF),
                  thickness: 24,
                  blur: 1.5,
                  chromaticAberration: 0.015,
                  saturation: 1.6,
                  lightIntensity: 0.15,
                  ambientStrength: 0.2,
                ),
                indicatorColor: const Color(0x38FFFFFF),
                indicatorSettings: const LiquidGlassSettings(
                  glassColor: Color(0x40FFFFFF),
                  thickness: 24,
                  blur: 2.0,
                  chromaticAberration: 0.01,
                  lightIntensity: 0.40,
                  ambientStrength: 0.35,
                ),
                quality: GlassQuality.premium,
                backgroundQuality: GlassQuality.premium,
                springDescription: GlassSpring.snappy(
                  duration: const Duration(milliseconds: 550),
                ),
                selectedIconColor: Colors.white,
                unselectedIconColor: const Color(0xFF8E93A2),
                selectedLabelColor: Colors.white,
                unselectedLabelColor: const Color(0xFF8E93A2),
                labelFontSize: 9.5,
                iconSize: 19.0,
                iconLabelSpacing: 3.0,
                selectedLabelStyle: const TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'PlusJakartaSans',
                  letterSpacing: -0.2,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w500,
                  fontFamily: 'PlusJakartaSans',
                  letterSpacing: -0.2,
                ),
                tabs: _accountTypes.map((item) {
                  return GlassTab(
                    icon: Icon(item['icon'] as IconData),
                    label: item['shortLabel'] as String,
                  );
                }).toList(),
              ),
          ),
          const SizedBox(height: 10),

          // 2. Starting Balance (Hero Glass Well)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: Colors.white.withOpacity(0.22),
                width: 1.0,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'OPENING BALANCE',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: Colors.white.withOpacity(0.90),
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      '\$',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: accentColor,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: TextField(
                        controller: _balanceController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.8,
                          fontFamily: 'PlusJakartaSans',
                        ),
                        cursorColor: accentColor,
                        decoration: InputDecoration(
                          hintText: '0.00',
                          hintStyle: TextStyle(
                            color: Colors.white.withOpacity(0.55),
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // 3. Account Nickname / Name (Glass Input Well)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: Colors.white.withOpacity(0.22),
                width: 1.0,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.bookmark_outline_rounded,
                  color: accentColor,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _nameController,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                    cursorColor: accentColor,
                    decoration: InputDecoration(
                      hintText: 'Account Nickname (e.g. Chase Main)',
                      hintStyle: TextStyle(
                        color: Colors.white.withOpacity(0.55),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w400,
                      ),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // 3b. Optional Note / Last 4 (Glass Input Well)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.22),
                width: 1.0,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.tag_rounded,
                  color: accentColor,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _subtitleController,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                    cursorColor: accentColor,
                    decoration: InputDecoration(
                      hintText: 'Note / Last 4 (optional, e.g. •••• 4821)',
                      hintStyle: TextStyle(
                        color: Colors.white.withValues(alpha: 0.55),
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                      ),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 9),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // 4. Account Color (Curated Obsidian Liquid Glass Palette)
          Text(
            'ACCOUNT COLOR',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: Colors.white.withOpacity(0.90),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: _accountColors.map((color) {
              final isSelected = color.value == _selectedColorValue;
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _selectedColorValue = color.value);
                },
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color.withOpacity(isSelected ? 0.34 : 0.18),
                    border: Border.all(
                      color: isSelected
                          ? Colors.white.withOpacity(0.92)
                          : color.withOpacity(0.65),
                      width: isSelected ? 2.0 : 1.2,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: color.withOpacity(0.45),
                              blurRadius: 10,
                              spreadRadius: 1,
                            ),
                          ]
                        : null,
                  ),
                  child: Center(
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: color,
                      ),
                      child: isSelected
                          ? const Icon(
                              Icons.check_rounded,
                              size: 13,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),

          // 5. Action Button: Translucent Glass Button with Accent Border & Glow
          GestureDetector(
            onTap: _isSubmitting ? () {} : _submit,
            child: Container(
              height: 44,
              width: double.infinity,
              decoration: BoxDecoration(
                color: accentColor.withOpacity(0.22),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: accentColor.withOpacity(0.85),
                  width: 1.4,
                ),
                boxShadow: [
                  BoxShadow(
                    color: accentColor.withOpacity(0.30),
                    blurRadius: 12,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Center(
                child: _isSubmitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.0,
                          color: Colors.white,
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            widget.initialAccount != null ? Icons.check_rounded : Icons.add_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            widget.initialAccount != null
                                ? 'Save Changes'
                                : 'Add ${selectedInfo['label']} Account',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              fontFamily: 'PlusJakartaSans',
                              letterSpacing: -0.2,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );

    if (widget.isEmbedded) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
        child: content,
      );
    }

    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.40),
              blurRadius: 24,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            children: [
              Positioned.fill(
                child: AdaptiveLiquidGlassLayer(
                  settings: const LiquidGlassSettings(
                    glassColor: Color(0x0AFFFFFF),
                    thickness: 24,
                    blur: 1.5,
                    chromaticAberration: 0.015,
                    saturation: 1.6,
                    lightIntensity: 0.15,
                    ambientStrength: 0.2,
                  ),
                  quality: GlassQuality.premium,
                  child: AdaptiveGlass.grouped(
                    shape: const LiquidRoundedRectangle(borderRadius: 24),
                    quality: GlassQuality.premium,
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                child: content,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
