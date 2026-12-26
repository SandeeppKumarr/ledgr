import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/vault_haptics.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../domain/models/models.dart';
import '../../../widgets/glass_card.dart';
import '../../transactions/widgets/category_selector_bar.dart';

class ExpenseDonutCard extends StatefulWidget {
  final int totalExpensesCents;
  final List<CategoryBreakdown> breakdown;
  final ValueChanged<String>? onSelectCategory;

  const ExpenseDonutCard({
    super.key,
    required this.totalExpensesCents,
    required this.breakdown,
    this.onSelectCategory,
  });

  @override
  State<ExpenseDonutCard> createState() => _ExpenseDonutCardState();
}

class _ExpenseDonutCardState extends State<ExpenseDonutCard> {
  int? _selectedIndex;

  // Curated mineral tones tuned for smoked Anodized Titanium glass (zero neon glare)
  static const List<Color> _palette = [
    Color(0xFF5FA8D3), // Titanium Steel Blue
    Color(0xFF34D399), // Emerald Sage
    Color(0xFFA78BFA), // Muted Lavender
    Color(0xFFE5A93C), // Warm Ochre
    Color(0xFFE06C7F), // Dusty Rose
    Color(0xFF4ECDC4), // Mineral Teal
    Color(0xFFD4A373), // Brushed Sand
    Color(0xFF94A3B8), // Cool Slate
  ];

  @override
  void didUpdateWidget(covariant ExpenseDonutCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_selectedIndex != null &&
        (widget.totalExpensesCents != oldWidget.totalExpensesCents ||
            widget.breakdown.length != oldWidget.breakdown.length ||
            _selectedIndex! >= widget.breakdown.length)) {
      _selectedIndex = null;
    }
  }

  String _cleanCategory(String raw) {
    final stripped = CategorySelectorBar.stripLeadingEmoji(raw).trim();
    return stripped.isNotEmpty ? stripped : raw;
  }

  void _toggleSelection(int index) {
    if (index < 0 || index >= widget.breakdown.length) return;
    VaultHaptics.selection();
    setState(() {
      _selectedIndex = (_selectedIndex == index) ? null : index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final breakdown = widget.breakdown;
    final hasSelection =
        _selectedIndex != null && _selectedIndex! < breakdown.length;
    final selectedItem = hasSelection ? breakdown[_selectedIndex!] : null;
    final selectedColor = hasSelection
        ? _palette[_selectedIndex! % _palette.length]
        : AppColors.textPrimary;

    final maxCategoryCents = breakdown.fold<int>(
      1,
      (maxVal, item) => math.max(maxVal, item.totalCents),
    );

    final sections = breakdown.asMap().entries.map((entry) {
      final index = entry.key;
      final item = entry.value;
      final baseColor = _palette[index % _palette.length];
      final isSelected = hasSelection && _selectedIndex == index;
      final isDimmed = hasSelection && !isSelected;

      return PieChartSectionData(
        value: item.percentage > 0 ? item.percentage : 1.0,
        color: isDimmed ? baseColor.withValues(alpha: 0.26) : baseColor,
        radius: isSelected ? 26 : (isDimmed ? 18 : 21),
        showTitle: false,
        borderSide: isSelected
            ? BorderSide(
                color: Colors.white.withValues(alpha: 0.45),
                width: 1.0,
              )
            : BorderSide.none,
      );
    }).toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GlassCard(
        padding: const EdgeInsets.all(20),
        borderRadius: 24,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'SPENDING BY CATEGORY',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (breakdown.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3.5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.10),
                        width: 0.9,
                      ),
                    ),
                    child: Text(
                      '${breakdown.length} ${breakdown.length == 1 ? 'category' : 'categories'}',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                        letterSpacing: -0.1,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),

            if (breakdown.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 28),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.05),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.10),
                            width: 1,
                          ),
                        ),
                        child: Icon(
                          Icons.pie_chart_outline_rounded,
                          size: 20,
                          color: Colors.white.withValues(alpha: 0.45),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'No expense data to analyze yet',
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              // Interactive Donut Chart with Dynamic Center Readout
              SizedBox(
                height: 196,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    RepaintBoundary(
                      child: PieChart(
                        PieChartData(
                          startDegreeOffset: -90,
                          sectionsSpace: 2.5,
                          centerSpaceRadius: 58,
                          sections: sections,
                          pieTouchData: PieTouchData(
                            enabled: true,
                            touchCallback: (event, response) {
                              if (event is FlTapUpEvent) {
                                final idx = response
                                    ?.touchedSection?.touchedSectionIndex;
                                if (idx != null &&
                                    idx >= 0 &&
                                    idx < breakdown.length) {
                                  _toggleSelection(idx);
                                }
                              }
                            },
                          ),
                        ),
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                      ),
                    ),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: hasSelection
                          ? () {
                              VaultHaptics.selection();
                              setState(() => _selectedIndex = null);
                            }
                          : null,
                      child: SizedBox(
                        width: 102,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 180),
                          child: selectedItem == null
                              ? Column(
                                  key: const ValueKey('donut_total'),
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        CurrencyFormatter.formatCents(
                                          widget.totalExpensesCents,
                                        ),
                                        style: const TextStyle(
                                          fontSize: 18.5,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textPrimary,
                                          letterSpacing: -0.6,
                                          fontFeatures: [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    const Text(
                                      'Tap slice to focus',
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                )
                              : Column(
                                  key: ValueKey('donut_sel_$_selectedIndex'),
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      _cleanCategory(selectedItem.category),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: selectedColor,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        CurrencyFormatter.formatCents(
                                          selectedItem.totalCents,
                                        ),
                                        style: const TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textPrimary,
                                          letterSpacing: -0.5,
                                          fontFeatures: [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 1),
                                    Text(
                                      '${selectedItem.percentage.toStringAsFixed(1)}%',
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textSecondary,
                                        fontFeatures: [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Ranked Category Rows inside Frosted Inset Panel
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.045),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.09),
                    width: 0.9,
                  ),
                ),
                child: Column(
                  children: [
                    for (int i = 0; i < breakdown.length; i++) ...[
                      _buildBreakdownRow(
                        index: i,
                        item: breakdown[i],
                        color: _palette[i % _palette.length],
                        isSelected: hasSelection && _selectedIndex == i,
                        isDimmed: hasSelection && _selectedIndex != i,
                        ratio: (breakdown[i].totalCents / maxCategoryCents)
                            .clamp(0.02, 1.0),
                      ),
                      if (i < breakdown.length - 1)
                        Divider(
                          height: 1,
                          thickness: 0.6,
                          color: Colors.white.withValues(alpha: 0.06),
                          indent: 24,
                          endIndent: 6,
                        ),
                    ],
                  ],
                ),
              ),

              // Quiet Drill-Down Cue / Ledger Jump Action
              if (widget.onSelectCategory != null) ...[
                const SizedBox(height: 12),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: selectedItem != null
                      ? GestureDetector(
                          key: ValueKey('cta_$_selectedIndex'),
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            VaultHaptics.light();
                            widget.onSelectCategory!(
                              _cleanCategory(selectedItem.category),
                            );
                          },
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: selectedColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: selectedColor.withValues(alpha: 0.30),
                                width: 0.9,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Flexible(
                                  child: Text(
                                    'View ${_cleanCategory(selectedItem.category)} in Ledger',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: selectedColor,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 14,
                                  color: selectedColor,
                                ),
                              ],
                            ),
                          ),
                        )
                      : const Center(
                          key: ValueKey('cta_hint'),
                          child: Text(
                            'Tap a slice or row to inspect & filter in Ledger',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBreakdownRow({
    required int index,
    required CategoryBreakdown item,
    required Color color,
    required bool isSelected,
    required bool isDimmed,
    required double ratio,
  }) {
    final cleanName = _cleanCategory(item.category);
    final txLabel = item.txCount > 0
        ? '${item.txCount} ${item.txCount == 1 ? 'txn' : 'txns'}'
        : null;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _toggleSelection(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.10)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Opacity(
          opacity: isDimmed ? 0.50 : 1.0,
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          cleanName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight:
                                isSelected ? FontWeight.w700 : FontWeight.w500,
                            color: isSelected
                                ? AppColors.textPrimary
                                : AppColors.textSecondary,
                          ),
                        ),
                        if (txLabel != null)
                          Text(
                            txLabel,
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textMuted,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6.5,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${item.percentage.toStringAsFixed(1)}%',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: color,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    CurrencyFormatter.formatCents(item.totalCents),
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              // Razor-thin proportional horizontal fill bar
              Padding(
                padding: const EdgeInsets.only(left: 18),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(100),
                  child: Container(
                    height: 3,
                    width: double.infinity,
                    color: Colors.white.withValues(alpha: 0.06),
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: ratio,
                      child: Container(
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: isSelected ? 0.95 : 0.72),
                          borderRadius: BorderRadius.circular(100),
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
    );
  }
}
