import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' hide GlassCard;
import '../../../../core/theme/app_colors.dart';
import '../../../../state/vault_state.dart';
import '../../widgets/ambient_glow_orbs.dart';
import '../../widgets/floating_plus_morph.dart';
import '../../widgets/glass_card.dart';
import '../overview/widgets/delete_confirm_sheet.dart';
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

enum _CategoriesMorphMode { form, delete }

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

  final FloatingPlusMorphController _morphController =
      FloatingPlusMorphController();
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _viewportKey = GlobalKey();
  final _emojiController = TextEditingController();
  final _nameController = TextEditingController();
  int _selectedColorValue = _categoryColors.first.toARGB32();
  _CategoriesMorphMode _morphMode = _CategoriesMorphMode.form;
  int? _editingIndex;
  int? _deletingIndex;

  @override
  void dispose() {
    _scrollController.dispose();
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

  void _openAddCategoryForm() {
    HapticFeedback.lightImpact();
    _emojiController.clear();
    _nameController.clear();
    setState(() {
      _morphMode = _CategoriesMorphMode.form;
      _editingIndex = null;
      _deletingIndex = null;
      _selectedColorValue = _categoryColors.first.toARGB32();
    });
    _morphController.open();
  }

  void _startEdit(int index, String value) {
    HapticFeedback.selectionClick();
    final (emoji, name) = _splitEmojiAndName(value);
    setState(() {
      _morphMode = _CategoriesMorphMode.form;
      _editingIndex = index;
      _deletingIndex = null;
      _emojiController.text = emoji;
      _nameController.text = name;
      _selectedColorValue = widget.vaultState.getCategoryColorValue(value);
    });
    _morphController.open();
  }

  void _confirmDeleteCategory(int index) {
    if (_categories.length <= 1) {
      HapticFeedback.vibrate();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('At least 1 category is required'),
          backgroundColor: const Color(0xFF11141B),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 96),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }
    HapticFeedback.lightImpact();
    setState(() {
      _morphMode = _CategoriesMorphMode.delete;
      _deletingIndex = index;
    });
    _morphController.open();
  }

  void _showLimitReachedMessage() {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Category limit reached (20 max)'),
        backgroundColor: const Color(0xFF11141B),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 96),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _saveCategory(VoidCallback closeMorph) async {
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
          _selectedColorValue = _categoryColors.first.toARGB32();
        });
        closeMorph();
      } else {
        HapticFeedback.vibrate();
        _showLimitReachedMessage();
      }
    }
  }

  Future<void> _deleteCategory(int index) async {
    if (_categories.length <= 1) {
      HapticFeedback.vibrate();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('At least 1 category is required'),
          backgroundColor: const Color(0xFF11141B),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 96),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }
    HapticFeedback.mediumImpact();
    if (_editingIndex == index) {
      _editingIndex = null;
    }
    if (widget.isIncome) {
      await widget.vaultState.deleteIncomeCategory(index);
    } else {
      await widget.vaultState.deleteExpenseCategory(index);
    }
    if (mounted) setState(() {});
  }

  void _onReorder(int oldIndex, int newIndex) {
    HapticFeedback.lightImpact();
    if (widget.isIncome) {
      widget.vaultState.reorderIncomeCategories(oldIndex, newIndex);
    } else {
      widget.vaultState.reorderExpenseCategories(oldIndex, newIndex);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: _morphController.isOpenNotifier,
      builder: (context, isCardOpen, child) {
        return PopScope(
          canPop: !isCardOpen,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && isCardOpen) {
              _morphController.close();
            }
          },
          child: child!,
        );
      },
      child: Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          const AmbientGlowOrbs(),
          SafeArea(
            bottom: false,
            child: ListenableBuilder(
              listenable: widget.vaultState,
              builder: (context, _) {
                final categories = _categories;
                final isAtLimit = categories.length >= 20;

                return Stack(
                  children: [
                    Column(
                      children: [
                        // Pinned Top App Bar
                        Padding(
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
                              AdaptiveLiquidGlassLayer(
                                settings: _glassSettings,
                                quality: GlassQuality.premium,
                                child: AdaptiveGlass.grouped(
                                  shape: const LiquidRoundedRectangle(
                                    borderRadius: 16,
                                  ),
                                  quality: GlassQuality.premium,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    child: Text(
                                      '${categories.length} of 20',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        fontFamily: 'PlusJakartaSans',
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Clipped Scrollable Viewport (keeps GlassCard curved top corners & rims intact)
                        Expanded(
                          child: ClipRect(
                            key: _viewportKey,
                            child: ScrollViewportBoundary(
                              controller: _scrollController,
                              viewportKey: _viewportKey,
                              child: SingleChildScrollView(
                                controller: _scrollController,
                                physics: const BouncingScrollPhysics(),
                                padding: const EdgeInsets.fromLTRB(0, 6, 0, 108),
                                child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 20),
                            child: Text(
                              'DRAG TO REORDER',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.9,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: GlassCard(
                              borderRadius: 24,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 4,
                              ),
                              child: ReorderableListView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                buildDefaultDragHandles: false,
                                itemCount: categories.length,
                                onReorder: _onReorder,
                                onReorderStart: (_) =>
                                    HapticFeedback.mediumImpact(),
                                onReorderEnd: (_) =>
                                    HapticFeedback.lightImpact(),
                                proxyDecorator: (child, index, animation) {
                                  return AnimatedBuilder(
                                    animation: animation,
                                    builder: (context, _) {
                                      final t = animation.value;
                                      return Transform.scale(
                                        scale: 1.0 + (0.02 * t),
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: Colors.white.withValues(alpha: 0.06 * t),
                                            borderRadius:
                                                BorderRadius.circular(16),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withValues(
                                                  alpha: 0.35 * t,
                                                ),
                                                blurRadius: 16,
                                                offset: const Offset(0, 6),
                                              ),
                                            ],
                                          ),
                                          child: Material(
                                            color: Colors.transparent,
                                            elevation: 0,
                                            child: child,
                                          ),
                                        ),
                                      );
                                    },
                                  );
                                },
                                itemBuilder: (context, index) {
                                  final cat = categories[index];
                                  final hasEmoji =
                                      CategorySelectorBar.startsWithEmoji(cat);
                                  final catColor =
                                      widget.vaultState.getCategoryColor(cat);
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
                                        child: Row(
                                          children: [
                                            ReorderableDragStartListener(
                                              index: index,
                                              child: Padding(
                                                padding: const EdgeInsets.only(
                                                  right: 10,
                                                ),
                                                child: Icon(
                                                  Icons.drag_indicator_rounded,
                                                  color: Colors.white.withValues(
                                                    alpha: 0.40,
                                                  ),
                                                  size: 20,
                                                ),
                                              ),
                                            ),
                                            Container(
                                              width: 40,
                                              height: 40,
                                              decoration: BoxDecoration(
                                                color: catColor.withValues(
                                                  alpha: 0.16,
                                                ),
                                                shape: BoxShape.circle,
                                                border: Border.all(
                                                  color: catColor.withValues(
                                                    alpha: 0.28,
                                                  ),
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
                                                          .getCategoryIcon(cat),
                                                      color: catColor,
                                                      size: 19,
                                                    ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Text(
                                                label,
                                                style: const TextStyle(
                                                  color: AppColors.textPrimary,
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w600,
                                                  letterSpacing: -0.3,
                                                  fontFamily: 'PlusJakartaSans',
                                                ),
                                              ),
                                            ),
                                            GestureDetector(
                                              onTap: () =>
                                                  _startEdit(index, cat),
                                              behavior: HitTestBehavior.opaque,
                                              child: Padding(
                                                padding:
                                                    const EdgeInsets.all(6),
                                                child: Icon(
                                                  Icons.edit_rounded,
                                                  color: Colors.white.withValues(
                                                    alpha: 0.75,
                                                  ),
                                                  size: 17,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            GestureDetector(
                                              onTap: () =>
                                                  _confirmDeleteCategory(index),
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
                                      ),
                                      if (index < categories.length - 1)
                                        Divider(
                                          height: 1,
                                          thickness: 0.6,
                                          color: Colors.white
                                              .withValues(alpha: 0.06),
                                          indent: 58,
                                        ),
                                    ],
                                  );
                                },
                              ),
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

                    // Floating Bottom-Right '+' Droplet + Add/Edit Category Morph Card
                    FloatingPlusMorph(
                      controller: _morphController,
                      isAtLimit: isAtLimit,
                      limitBadgeText: '20/20',
                      onAtLimitTap: _showLimitReachedMessage,
                      onFabTap: _openAddCategoryForm,
                      cardHeight:
                          _morphMode == _CategoriesMorphMode.delete ? 168.0 : 298.0,
                      cardBuilder: (close) {
                        if (_morphMode == _CategoriesMorphMode.delete &&
                            _deletingIndex != null &&
                            _deletingIndex! < categories.length) {
                          final idx = _deletingIndex!;
                          final (_, label) = _splitEmojiAndName(categories[idx]);
                          return DeleteConfirmSheet(
                            key: ValueKey('del_cat_$idx'),
                            title: 'Delete $label?',
                            message:
                                'Are you sure you want to delete this category? Existing transactions will keep their label.',
                            onCancel: close,
                            onConfirm: () async {
                              close();
                              await _deleteCategory(idx);
                            },
                          );
                        }
                        return _buildCategoryMorphForm(close);
                      },
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    ),
    );
  }

  Widget _buildCategoryMorphForm(VoidCallback close) {
    final isEditing = _editingIndex != null;
    final accentColor = Color(_selectedColorValue);

    return SingleChildScrollView(
      clipBehavior: Clip.none,
      physics: const ClampingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Drag Indicator
          Center(
            child: Container(
              width: 40,
              height: 4.5,
              margin: const EdgeInsets.only(top: 6, bottom: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.60),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          Text(
            isEditing ? 'Edit Category' : 'Add Category',
            style: const TextStyle(
              fontSize: 18.5,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: Colors.white,
              fontFamily: 'PlusJakartaSans',
            ),
          ),
          const SizedBox(height: 14),

          // Emoji + Name Row
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.16),
                  ),
                ),
                alignment: Alignment.center,
                child: TextField(
                  controller: _emojiController,
                  inputFormatters: [_SingleEmojiFormatter()],
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 20),
                  decoration: InputDecoration(
                    hintText: '🏷️',
                    hintStyle: TextStyle(
                      color: Colors.white.withValues(alpha: 0.40),
                      fontSize: 18,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.16),
                    ),
                  ),
                  alignment: Alignment.centerLeft,
                  child: TextField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'PlusJakartaSans',
                    ),
                    cursorColor: accentColor,
                    decoration: InputDecoration(
                      hintText: 'Category name',
                      hintStyle: TextStyle(
                        color: Colors.white.withValues(alpha: 0.50),
                        fontSize: 13,
                      ),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                    onSubmitted: (_) => _saveCategory(close),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          Text(
            'CATEGORY COLOR',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: 8),
          _buildColorRow(_categoryColors.sublist(0, 5)),
          const SizedBox(height: 8),
          _buildColorRow(_categoryColors.sublist(5, 10)),
          const SizedBox(height: 16),

          GestureDetector(
            onTap: () => _saveCategory(close),
            child: Container(
              height: 44,
              width: double.infinity,
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.20),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: accentColor.withValues(alpha: 0.65),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: accentColor.withValues(alpha: 0.20),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isEditing ? Icons.check_rounded : Icons.add_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isEditing ? 'Save Changes' : 'Add Category',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'PlusJakartaSans',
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

  Widget _buildColorRow(List<Color> colors) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: colors.map((color) {
        final isSelected = color.toARGB32() == _selectedColorValue;
        return GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _selectedColorValue = color.toARGB32());
          },
          behavior: HitTestBehavior.opaque,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: isSelected ? 0.34 : 0.18),
              border: Border.all(
                color: isSelected
                    ? Colors.white.withValues(alpha: 0.92)
                    : color.withValues(alpha: 0.65),
                width: isSelected ? 2.0 : 1.2,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: color.withValues(alpha: 0.45),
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
