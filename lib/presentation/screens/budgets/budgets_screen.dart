import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/vault_haptics.dart';
import '../../../../domain/models/models.dart';
import '../../../state/vault_state.dart';
import '../../widgets/ambient_glow_orbs.dart';
import '../../widgets/glass_card.dart';
import '../overview/widgets/app_header.dart';
import 'widgets/add_budget_sheet.dart';
import 'widgets/budget_alerts_strip.dart';
import 'widgets/budget_category_item.dart';
import 'widgets/goals_section.dart';
import 'widgets/monthly_health_card.dart';

enum _BudgetTab { limits, goals }
enum _BudgetFilter { all, onTrack, atRisk, over }

class BudgetsScreen extends StatefulWidget {
  final VaultState vaultState;
  final VoidCallback? onMenuPressed;
  final VoidCallback? onAvatarPressed;
  final ValueChanged<Budget>? onEditBudget;
  final ValueChanged<String>? onAddBudgetForCategory;

  const BudgetsScreen({
    super.key,
    required this.vaultState,
    this.onMenuPressed,
    this.onAvatarPressed,
    this.onEditBudget,
    this.onAddBudgetForCategory,
  });

  @override
  State<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends State<BudgetsScreen> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _viewportKey = GlobalKey();
  final ScrollController _goalsScrollController = ScrollController();
  final GlobalKey _goalsViewportKey = GlobalKey();
  _BudgetTab _activeSection = _BudgetTab.limits;
  _BudgetFilter _selectedFilter = _BudgetFilter.all;

  @override
  void dispose() {
    _scrollController.dispose();
    _goalsScrollController.dispose();
    super.dispose();
  }

  void _openBudgetSheet({Budget? initialBudget, String? initialCategory}) {
    VaultHaptics.light();
    if (initialBudget != null && widget.onEditBudget != null) {
      widget.onEditBudget!(initialBudget);
      return;
    }
    if (initialCategory != null && widget.onAddBudgetForCategory != null) {
      widget.onAddBudgetForCategory!(initialCategory);
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.58),
      builder: (_) => AddBudgetSheet(
        vaultState: widget.vaultState,
        isEmbedded: false,
        initialBudget: initialBudget,
        initialCategory: initialCategory,
        onSave: (name, category, limitCents) => widget.vaultState.updateBudget(
          name: name,
          category: category,
          limitCents: limitCents,
        ),
        onDelete: initialBudget == null
            ? null
            : () => _handleDeleteBudget(initialBudget),
      ),
    );
  }

  Future<void> _handleDeleteBudget(Budget budget) async {
    VaultHaptics.medium();
    final removed = await widget.vaultState.removeBudget(budget.id);
    if (!removed || !mounted) return;

    final label =
        budget.name.trim().isNotEmpty ? budget.name.trim() : budget.category;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.sheetSurface,
          elevation: 0,
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 96),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: AppColors.ink(0.14),
              width: 0.9,
            ),
          ),
          duration: const Duration(seconds: 4),
          content: Text(
            'Removed "$label" limit',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          action: SnackBarAction(
            label: 'UNDO',
            textColor: AppColors.emerald,
            onPressed: () {
              widget.vaultState.updateBudget(
                name: budget.name,
                category: budget.category,
                limitCents: budget.limitCents,
                period: budget.period,
              );
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final summary = widget.vaultState.summary;
    final budgets = summary?.budgets ?? const <Budget>[];
    final unbudgetedSpends =
        summary?.unbudgetedSpends ?? const <UnbudgetedCategorySpend>[];

    int totalLimit = 0;
    int totalSpent = 0;
    int nonMonthlyCount = 0;
    int onTrackCount = 0;
    int atRiskCount = 0;
    int overCount = 0;
    final filteredBudgets = <Budget>[];

    for (final b in budgets) {
      if (b.period.toUpperCase() == 'MONTHLY') {
        totalLimit += b.limitCents;
        totalSpent += b.spentCents;
      } else {
        nonMonthlyCount++;
      }

      final metrics = BudgetPaceMetrics.fromBudget(b, now: now);
      switch (metrics.status) {
        case BudgetStatus.onTrack:
          onTrackCount++;
          break;
        case BudgetStatus.atRisk:
          atRiskCount++;
          break;
        case BudgetStatus.over:
          overCount++;
          break;
      }

      final matches = switch (_selectedFilter) {
        _BudgetFilter.all => true,
        _BudgetFilter.onTrack => metrics.isOnTrack,
        _BudgetFilter.atRisk => metrics.isAtRisk,
        _BudgetFilter.over => metrics.isOver,
      };
      if (matches) {
        filteredBudgets.add(b);
      }
    }

    return Stack(
      children: [
        const AmbientGlowOrbs(),
        SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Pinned App Header
              AppHeader(
                onMenuPressed: widget.onMenuPressed ??
                    () => Scaffold.maybeOf(context)?.openDrawer(),
                onAvatarPressed: widget.onAvatarPressed ??
                    () => Scaffold.maybeOf(context)?.openDrawer(),
              ),

              // Pinned Section Switch: Limits | Goals
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: AppColors.pillFill,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.ink(0.10),
                      width: 0.9,
                    ),
                  ),
                  child: Row(
                    children: [
                      for (final tab in _BudgetTab.values)
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              VaultHaptics.selection();
                              setState(() => _activeSection = tab);
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: _activeSection == tab
                                    ? AppColors.pillSelected
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(11),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                tab == _BudgetTab.limits
                                    ? 'Spending Limits'
                                    : 'Saving Goals (${widget.vaultState.savingsGoals.length})',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: _activeSection == tab
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: _activeSection == tab
                                      ? AppColors.textPrimary
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              if (_activeSection == _BudgetTab.goals)
                Expanded(
                  child: ClipRect(
                    key: _goalsViewportKey,
                    child: ScrollViewportBoundary(
                      controller: _goalsScrollController,
                      viewportKey: _goalsViewportKey,
                      child: SingleChildScrollView(
                        controller: _goalsScrollController,
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.only(bottom: 100),
                        child: AnimatedBuilder(
                          animation: widget.vaultState,
                          builder: (_, __) =>
                              GoalsSection(vaultState: widget.vaultState),
                        ),
                      ),
                    ),
                  ),
                )
              else ...[
                // Pinned Status Filter Strip (matches Ledger's FilterChipsRow)
                _BudgetStatusFilterStrip(
                selected: _selectedFilter,
                allCount: budgets.length,
                onTrackCount: onTrackCount,
                atRiskCount: atRiskCount,
                overCount: overCount,
                onSelected: (filter) {
                  setState(() => _selectedFilter = filter);
                },
              ),

              // Clipped Scrollable Viewport — GlassCards keep rounded top corners
              // and specular glass rim intact as they scroll under the top chrome.
              Expanded(
                child: ClipRect(
                  key: _viewportKey,
                  child: ScrollViewportBoundary(
                    controller: _scrollController,
                    viewportKey: _viewportKey,
                    child: CustomScrollView(
                      controller: _scrollController,
                      physics: const BouncingScrollPhysics(),
                      slivers: [
                        // 1. Safe-to-Spend Hero Health Card
                        SliverToBoxAdapter(
                          child: MonthlyHealthCard(
                            totalSpent: totalSpent,
                            totalLimit: totalLimit,
                            nonMonthlyCount: nonMonthlyCount,
                            now: now,
                          ),
                        ),

                        // 2. Smart Alerts + Unbudgeted One-Tap Limits
                        SliverToBoxAdapter(
                          child: BudgetAlertsStrip(
                            budgets: budgets,
                            unbudgetedSpends: unbudgetedSpends,
                            now: now,
                            onBudgetTap: (b) => _openBudgetSheet(initialBudget: b),
                            onAddUnbudgetedTap: (category) =>
                                _openBudgetSheet(initialCategory: category),
                          ),
                        ),

                        const SliverToBoxAdapter(child: SizedBox(height: 20)),

                        // 3. CATEGORY LIMITS Section Header + Count + + New Button
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Row(
                              children: [
                                Text(
                                  'CATEGORY LIMITS',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.2,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.ink(0.06),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color:
                                          AppColors.ink(0.10),
                                      width: 0.7,
                                    ),
                                  ),
                                  child: Text(
                                    _selectedFilter == _BudgetFilter.all
                                        ? '${budgets.length}'
                                        : '${filteredBudgets.length}/${budgets.length}',
                                    style: TextStyle(
                                      fontSize: 10.0,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textSecondary,
                                      fontFeatures: [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SliverToBoxAdapter(child: SizedBox(height: 12)),

                        // 4. Category Limits List or Calm Empty States
                        if (budgets.isEmpty)
                          SliverToBoxAdapter(
                            child: _buildNoBudgetsEmptyState(),
                          )
                        else if (filteredBudgets.isEmpty)
                          SliverToBoxAdapter(
                            child: _buildFilteredEmptyState(),
                          )
                        else ...[
                          SliverPadding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            sliver: SliverList(
                              delegate: SliverChildBuilderDelegate(
                                (context, index) {
                                  final b = filteredBudgets[index];
                                  return BudgetCategoryItem(
                                    budget: b,
                                    now: now,
                                    onTap: () =>
                                        _openBudgetSheet(initialBudget: b),
                                    onDelete: () => _handleDeleteBudget(b),
                                  );
                                },
                                childCount: filteredBudgets.length,
                              ),
                            ),
                          ),
                        ],

                        // Clearance above floating liquid glass navbar
                        const SliverToBoxAdapter(child: SizedBox(height: 100)),
                      ],
                    ),
                  ),
                ),
              ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNoBudgetsEmptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GlassCard(
        borderRadius: 20,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.ink(0.06),
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.ink(0.12),
                  width: 1.0,
                ),
              ),
              child: Icon(
                Icons.pie_chart_outline_rounded,
                color: AppColors.ink(0.65),
                size: 21,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'No budget categories yet',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Tap + in the bar below to set your first limit.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 12.5,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilteredEmptyState() {
    final (title, subtitle) = switch (_selectedFilter) {
      _BudgetFilter.onTrack => (
          'No budgets on track',
          'Adjust a limit or check categories running hot.',
        ),
      _BudgetFilter.atRisk => (
          'Nothing pacing hot',
          'Every category within limits is comfortably paced.',
        ),
      _BudgetFilter.over => (
          'Zero limits exceeded',
          'Great discipline — no budgets are over limit right now.',
        ),
      _BudgetFilter.all => (
          'No budgets found',
          'Add your first category limit to get started.',
        ),
    };

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GlassCard(
        borderRadius: 20,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _selectedFilter == _BudgetFilter.over ||
                      _selectedFilter == _BudgetFilter.atRisk
                  ? Icons.check_circle_outline_rounded
                  : Icons.filter_list_rounded,
              size: 24,
              color: _selectedFilter == _BudgetFilter.over ||
                      _selectedFilter == _BudgetFilter.atRisk
                  ? AppColors.emerald.withValues(alpha: 0.85)
                  : AppColors.textSecondary,
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 14.0,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 12.0,
              ),
            ),
            const SizedBox(height: 14),
            GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _selectedFilter = _BudgetFilter.all);
              },
              behavior: HitTestBehavior.opaque,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 7.5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.ink(0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.ink(0.16),
                    width: 0.85,
                  ),
                ),
                child: Text(
                  'Show All Limits',
                  style: TextStyle(
                    fontSize: 12.0,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BudgetStatusFilterStrip extends StatelessWidget {
  final _BudgetFilter selected;
  final int allCount;
  final int onTrackCount;
  final int atRiskCount;
  final int overCount;
  final ValueChanged<_BudgetFilter> onSelected;

  const _BudgetStatusFilterStrip({
    required this.selected,
    required this.allCount,
    required this.onTrackCount,
    required this.atRiskCount,
    required this.overCount,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        filter: _BudgetFilter.all,
        label: 'All',
        count: allCount,
        dotColor: null,
      ),
      (
        filter: _BudgetFilter.onTrack,
        label: 'On Track',
        count: onTrackCount,
        dotColor: onTrackCount > 0 ? AppColors.emerald : null,
      ),
      (
        filter: _BudgetFilter.atRisk,
        label: 'At Risk',
        count: atRiskCount,
        dotColor: atRiskCount > 0 ? AppColors.amber : null,
      ),
      (
        filter: _BudgetFilter.over,
        label: 'Over',
        count: overCount,
        dotColor: overCount > 0 ? AppColors.coralText : null,
      ),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 4, 0, 10),
      child: SizedBox(
        height: 36,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (context, index) {
            final item = items[index];
            final isSelected = selected == item.filter;
            return GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                onSelected(item.filter);
              },
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(horizontal: 13),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.ink(0.12)
                      : AppColors.ink(0.05),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.ink(0.24)
                        : AppColors.ink(0.10),
                    width: 1.0,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (item.dotColor != null) ...[
                      Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          color: item.dotColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      item.label,
                      style: TextStyle(
                        fontSize: 12.0,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                        letterSpacing: -0.1,
                        color: isSelected
                            ? AppColors.textPrimary
                            : AppColors.textSecondary,
                      ),
                    ),
                    if (allCount > 0) ...[
                      const SizedBox(width: 5.5),
                      Text(
                        '${item.count}',
                        style: TextStyle(
                          fontSize: 11.0,
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: isSelected
                              ? AppColors.textSecondary
                              : AppColors.textMuted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
