import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../state/vault_state.dart';

class AddAccountSheet extends StatefulWidget {
  final VaultState vaultState;
  final VoidCallback? onClose;
  final bool isEmbedded;

  const AddAccountSheet({
    super.key,
    required this.vaultState,
    this.onClose,
    this.isEmbedded = false,
  });

  @override
  State<AddAccountSheet> createState() => _AddAccountSheetState();
}

class _AddAccountSheetState extends State<AddAccountSheet> {
  final _nameController = TextEditingController();
  final _balanceController = TextEditingController();

  String _selectedType = 'BANK';
  bool _isSubmitting = false;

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

    final success = await widget.vaultState.createAccount(
      name: name,
      accountType: _selectedType,
      balanceCents: balanceCents,
      currency: 'USD',
      subtitle: '',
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

  void _handleClose() {
    HapticFeedback.lightImpact();
    if (widget.onClose != null) {
      widget.onClose!();
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedInfo = _accountTypes.firstWhere(
      (t) => t['type'] == _selectedType,
      orElse: () => _accountTypes.first,
    );
    final accentColor = selectedInfo['color'] as Color;

    final content = SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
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

          // Header Row with Title and Dismiss
          Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'New Account',
                      style: TextStyle(
                        fontSize: 18.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                        color: Colors.white,
                        fontFamily: 'PlusJakartaSans',
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      'Add a balance to your offline vault',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withOpacity(0.92),
                        fontFamily: 'PlusJakartaSans',
                      ),
                    ),
                  ],
                ),
                GestureDetector(
                  onTap: _handleClose,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.20),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withOpacity(0.35),
                        width: 0.8,
                      ),
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                ),
              ],
            ),
          const SizedBox(height: 10),

          // 1. Account Type (Liquid Glass Morphing Segmented Capsule)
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
          LayoutBuilder(
            builder: (context, constraints) {
              final selectedIndex = _accountTypes
                  .indexWhere((t) => t['type'] == _selectedType)
                  .clamp(0, _accountTypes.length - 1);
              final activeColor = _accountTypes[selectedIndex]['color'] as Color;
              final totalWidth = constraints.maxWidth;
              final segmentWidth = (totalWidth - 6.0) / _accountTypes.length;

              return Container(
                height: 38,
                padding: const EdgeInsets.all(3.0),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.12),
                    width: 1.0,
                  ),
                ),
                child: Stack(
                  children: [
                    // Fluid sliding liquid glass capsule indicator
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutCubic,
                      left: selectedIndex * segmentWidth,
                      top: 0,
                      bottom: 0,
                      width: segmentWidth,
                      child: Container(
                        decoration: BoxDecoration(
                          color: activeColor.withOpacity(0.24),
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(
                            color: activeColor.withOpacity(0.90),
                            width: 1.4,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: activeColor.withOpacity(0.35),
                              blurRadius: 10,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Segments row
                    Row(
                      children: List.generate(_accountTypes.length, (index) {
                        final item = _accountTypes[index];
                        final isSelected = index == selectedIndex;
                        final itemColor = item['color'] as Color;

                        return Expanded(
                          child: GestureDetector(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _selectedType = item['type'] as String);
                            },
                            behavior: HitTestBehavior.opaque,
                            child: Center(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    item['icon'] as IconData,
                                    size: 13,
                                    color: isSelected
                                        ? itemColor
                                        : Colors.white.withOpacity(0.65),
                                  ),
                                  const SizedBox(width: 3),
                                  Flexible(
                                    child: Text(
                                      item['shortLabel'] as String,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: isSelected
                                            ? FontWeight.w800
                                            : FontWeight.w600,
                                        color: isSelected
                                            ? Colors.white
                                            : Colors.white.withOpacity(0.70),
                                        letterSpacing: -0.2,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              );
            },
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
                  'STARTING BALANCE',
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
          const SizedBox(height: 12),

          // 4. Action Button: Translucent Glass Button with Accent Border & Glow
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
                          const Icon(
                            Icons.add_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Create ${selectedInfo['label']} Account',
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
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        child: content,
      );
    }

    return Padding(
      padding: EdgeInsets.only(
        left: 14,
        right: 14,
        top: 14,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          gradient: AppGradients.specularBorder,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.60),
              blurRadius: 40,
              offset: const Offset(0, 16),
            ),
          ],
        ),
        padding: const EdgeInsets.all(1.2),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(29),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
            child: Container(
              color: const Color(0x650D111E),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}
