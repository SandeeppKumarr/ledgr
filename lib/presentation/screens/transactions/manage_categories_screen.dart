import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' hide GlassCard;
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../state/vault_state.dart';
import '../../widgets/ambient_glow_orbs.dart';
import '../../widgets/glass_card.dart';
import 'widgets/category_selector_bar.dart';

class _SingleEmojiFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    if (text.isEmpty) return newValue;
    final firstCluster = text.characters.first;
    if (!CategorySelectorBar.startsWithEmoji(firstCluster)) {
      return oldValue;
    }
    return TextEditingValue(
      text: firstCluster,
      selection: TextSelection.collapsed(offset: firstCluster.length),
    );
  }
}

class ManageCategoriesScreen extends StatefulWidget {
  final VaultState vaultState;
  final bool isIncome;

  const ManageCategoriesScreen({
    super.key,
    required this.vaultState,
    required this.isIncome,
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

  static const LiquidGlassSettings _glassSettings = LiquidGlassSettings(
    glassColor: Color(0x0AFFFFFF),
    thickness: 24,
    blur: 1.5,
    chromaticAberration: 0.015,
    saturation: 1.6,
    lightIntensity: 0.15,
    ambientStrength: 0.2,
  );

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

  void _onReorder(int oldIndex, int newIndex) {
    HapticFeedback.selectionClick();
    if (widget.isIncome) {
      widget.vaultState.reorderIncomeCategories(oldIndex, newIndex);
    } else {
      widget.vaultState.reorderExpenseCategories(oldIndex, newIndex);
    }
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

                return Stack(
                  children: [
                    // Main Content below Top App Bar
                    Padding(
                      padding: const EdgeInsets.only(top: 64),
                      child: Column(
                        children: [
                          // Add / Edit Category Card
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: GlassCard(
                              padding: const EdgeInsets.all(14),
                              borderRadius: 20,
                              backgroundColor: AppColors.glassCard,
                              borderGradient: AppGradients.specularBorder,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        isEditing
                                            ? 'EDIT CATEGORY'
                                            : 'ADD CATEGORY',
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
                                              color: Colors.white
                                                  .withOpacity(0.65),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),

                                  // Liquid Glass Emoji Droplet + Stadium Name Pill + Jelly '+' GlassButton
                                  SizedBox(
                                    height: 48,
                                    child: AdaptiveLiquidGlassLayer(
                                      settings: _glassSettings,
                                      quality: GlassQuality.premium,
                                      blendAmount: 16.0,
                                      clipExpansion: const EdgeInsets.symmetric(
                                        horizontal: 16.0,
                                        vertical: 12.0,
                                      ),
                                      child: Row(
                                        children: [
                                          SizedBox(
                                            width: 48,
                                            height: 48,
                                            child: AdaptiveGlass.grouped(
                                              shape: const LiquidOval(),
                                              quality: GlassQuality.premium,
                                              child: Center(
                                                child: TextField(
                                                  controller: _emojiController,
                                                  inputFormatters: [
                                                    _SingleEmojiFormatter(),
                                                  ],
                                                  textAlign: TextAlign.center,
                                                  style: const TextStyle(
                                                    fontSize: 20,
                                                  ),
                                                  decoration: InputDecoration(
                                                    hintText: '🏷️',
                                                    hintStyle: TextStyle(
                                                      color: Colors.white
                                                          .withOpacity(0.35),
                                                      fontSize: 18,
                                                    ),
                                                    border: InputBorder.none,
                                                    isDense: true,
                                                    contentPadding:
                                                        EdgeInsets.zero,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 14),

                                          Expanded(
                                            child: SizedBox(
                                              height: 48,
                                              child: AdaptiveGlass.grouped(
                                                shape:
                                                    const LiquidRoundedRectangle(
                                                  borderRadius: 24,
                                                ),
                                                quality: GlassQuality.premium,
                                                child: Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 16,
                                                  ),
                                                  alignment:
                                                      Alignment.centerLeft,
                                                  child: TextField(
                                                    controller: _nameController,
                                                    enabled:
                                                        isEditing || canAddMore,
                                                    textCapitalization:
                                                        TextCapitalization
                                                            .words,
                                                    style: const TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 13.5,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      fontFamily:
                                                          'PlusJakartaSans',
                                                    ),
                                                    cursorColor: Colors.white,
                                                    decoration: InputDecoration(
                                                      hintText: 'Name',
                                                      hintStyle: TextStyle(
                                                        color: Colors.white
                                                            .withOpacity(0.50),
                                                        fontSize: 13.0,
                                                      ),
                                                      border: InputBorder.none,
                                                      isDense: true,
                                                      contentPadding:
                                                          EdgeInsets.zero,
                                                    ),
                                                    onSubmitted: (_) =>
                                                        _saveCategory(),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 14),

                                          GlassButton.custom(
                                            onTap: () {
                                              if (isEditing || canAddMore) {
                                                _saveCategory();
                                              }
                                            },
                                            width: 48,
                                            height: 48,
                                            shape: const LiquidOval(),
                                            settings: _glassSettings,
                                            quality: GlassQuality.premium,
                                            ambientBaseLight: 0.0,
                                            glowRadius: 0.0,
                                            glowOpacity: 0.0,
                                            child: Center(
                                              child: Icon(
                                                isEditing
                                                    ? Icons.check_rounded
                                                    : Icons.add_rounded,
                                                color: Colors.white,
                                                size: 22,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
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
                                      _buildColorRow(
                                        _categoryColors.sublist(0, 5),
                                      ),
                                      const SizedBox(height: 8),
                                      _buildColorRow(
                                        _categoryColors.sublist(5, 10),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Section Header
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Row(
                              children: [
                                Text(
                                  'DRAG TO REORDER',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.9,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),

                          // Connected GlassCard List
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                              child: GlassCard(
                                borderRadius: 24,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 4,
                                ),
                                child: ReorderableListView.builder(
                                  physics: const BouncingScrollPhysics(),
                                  itemCount: categories.length,
                                  onReorder: _onReorder,
                                  proxyDecorator: (child, index, animation) {
                                    return Material(
                                      color: Colors.transparent,
                                      elevation: 0,
                                      child: child,
                                    );
                                  },
                                  itemBuilder: (context, index) {
                                    final cat = categories[index];
                                    final hasEmoji =
                                        CategorySelectorBar.startsWithEmoji(
                                      cat,
                                    );
                                    final isCurrentlyEditing =
                                        _editingIndex == index;
                                    final catColor = widget.vaultState
                                        .getCategoryColor(cat);
                                    final (emoji, label) =
                                        _splitEmojiAndName(cat);

                                    return Column(
                                      key: ValueKey(cat),
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 10,
                                          ),
                                          decoration: isCurrentlyEditing
                                              ? BoxDecoration(
                                                  color: Colors.white
                                                      .withOpacity(0.06),
                                                  borderRadius:
                                                      BorderRadius.circular(14),
                                                )
                                              : null,
                                          child: Row(
                                            children: [
                                              ReorderableDragStartListener(
                                                index: index,
                                                child: Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                    right: 10,
                                                  ),
                                                  child: Icon(
                                                    Icons
                                                        .drag_indicator_rounded,
                                                    color: Colors.white
                                                        .withOpacity(0.40),
                                                    size: 20,
                                                  ),
                                                ),
                                              ),
                                              Container(
                                                width: 40,
                                                height: 40,
                                                decoration: BoxDecoration(
                                                  color: catColor
                                                      .withOpacity(0.16),
                                                  shape: BoxShape.circle,
                                                  border: Border.all(
                                                    color: catColor
                                                        .withOpacity(0.28),
                                                    width: 0.8,
                                                  ),
                                                ),
                                                alignment: Alignment.center,
                                                child: hasEmoji
                                                    ? Text(
                                                        emoji,
                                                        style: const TextStyle(
                                                          fontSize: 19,
                                                        ),
                                                      )
                                                    : Icon(
                                                        CategorySelectorBar
                                                            .getCategoryIcon(
                                                          cat,
                                                        ),
                                                        color: catColor,
                                                        size: 19,
                                                      ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Text(
                                                  label,
                                                  style: const TextStyle(
                                                    color:
                                                        AppColors.textPrimary,
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w600,
                                                    letterSpacing: -0.3,
                                                    fontFamily:
                                                        'PlusJakartaSans',
                                                  ),
                                                ),
                                              ),
                                              GestureDetector(
                                                onTap: () =>
                                                    _startEdit(index, cat),
                                                behavior:
                                                    HitTestBehavior.opaque,
                                                child: Padding(
                                                  padding:
                                                      const EdgeInsets.all(6),
                                                  child: Icon(
                                                    Icons.edit_rounded,
                                                    color: Colors.white
                                                        .withOpacity(0.75),
                                                    size: 17,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              GestureDetector(
                                                onTap: () =>
                                                    _deleteCategory(index),
                                                behavior:
                                                    HitTestBehavior.opaque,
                                                child: const Padding(
                                                  padding: EdgeInsets.all(6),
                                                  child: Icon(
                                                    Icons
                                                        .delete_outline_rounded,
                                                    color: AppColors.coralText,
                                                    size: 18,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (index < categories.length - 1)
                                          Divider(
                                            height: 1,
                                            thickness: 0.6,
                                            color:
                                                Colors.white.withOpacity(0.06),
                                            indent: 58,
                                          ),
                                      ],
                                    );
                                  },
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Top App Bar placed last in Stack so Back GlassButton floats ABOVE Add Category card
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                        child: Row(
                          children: [
                            AdaptiveLiquidGlassLayer(
                              settings: _glassSettings,
                              quality: GlassQuality.premium,
                              child: GlassButton.custom(
                                onTap: () {
                                  HapticFeedback.lightImpact();
                                  Navigator.of(context).pop();
                                },
                                width: 40,
                                height: 40,
                                shape: const LiquidOval(),
                                settings: _glassSettings,
                                quality: GlassQuality.premium,
                                ambientBaseLight: 0.0,
                                glowRadius: 0.0,
                                glowOpacity: 0.0,
                                child: const Center(
                                  child: Icon(
                                    Icons.arrow_back_ios_new_rounded,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                widget.isIncome
                                    ? 'Income Categories'
                                    : 'Expense Categories',
                                style: const TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.4,
                                  color: Colors.white,
                                  fontFamily: 'PlusJakartaSans',
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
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
