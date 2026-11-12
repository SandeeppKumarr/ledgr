import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../state/vault_state.dart';
import '../../widgets/ambient_glow_orbs.dart';
import 'widgets/add_budget_sheet.dart';
import 'widgets/budget_category_item.dart';
import 'widgets/monthly_health_card.dart';

class BudgetsScreen extends StatelessWidget {
  final VaultState vaultState;

  const BudgetsScreen({
    super.key,
    required this.vaultState,
  });

  void _showAddBudget(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddBudgetSheet(
        onSave: (cat, limit) => vaultState.updateBudget(category: cat, limitCents: limit),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final summary = vaultState.summary;
    final budgets = summary?.budgets ?? [];
    
    int totalLimit = 0;
    int totalSpent = 0;
    for (var b in budgets) {
      totalLimit += b.limitCents;
      totalSpent += b.spentCents;
    }

    return Stack(
      children: [
        const AmbientGlowOrbs(
          primaryColor: AppColors.amber,
          secondaryColor: AppColors.cyan,
        ),
        SafeArea(
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // Header
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Monthly Budgets',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline_rounded, color: AppColors.cyan, size: 28),
                        onPressed: () => _showAddBudget(context),
                      ),
                    ],
                  ),
                ),
              ),

              // Overall Health Card
              SliverToBoxAdapter(
                child: MonthlyHealthCard(
                  totalSpent: totalSpent,
                  totalLimit: totalLimit,
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 20)),

              // Category Limits Title
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    'CATEGORY LIMITS',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 10)),

              // Budgets List
              if (budgets.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
                    child: Center(
                      child: Text(
                        'No budget categories yet. Tap + to create one!',
                        style: TextStyle(color: AppColors.textMuted, fontSize: 13),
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
                          onDelete: () => vaultState.removeBudget(b.id),
                        );
                      },
                      childCount: budgets.length,
                    ),
                  ),
                ),

              const SliverToBoxAdapter(child: SizedBox(height: 130)),
            ],
          ),
        ),
      ],
    );
  }
}
