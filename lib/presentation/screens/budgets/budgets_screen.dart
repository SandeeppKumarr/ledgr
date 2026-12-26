import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../state/vault_state.dart';
import '../../widgets/ambient_glow_orbs.dart';
import '../../widgets/glass_card.dart';
import '../overview/widgets/app_header.dart';
import 'widgets/budget_category_item.dart';
import 'widgets/monthly_health_card.dart';

class BudgetsScreen extends StatefulWidget {
  final VaultState vaultState;
  final VoidCallback? onMenuPressed;
  final VoidCallback? onAvatarPressed;

  const BudgetsScreen({
    super.key,
    required this.vaultState,
    this.onMenuPressed,
    this.onAvatarPressed,
  });

  @override
  State<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends State<BudgetsScreen> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _viewportKey = GlobalKey();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final summary = widget.vaultState.summary;
    final budgets = summary?.budgets ?? [];

    int totalLimit = 0;
    int totalSpent = 0;
    for (var b in budgets) {
      totalLimit += b.limitCents;
      totalSpent += b.spentCents;
    }

    return Stack(
      children: [
        const AmbientGlowOrbs(),
        SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Consistent Pinned App Title Bar
              AppHeader(
                onMenuPressed: widget.onMenuPressed ??
                    () => Scaffold.maybeOf(context)?.openDrawer(),
                onAvatarPressed: widget.onAvatarPressed ??
                    () => Scaffold.maybeOf(context)?.openDrawer(),
              ),
              const SizedBox(height: 4),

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
                        // Overall Health Card
                        SliverToBoxAdapter(
                          child: MonthlyHealthCard(
                            totalSpent: totalSpent,
                            totalLimit: totalLimit,
                          ),
                        ),

                        const SliverToBoxAdapter(child: SizedBox(height: 16)),

                        // Category Limits Title
                        const SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: 20),
                            child: Text(
                              'CATEGORY LIMITS',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.2,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ),

                        const SliverToBoxAdapter(child: SizedBox(height: 12)),

                        // Budgets List
                        if (budgets.isEmpty)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              child: GlassCard(
                                borderRadius: 20,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 28,
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.06),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.white.withOpacity(0.12),
                                          width: 1.0,
                                        ),
                                      ),
                                      child: Icon(
                                        Icons.pie_chart_outline_rounded,
                                        color: Colors.white.withOpacity(0.65),
                                        size: 21,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    const Text(
                                      'No budget categories yet',
                                      style: TextStyle(
                                        color: AppColors.textPrimary,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    const Text(
                                      'Tap + to set your first monthly limit.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: AppColors.textMuted,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )
                        else
                          SliverPadding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            sliver: SliverList(
                              delegate: SliverChildBuilderDelegate(
                                (context, index) {
                                  final b = budgets[index];
                                  return BudgetCategoryItem(
                                    budget: b,
                                    onDelete: () =>
                                        widget.vaultState.removeBudget(b.id),
                                  );
                                },
                                childCount: budgets.length,
                              ),
                            ),
                          ),

                        // Clearance above floating navbar (matches Overview rhythm)
                        const SliverToBoxAdapter(child: SizedBox(height: 100)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
