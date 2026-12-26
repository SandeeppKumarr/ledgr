import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../state/vault_state.dart';
import '../../transactions/manage_categories_screen.dart';
import '../../transactions/widgets/category_selector_bar.dart';

class AddBudgetSheet extends StatefulWidget {
  final VaultState vaultState;
  final Future<bool> Function(String name, String category, int limitCents) onSave;
  final VoidCallback? onClose;
  final bool isEmbedded;

  const AddBudgetSheet({
    super.key,
    required this.vaultState,
    required this.onSave,
    this.onClose,
    this.isEmbedded = false,
  });

  @override
  State<AddBudgetSheet> createState() => _AddBudgetSheetState();
}

class _AddBudgetSheetState extends State<AddBudgetSheet> {
  final _nameController = TextEditingController();
  final _limitController = TextEditingController();
  late String _selectedCategory;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final cats = widget.vaultState.expenseCategories;
    _selectedCategory = cats.isNotEmpty ? cats.first : '🍔 Food';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _limitController.dispose();
    super.dispose();
  }

  void _openManageCategories() {
    HapticFeedback.lightImpact();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ManageCategoriesScreen(
          vaultState: widget.vaultState,
          isIncome: false,
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    final limitText = _limitController.text.replaceAll(',', '').trim();
    final dollars = double.tryParse(limitText) ?? 0.0;
    if (dollars <= 0) {
      HapticFeedback.vibrate();
      return;
    }

    setState(() => _isSubmitting = true);
    HapticFeedback.heavyImpact();

    final limitCents = (dollars * 100).round();
    final catClean = CategorySelectorBar.stripLeadingEmoji(_selectedCategory);
    final success = await widget.onSave(
      name.isNotEmpty ? name : catClean,
      catClean,
      limitCents,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);
    if (success) {
      if (widget.isEmbedded) {
        widget.onClose?.call();
      } else {
        Navigator.of(context).pop();
      }
    }
  }

  Widget _buildContent(BuildContext context) {
    final accentColor = widget.vaultState.getCategoryColor(_selectedCategory);

    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      padding: EdgeInsets.only(
        bottom: widget.isEmbedded
            ? 14
            : MediaQuery.of(context).viewInsets.bottom + 20,
        left: 16,
        right: 16,
        top: 4,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Drag Indicator
          Center(
            child: Container(
              width: 38,
              height: 4,
              margin: const EdgeInsets.only(top: 4, bottom: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.28),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),

          const Text(
            'Set Category Budget',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
              color: AppColors.textPrimary,
              fontFamily: 'PlusJakartaSans',
            ),
          ),
          const SizedBox(height: 12),

          // 1. Budget Name (Frosted Obsidian Input Well)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.12),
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
                    textCapitalization: TextCapitalization.words,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                    cursorColor: AppColors.textPrimary,
                    decoration: InputDecoration(
                      hintText: 'Budget Name (e.g. Monthly Dining)',
                      hintStyle: TextStyle(
                        color: Colors.white.withValues(alpha: 0.42),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w400,
                      ),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 2. Category Selector Header (with Manage Categories icon) + Bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'CATEGORY',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                  color: AppColors.textSecondary,
                ),
              ),
              GestureDetector(
                onTap: _openManageCategories,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Icon(
                    Icons.edit_rounded,
                    size: 15,
                    color: Colors.white.withValues(alpha: 0.72),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          CategorySelectorBar(
            vaultState: widget.vaultState,
            selectedCategory: _selectedCategory,
            accentColor: accentColor,
            onCategorySelected: (cat) {
              HapticFeedback.selectionClick();
              setState(() => _selectedCategory = cat);
            },
          ),
          const SizedBox(height: 12),

          // 3. Monthly Limit Header + Frosted Obsidian Input Well
          const Text(
            'MONTHLY LIMIT',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.12),
                width: 1.0,
              ),
            ),
            child: Row(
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
                    controller: _limitController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.8,
                      fontFamily: 'PlusJakartaSans',
                    ),
                    cursorColor: AppColors.textPrimary,
                    decoration: InputDecoration(
                      hintText: '0.00',
                      hintStyle: TextStyle(
                        color: Colors.white.withValues(alpha: 0.36),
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
          ),
          const SizedBox(height: 14),

          // 4. Action Button (Crisp frosted obsidian with calm emerald save cue)
          GestureDetector(
            onTap: _isSubmitting ? () {} : _submit,
            child: Container(
              height: 46,
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.emerald.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.emerald.withValues(alpha: 0.42),
                  width: 1.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.28),
                    blurRadius: 10,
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
                          color: AppColors.textPrimary,
                        ),
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_rounded,
                            color: AppColors.emerald,
                            size: 18,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Save Budget',
                            style: TextStyle(
                              color: AppColors.textPrimary,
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
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isEmbedded) {
      return _buildContent(context);
    }

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xEB0E1117),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: 0.14), width: 1.0),
        ),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: _buildContent(context),
        ),
      ),
    );
  }
}
