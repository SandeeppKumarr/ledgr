import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
    this.accentColor = Colors.white,
    this.isIncome = false,
  });

  static bool _isEmojiCodePoint(int cp) {
    return (cp >= 0x1F300 && cp <= 0x1FAFF) ||
        (cp >= 0x2600 && cp <= 0x27BF) ||
        (cp >= 0x2300 && cp <= 0x23FF);
  }

  /// Returns true if [text] starts with an emoji/pictograph.
  static bool startsWithEmoji(String text) {
    final trimmed = text.trimLeft();
    if (trimmed.isEmpty) return false;
    return _isEmojiCodePoint(trimmed.runes.first);
  }

  /// Extracts the leading emoji cluster (including variation selectors) if present.
  static String extractLeadingEmoji(String text) {
    final trimmed = text.trimLeft();
    if (trimmed.isEmpty || !startsWithEmoji(trimmed)) return '';
    final runes = trimmed.runes.toList();
    int end = 1;
    while (end < runes.length) {
      final cp = runes[end];
      if (cp == 0xFE0F ||
          cp == 0xFE0E ||
          cp == 0x200D ||
          (cp >= 0x1F3FB && cp <= 0x1F3FF)) {
        end++;
        if (cp == 0x200D && end < runes.length) {
          end++;
        }
      } else {
        break;
      }
    }
    return String.fromCharCodes(runes.sublist(0, end));
  }

  /// Returns the category name without any leading emoji.
  static String stripLeadingEmoji(String text) {
    final trimmed = text.trimLeft();
    final emoji = extractLeadingEmoji(trimmed);
    if (emoji.isEmpty) return trimmed.trim();
    final rest = trimmed.substring(emoji.length).trim();
    return rest.isNotEmpty ? rest : trimmed;
  }

  static IconData getCategoryIcon(String cat) {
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

  @override
  State<CategorySelectorBar> createState() => _CategorySelectorBarState();
}

class _CategorySelectorBarState extends State<CategorySelectorBar> {
  bool _isAddingCustom = false;
  final _customCategoryController = TextEditingController();

  void _submitCustomCategory() async {
    final raw = _customCategoryController.text.trim();
    if (raw.isEmpty) {
      setState(() => _isAddingCustom = false);
      return;
    }
    HapticFeedback.mediumImpact();

    final String formatted;
    if (CategorySelectorBar.startsWithEmoji(raw)) {
      final emoji = CategorySelectorBar.extractLeadingEmoji(raw);
      final name = CategorySelectorBar.stripLeadingEmoji(raw);
      final capName = name.isNotEmpty
          ? name[0].toUpperCase() + name.substring(1)
          : '';
      formatted = capName.isNotEmpty ? '$emoji $capName' : emoji;
    } else {
      final capName = raw[0].toUpperCase() + raw.substring(1);
      formatted = '🏷️ $capName';
    }

    final success = widget.isIncome
        ? await widget.vaultState.addIncomeCategory(formatted)
        : await widget.vaultState.addExpenseCategory(formatted);
    if (mounted) {
      if (success) {
        widget.onCategorySelected(formatted);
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
      height: 36,
      child: Row(
        children: [
          if (_isAddingCustom) ...[
            Container(
              width: 145,
              height: 36,
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.16),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.white.withOpacity(0.55),
                  width: 1.1,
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
                        hintText: '☕ Name...',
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
                    child: const Icon(Icons.check_rounded, color: Colors.white, size: 18),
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
                width: 36,
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.18),
                    width: 0.9,
                  ),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.add_rounded,
                  color: Colors.white.withOpacity(0.85),
                  size: 17,
                ),
              ),
            ),
          ],

          // Scrollable categories list (keeps + fixed on the left)
          Expanded(
            child: ListView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              children: categories.map((cat) {
            final isSelected = cat.toLowerCase() == widget.selectedCategory.toLowerCase();
            final hasEmoji = CategorySelectorBar.startsWithEmoji(cat);
            final emoji = hasEmoji ? CategorySelectorBar.extractLeadingEmoji(cat) : '';
            final label = hasEmoji ? CategorySelectorBar.stripLeadingEmoji(cat) : cat;
            final catColor = widget.vaultState.getCategoryColor(cat);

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
                      ? Colors.white.withOpacity(0.20)
                      : Colors.white.withOpacity(0.07),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected
                        ? Colors.white.withOpacity(0.70)
                        : Colors.white.withOpacity(0.12),
                    width: isSelected ? 1.2 : 0.8,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: Colors.white.withOpacity(0.22),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (hasEmoji) ...[
                      Text(emoji, style: const TextStyle(fontSize: 13.5)),
                      if (label.isNotEmpty) const SizedBox(width: 5),
                    ] else ...[
                      Icon(
                        CategorySelectorBar.getCategoryIcon(cat),
                        size: 14,
                        color: catColor,
                      ),
                      const SizedBox(width: 5),
                    ],
                    if (label.isNotEmpty)
                      Text(
                        label,
                        style: TextStyle(
                          color: isSelected ? Colors.white : Colors.white.withOpacity(0.78),
                          fontSize: 12,
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                          fontFamily: 'PlusJakartaSans',
                        ),
                      ),
                  ],
                ),
              ),
            );
          }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
