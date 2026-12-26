import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../domain/models/models.dart';
import '../../../../state/vault_state.dart';
import '../../transactions/manage_categories_screen.dart';
import '../../transactions/widgets/category_selector_bar.dart';

class AddBudgetSheet extends StatefulWidget {
  final VaultState vaultState;
  final Future<bool> Function(String name, String category, int limitCents) onSave;
  final VoidCallback? onClose;
  final bool isEmbedded;
  final Budget? initialBudget;
  final String? initialCategory;
  final VoidCallback? onDelete;

  const AddBudgetSheet({
    super.key,
    required this.vaultState,
    required this.onSave,
    this.onClose,
    this.isEmbedded = false,
    this.initialBudget,
    this.initialCategory,
    this.onDelete,
  });

  @override
  State<AddBudgetSheet> createState() => _AddBudgetSheetState();
}

class _AddBudgetSheetState extends State<AddBudgetSheet> {
  static const List<({String value, String label})> _periods = [
    (value: 'MONTHLY', label: 'MO'),
    (value: 'WEEKLY', label: 'WK'),
    (value: 'YEARLY', label: 'YR'),
  ];

  final _nameController = TextEditingController();
  final _limitController = TextEditingController();
  late String _selectedCategory;
  late String _selectedPeriod;
  bool _isSubmitting = false;

  bool get _isEditing => widget.initialBudget != null;

  @override
  void initState() {
    super.initState();
    final cats = widget.vaultState.expenseCategories;
    final fallbackCat = cats.isNotEmpty ? cats.first : 'Dining';

    final existing = widget.initialBudget;
    if (existing != null) {
      _nameController.text = existing.name;
      if (existing.limitCents > 0) {
        final dollars = existing.limitCents / 100.0;
        _limitController.text =
            existing.limitCents % 100 == 0
                ? dollars.toStringAsFixed(0)
                : dollars.toStringAsFixed(2);
      }
      final normPeriod = existing.period.toUpperCase();
      _selectedPeriod = (normPeriod == 'WEEKLY' || normPeriod == 'YEARLY')
          ? normPeriod
          : 'MONTHLY';
      _selectedCategory = _matchCategory(existing.category, cats) ?? existing.category;
    } else {
      _selectedPeriod = 'MONTHLY';
      final initialCat = widget.initialCategory;
      if (initialCat != null && initialCat.trim().isNotEmpty) {
        _selectedCategory = _matchCategory(initialCat, cats) ?? initialCat.trim();
      } else {
        _selectedCategory = fallbackCat;
      }
    }
  }

  String? _matchCategory(String raw, List<String> available) {
    final target = CategorySelectorBar.stripLeadingEmoji(raw).toLowerCase();
    for (final cat in available) {
      if (CategorySelectorBar.stripLeadingEmoji(cat).toLowerCase() == target) {
        return cat;
      }
    }
    return null;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _limitController.dispose();
    super.dispose();
  }

  String get _periodLimitHeading {
    switch (_selectedPeriod) {
      case 'WEEKLY':
        return 'WEEKLY LIMIT';
      case 'YEARLY':
        return 'YEARLY LIMIT';
      default:
        return 'MONTHLY LIMIT';
    }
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
    final resolvedName = name.isNotEmpty ? name : catClean;
    final oldBudget = widget.initialBudget;

    final bool success;
    if (_selectedPeriod != 'MONTHLY' || oldBudget != null) {
      // Save directly via VaultState so WEEKLY / YEARLY period persists even
      // when launched from embedded main.dart shell whose onSave omits period.
      success = await widget.vaultState.updateBudget(
        name: resolvedName,
        category: catClean,
        limitCents: limitCents,
        period: _selectedPeriod,
      );
      if (success && oldBudget != null) {
        final keyChanged =
            oldBudget.category.toLowerCase() != catClean.toLowerCase() ||
                oldBudget.period.toUpperCase() != _selectedPeriod;
        if (keyChanged) {
          await widget.vaultState.removeBudget(oldBudget.id);
        }
      }
    } else {
      success = await widget.onSave(
        resolvedName,
        catClean,
        limitCents,
      );
    }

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

  Widget _buildPeriodSegmented() {
    return Container(
      height: 28,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.11),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: _periods.map((p) {
          final isSelected = _selectedPeriod == p.value;
          return GestureDetector(
            onTap: () {
              if (_selectedPeriod != p.value) {
                HapticFeedback.selectionClick();
                setState(() => _selectedPeriod = p.value);
              }
            },
            behavior: HitTestBehavior.opaque,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white.withValues(alpha: 0.16)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                border: isSelected
                    ? Border.all(
                        color: Colors.white.withValues(alpha: 0.28),
                        width: 0.7,
                      )
                    : null,
              ),
              child: Text(
                p.label,
                style: TextStyle(
                  fontSize: 10.0,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  letterSpacing: 0.4,
                  color: isSelected
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildStickyFooter(BuildContext context, double bottomInset) {
    final showDelete = _isEditing && widget.onDelete != null && !widget.isEmbedded;
    final bottomPadding =
        widget.isEmbedded ? 16.0 : (bottomInset > 0 ? 16.0 : 20.0);

    return Container(
      padding: EdgeInsets.fromLTRB(16, widget.isEmbedded ? 10 : 12, 16, bottomPadding),
      decoration: BoxDecoration(
        border: widget.isEmbedded
            ? null
            : Border(
                top: BorderSide(
                  color: Colors.white.withValues(alpha: 0.08),
                  width: 0.8,
                ),
              ),
      ),
      child: Row(
        children: [
          if (showDelete) ...[
            GestureDetector(
              onTap: _isSubmitting
                  ? null
                  : () {
                      HapticFeedback.mediumImpact();
                      final cb = widget.onDelete!;
                      Navigator.of(context).pop();
                      cb();
                    },
              behavior: HitTestBehavior.opaque,
              child: Container(
                width: widget.isEmbedded ? 44 : 46,
                height: widget.isEmbedded ? 44 : 46,
                decoration: BoxDecoration(
                  color: AppColors.coral.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.coralText.withValues(alpha: 0.38),
                    width: 0.9,
                  ),
                ),
                child: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.coralText,
                  size: 19,
                ),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: GestureDetector(
              onTap: _isSubmitting ? null : _submit,
              behavior: HitTestBehavior.opaque,
              child: Container(
                height: widget.isEmbedded ? 44 : 46,
                decoration: BoxDecoration(
                  color: AppColors.emerald.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.emerald.withValues(alpha: 0.42),
                    width: 1.0,
                  ),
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
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _isEditing
                                  ? Icons.check_rounded
                                  : Icons.add_rounded,
                              color: AppColors.emerald,
                              size: 18,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _isEditing ? 'Save Changes' : 'Save Budget',
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBodyFields(BuildContext context, Color accentColor) {
    final compact = widget.isEmbedded;
    final spentHint = widget.initialBudget?.spentCents;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Drag Indicator
        Center(
          child: Container(
            width: 38,
            height: 4,
            margin: EdgeInsets.only(top: compact ? 6 : 10, bottom: compact ? 8 : 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.28),
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),

        // Title + Period Selector Row
        Row(
          children: [
            Expanded(
              child: Text(
                _isEditing ? 'Edit Budget' : 'Set Budget',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 10),
            _buildPeriodSegmented(),
          ],
        ),
        SizedBox(height: compact ? 8 : 14),

        // 1. Budget Name (Frosted Obsidian Input Well)
        Container(
          height: compact ? 38 : 44,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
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
                    hintText: 'Budget Name (optional, e.g. Dining Cap)',
                    hintStyle: TextStyle(
                      color: Colors.white.withValues(alpha: 0.42),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w400,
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
        SizedBox(height: compact ? 8 : 14),

        // 2. Category Selector Header + Bar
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
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                child: Icon(
                  Icons.edit_rounded,
                  size: 14.5,
                  color: Colors.white.withValues(alpha: 0.72),
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: compact ? 5 : 7),
        CategorySelectorBar(
          vaultState: widget.vaultState,
          selectedCategory: _selectedCategory,
          accentColor: accentColor,
          onCategorySelected: (cat) {
            HapticFeedback.selectionClick();
            setState(() => _selectedCategory = cat);
          },
        ),
        SizedBox(height: compact ? 8 : 14),

        // 3. Period Limit Header (+ spent baseline when editing) + Input Well
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _periodLimitHeading,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
                color: AppColors.textSecondary,
              ),
            ),
            if (spentHint != null && spentHint > 0)
              Text(
                'Spent ${CurrencyFormatter.formatCents(spentHint)}',
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
          ],
        ),
        SizedBox(height: compact ? 5 : 7),
        Container(
          height: compact ? 44 : 52,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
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
                CurrencyFormatter.currencySymbol,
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
                    letterSpacing: -0.6,
                    fontFeatures: [FontFeature.tabularFigures()],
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
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final accentColor = widget.vaultState.getCategoryColor(_selectedCategory);
    final viewInsetsBottom = MediaQuery.of(context).viewInsets.bottom;

    if (widget.isEmbedded) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 0),
              child: _buildBodyFields(context, accentColor),
            ),
          ),
          _buildStickyFooter(context, 0),
        ],
      );
    }

    // Modal sheet: smoked translucent obsidian with 1px top specular rim,
    // zero BackdropFilter GPU overhead, sticky unclipped CTA footer.
    return Padding(
      padding: EdgeInsets.only(bottom: viewInsetsBottom),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xF20D1017),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(
            top: BorderSide(
              color: Colors.white.withValues(alpha: 0.18),
              width: 1.0,
            ),
            left: BorderSide(
              color: Colors.white.withValues(alpha: 0.08),
              width: 0.8,
            ),
            right: BorderSide(
              color: Colors.white.withValues(alpha: 0.08),
              width: 0.8,
            ),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: _buildBodyFields(context, accentColor),
                ),
              ),
              _buildStickyFooter(context, viewInsetsBottom),
            ],
          ),
        ),
      ),
    );
  }
}
