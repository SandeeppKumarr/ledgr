import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../state/vault_state.dart';
import '../../widgets/ambient_glow_orbs.dart';
import '../../widgets/glass_card.dart';
import 'widgets/category_selector_bar.dart';

class ManageCategoriesScreen extends StatefulWidget {
  final VaultState vaultState;
  final bool isIncome;
  final Color accentColor;

  const ManageCategoriesScreen({
    super.key,
    required this.vaultState,
    required this.isIncome,
    this.accentColor = Colors.white,
  });

  @override
  State<ManageCategoriesScreen> createState() => _ManageCategoriesScreenState();
}

class _ManageCategoriesScreenState extends State<ManageCategoriesScreen> {
  static const List<Color> _categoryColors = [
    AppColors.cyan,
    AppColors.emerald,
    AppColors.coral,
    AppColors.amber,
    AppColors.purple,
    Color(0xFF38BDF8), // Sky Blue
    Color(0xFF818CF8), // Indigo
    Color(0xFFF472B6), // Rose Pink
    Color(0xFFFB923C), // Tangerine
    Color(0xFF14B8A6), // Teal
  ];

  final _emojiController = TextEditingController();
  final _nameController = TextEditingController();
  int _selectedColorValue = _categoryColors.first.value;
  int? _editingIndex;

  @override
  void dispose() {
    _emojiController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  List<String> get _categories => widget.isIncome
      ? widget.vaultState.incomeCategories
      : widget.vaultState.expenseCategories;

  (String emoji, String name) _splitEmojiAndName(String raw) {
    final trimmed = raw.trim();
    if (CategorySelectorBar.startsWithEmoji(trimmed)) {
      return (
        CategorySelectorBar.extractLeadingEmoji(trimmed),
        CategorySelectorBar.stripLeadingEmoji(trimmed),
      );
    }
    return ('', trimmed);
  }

  String _combineEmojiAndName(String emoji, String name) {
    final cleanName = name.trim();
    if (cleanName.isEmpty) return '';
    final formattedName = cleanName[0].toUpperCase() + cleanName.substring(1);
    final cleanEmoji = emoji.trim().isNotEmpty ? emoji.trim() : '🏷️';
    return '$cleanEmoji $formattedName';
  }

  Future<void> _saveCategory() async {
    final combined = _combineEmojiAndName(
      _emojiController.text,
      _nameController.text,
    );
    if (combined.isEmpty) {
      HapticFeedback.vibrate();
      return;
    }

    HapticFeedback.mediumImpact();
    bool success;
    if (_editingIndex != null) {
      success = widget.isIncome
          ? await widget.vaultState.editIncomeCategory(
              _editingIndex!,
              combined,
              colorValue: _selectedColorValue,
            )
          : await widget.vaultState.editExpenseCategory(
              _editingIndex!,
              combined,
              colorValue: _selectedColorValue,
            );
    } else {
      success = widget.isIncome
          ? await widget.vaultState.addIncomeCategory(
              combined,
              colorValue: _selectedColorValue,
            )
          : await widget.vaultState.addExpenseCategory(
              combined,
              colorValue: _selectedColorValue,
            );
    }

    if (mounted) {
      if (success) {
        _emojiController.clear();
        _nameController.clear();
        setState(() {
          _editingIndex = null;
          _selectedColorValue = _categoryColors.first.value;
        });
      } else {
        HapticFeedback.vibrate();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Category limit reached (20 max)'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  void _startEdit(int index, String value) {
    HapticFeedback.selectionClick();
    final (emoji, name) = _splitEmojiAndName(value);
    setState(() {
      _editingIndex = index;
      _emojiController.text = emoji;
      _nameController.text = name;
      _selectedColorValue = widget.vaultState.getCategoryColorValue(value);
    });
  }

  void _cancelEdit() {
    _emojiController.clear();
    _nameController.clear();
    setState(() {
      _editingIndex = null;
      _selectedColorValue = _categoryColors.first.value;
    });
  }

  Future<void> _deleteCategory(int index) async {
    if (_categories.length <= 1) {
      HapticFeedback.vibrate();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('At least 1 category is required'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }
    HapticFeedback.mediumImpact();
    if (_editingIndex == index) _cancelEdit();
    if (widget.isIncome) {
      await widget.vaultState.deleteIncomeCategory(index);
    } else {
      await widget.vaultState.deleteExpenseCategory(index);
    }
    if (mounted) setState(() {});
  }

  Future<void> _onReorder(int oldIndex, int newIndex) async {
    HapticFeedback.selectionClick();
    if (widget.isIncome) {
      await widget.vaultState.reorderIncomeCategories(oldIndex, newIndex);
    } else {
      await widget.vaultState.reorderExpenseCategories(oldIndex, newIndex);
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          const AmbientGlowOrbs(),
          SafeArea(
            child: ListenableBuilder(
              listenable: widget.vaultState,
              builder: (context, _) {
                final categories = _categories;
                final isEditing = _editingIndex != null;
                final canAddMore = categories.length < 20;

                return Column(
                  children: [
                    // Top App Bar
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () {
                              HapticFeedback.lightImpact();
                              Navigator.of(context).pop();
                            },
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.08),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.16),
                                  width: 1.0,
                                ),
                              ),
                              child: const Icon(
                                Icons.arrow_back_ios_new_rounded,
                                color: Colors.white,
                                size: 16,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              widget.isIncome
                                  ? 'Manage Income Categories'
                                  : 'Manage Expense Categories',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                                color: Colors.white,
                                fontFamily: 'PlusJakartaSans',
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.10),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.22),
                                width: 0.9,
                              ),
                            ),
                            child: Text(
                              '${categories.length}/20',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'PlusJakartaSans',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Add / Edit Category Glass Card
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: GlassCard(
                        padding: const EdgeInsets.all(14),
                        borderRadius: 18,
                        backgroundColor: AppColors.glassCard,
                        borderGradient: AppGradients.specularBorder,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  isEditing ? 'EDIT CATEGORY' : 'ADD CATEGORY',
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                    color: Colors.white.withOpacity(0.90),
                                  ),
                                ),
                                if (isEditing)
                                  GestureDetector(
                                    onTap: _cancelEdit,
                                    child: Text(
                                      'Cancel',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white.withOpacity(0.65),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                // Emoji Well
                                Container(
                                  width: 58,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.10),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.20),
                                      width: 1.0,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: TextField(
                                    controller: _emojiController,
                                    textAlign: TextAlign.center,
                                    maxLength: 4,
                                    style: const TextStyle(fontSize: 20),
                                    decoration: InputDecoration(
                                      counterText: '',
                                      hintText: '🏷️',
                                      hintStyle: TextStyle(
                                        color: Colors.white.withOpacity(0.35),
                                        fontSize: 18,
                                      ),
                                      border: InputBorder.none,
                                      isDense: true,
                                      contentPadding: EdgeInsets.zero,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),

                                // Name Well
                                Expanded(
                                  child: Container(
                                    height: 44,
                                    padding: const EdgeInsets.symmetric(horizontal: 12),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.10),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: Colors.white.withOpacity(0.20),
                                        width: 1.0,
                                      ),
                                    ),
                                    alignment: Alignment.center,
                                    child: TextField(
                                      controller: _nameController,
                                      enabled: isEditing || canAddMore,
                                      textCapitalization: TextCapitalization.words,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        fontFamily: 'PlusJakartaSans',
                                      ),
                                      cursorColor: Colors.white,
                                      decoration: InputDecoration(
                                        hintText: 'Name',
                                        hintStyle: TextStyle(
                                          color: Colors.white.withOpacity(0.50),
                                          fontSize: 13.0,
                                        ),
                                        border: InputBorder.none,
                                        isDense: true,
                                        contentPadding: EdgeInsets.zero,
                                      ),
                                      onSubmitted: (_) => _saveCategory(),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),

                                // Add / Save Button
                                GestureDetector(
                                  onTap: (isEditing || canAddMore) ? _saveCategory : null,
                                  child: Container(
                                    height: 44,
                                    padding: const EdgeInsets.symmetric(horizontal: 14),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.18),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: Colors.white.withOpacity(0.50),
                                        width: 1.2,
                                      ),
                                    ),
                                    alignment: Alignment.center,
                                    child: Icon(
                                      isEditing ? Icons.check_rounded : Icons.add_rounded,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),

                            // 10-Color Swatch Grid (2 rows x 5 columns)
                            Text(
                              'CATEGORY COLOR',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.8,
                                color: Colors.white.withOpacity(0.85),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Column(
                              children: [
                                _buildColorRow(_categoryColors.sublist(0, 5)),
                                const SizedBox(height: 8),
                                _buildColorRow(_categoryColors.sublist(5, 10)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Helper Caption
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        children: [
                          Text(
                            'DRAG TO REORDER',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              color: Colors.white.withOpacity(0.65),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),

                    // Reorderable Category List
                    Expanded(
                      child: ReorderableListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: categories.length,
                        onReorder: _onReorder,
                        proxyDecorator: (child, index, animation) {
                          return Material(
                            color: Colors.transparent,
                            child: child,
                          );
                        },
                        itemBuilder: (context, index) {
                          final cat = categories[index];
                          final hasEmoji = CategorySelectorBar.startsWithEmoji(cat);
                          final isCurrentlyEditing = _editingIndex == index;
                          final catColor = widget.vaultState.getCategoryColor(cat);
                          final (emoji, label) = _splitEmojiAndName(cat);

                          return Container(
                            key: ValueKey('cat_${index}_$cat'),
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: isCurrentlyEditing
                                  ? Colors.white.withOpacity(0.16)
                                  : Colors.white.withOpacity(0.07),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isCurrentlyEditing
                                    ? Colors.white.withOpacity(0.55)
                                    : Colors.white.withOpacity(0.14),
                                width: isCurrentlyEditing ? 1.2 : 0.9,
                              ),
                            ),
                            child: Row(
                              children: [
                                ReorderableDragStartListener(
                                  index: index,
                                  child: Padding(
                                    padding: const EdgeInsets.only(right: 10),
                                    child: Icon(
                                      Icons.drag_indicator_rounded,
                                      color: Colors.white.withOpacity(0.45),
                                      size: 20,
                                    ),
                                  ),
                                ),
                                Container(
                                  width: 30,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    color: catColor.withOpacity(0.18),
                                    borderRadius: BorderRadius.circular(9),
                                    border: Border.all(
                                      color: catColor.withOpacity(0.35),
                                      width: 0.8,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: hasEmoji
                                      ? Text(
                                          emoji,
                                          style: const TextStyle(fontSize: 15),
                                        )
                                      : Icon(
                                          CategorySelectorBar.getCategoryIcon(cat),
                                          color: catColor,
                                          size: 16,
                                        ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    label,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      fontFamily: 'PlusJakartaSans',
                                    ),
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () => _startEdit(index, cat),
                                  behavior: HitTestBehavior.opaque,
                                  child: Padding(
                                    padding: const EdgeInsets.all(6),
                                    child: Icon(
                                      Icons.edit_rounded,
                                      color: Colors.white.withOpacity(0.75),
                                      size: 17,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                GestureDetector(
                                  onTap: () => _deleteCategory(index),
                                  behavior: HitTestBehavior.opaque,
                                  child: const Padding(
                                    padding: EdgeInsets.all(6),
                                    child: Icon(
                                      Icons.delete_outline_rounded,
                                      color: AppColors.coralText,
                                      size: 18,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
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

  Widget _buildColorRow(List<Color> colors) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: colors.map((color) {
        final isSelected = color.value == _selectedColorValue;
        return GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _selectedColorValue = color.value);
          },
          behavior: HitTestBehavior.opaque,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 34,
            height: 34,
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
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color,
                ),
                child: isSelected
                    ? const Icon(
                        Icons.check_rounded,
                        size: 12,
                        color: Colors.white,
                      )
                    : null,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
