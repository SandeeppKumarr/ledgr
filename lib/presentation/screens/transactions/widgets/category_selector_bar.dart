import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../state/vault_state.dart';

class CategorySelectorBar extends StatefulWidget {
  final VaultState vaultState;
  final String selectedCategory;
  final ValueChanged<String> onCategorySelected;
  final Color accentColor;
  final bool isIncome;

  const CategorySelectorBar({
    super.key,
    required this.vaultState,
    required this.selectedCategory,
    required this.onCategorySelected,
    this.accentColor = AppColors.cyan,
    this.isIncome = false,
  });

  @override
  State<CategorySelectorBar> createState() => _CategorySelectorBarState();
}

class _CategorySelectorBarState extends State<CategorySelectorBar> {
  bool _isAddingCustom = false;
  final _customCategoryController = TextEditingController();

  static IconData _getCategoryIcon(String cat) {
    final lower = cat.toLowerCase();
    if (lower.contains('dining') || lower.contains('food') || lower.contains('restaurant')) {
      return Icons.restaurant_rounded;
    }
    if (lower.contains('grocer')) return Icons.shopping_cart_rounded;
    if (lower.contains('hous') || lower.contains('rent')) return Icons.home_rounded;
    if (lower.contains('tech') || lower.contains('gadget') || lower.contains('software')) {
      return Icons.devices_rounded;
    }
    if (lower.contains('travel') || lower.contains('transit') || lower.contains('flight')) {
      return Icons.flight_takeoff_rounded;
    }
    if (lower.contains('entertain') || lower.contains('movie') || lower.contains('music')) {
      return Icons.movie_outlined;
    }
    if (lower.contains('shop') || lower.contains('cloth')) return Icons.shopping_bag_outlined;
    if (lower.contains('health') || lower.contains('med') || lower.contains('gym')) {
      return Icons.favorite_border_rounded;
    }
    if (lower.contains('util') || lower.contains('bill') || lower.contains('power')) {
      return Icons.bolt_rounded;
    }
    if (lower.contains('salary') || lower.contains('paycheck') || lower.contains('wage')) {
      return Icons.account_balance_wallet_outlined;
    }
    if (lower.contains('freelance') || lower.contains('side') || lower.contains('client')) {
      return Icons.work_outline_rounded;
    }
    if (lower.contains('invest') || lower.contains('dividend') || lower.contains('stock')) {
      return Icons.trending_up_rounded;
    }
    if (lower.contains('transfer')) return Icons.swap_horiz_rounded;
    return Icons.label_outline_rounded;
  }

  void _submitCustomCategory() async {
    final name = _customCategoryController.text.trim();
    if (name.isEmpty) {
      setState(() => _isAddingCustom = false);
      return;
    }
    HapticFeedback.mediumImpact();
    final success = widget.isIncome
        ? await widget.vaultState.addIncomeCategory(name)
        : await widget.vaultState.addExpenseCategory(name);
    if (mounted) {
      if (success) {
        widget.onCategorySelected(name[0].toUpperCase() + name.substring(1));
        _customCategoryController.clear();
        setState(() => _isAddingCustom = false);
      } else {
        HapticFeedback.vibrate();
      }
    }
  }

  @override
  void dispose() {
    _customCategoryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categories = widget.isIncome
        ? widget.vaultState.incomeCategories
        : widget.vaultState.expenseCategories;
    final canAddMore = categories.length < 20;

    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        children: [
          // Inline custom category input or "+ New" button
          if (_isAddingCustom) ...[
            Container(
              width: 145,
              height: 36,
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: widget.accentColor.withOpacity(0.18),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: widget.accentColor.withOpacity(0.80),
                  width: 1.2,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _customCategoryController,
                      autofocus: true,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'PlusJakartaSans',
                      ),
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        hintText: 'Category...',
                        hintStyle: TextStyle(
                          color: Colors.white.withOpacity(0.50),
                          fontSize: 12,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                      onSubmitted: (_) => _submitCustomCategory(),
                    ),
                  ),
                  GestureDetector(
                    onTap: _submitCustomCategory,
                    child: Icon(Icons.check_rounded, color: widget.accentColor, size: 18),
                  ),
                  const SizedBox(width: 4),
                  GestureDetector(
                    onTap: () => setState(() => _isAddingCustom = false),
                    child: Icon(Icons.close_rounded, color: Colors.white.withOpacity(0.6), size: 16),
                  ),
                ],
              ),
            ),
          ] else if (canAddMore) ...[
            GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _isAddingCustom = true);
              },
              behavior: HitTestBehavior.opaque,
              child: Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.20),
                    width: 0.9,
                  ),
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.add_rounded,
                      color: widget.accentColor,
                      size: 15,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'New (${categories.length}/20)',
                      style: TextStyle(
                        color: widget.accentColor,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'PlusJakartaSans',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          // Categories list
          ...categories.map((cat) {
            final isSelected = cat.toLowerCase() == widget.selectedCategory.toLowerCase();
            return GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                widget.onCategorySelected(cat);
              },
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 11),
                decoration: BoxDecoration(
                  color: isSelected
                      ? widget.accentColor.withOpacity(0.22)
                      : Colors.white.withOpacity(0.07),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected
                        ? widget.accentColor.withOpacity(0.85)
                        : Colors.white.withOpacity(0.12),
                    width: isSelected ? 1.2 : 0.8,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: widget.accentColor.withOpacity(0.25),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _getCategoryIcon(cat),
                      size: 14,
                      color: isSelected ? widget.accentColor : Colors.white.withOpacity(0.65),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      cat,
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.white.withOpacity(0.75),
                        fontSize: 12,
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                        fontFamily: 'PlusJakartaSans',
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
