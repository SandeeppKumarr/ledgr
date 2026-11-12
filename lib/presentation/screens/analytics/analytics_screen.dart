import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../state/vault_state.dart';
import '../../widgets/ambient_glow_orbs.dart';
import 'widgets/cashflow_trend_card.dart';
import 'widgets/expense_donut_card.dart';
import 'widgets/timeframe_selector.dart';

class AnalyticsScreen extends StatefulWidget {
  final VaultState vaultState;

  const AnalyticsScreen({
    super.key,
    required this.vaultState,
  });

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  int _selectedPeriodIndex = 0;

  @override
  Widget build(BuildContext context) {
    final analytics = widget.vaultState.summary?.analytics;
    final totalExpenses = analytics?.totalExpensesCents ?? 0;
    final breakdown = analytics?.categoryBreakdown ?? [];
    final cashflow = analytics?.monthlyCashflow ?? [];

    return Stack(
      children: [
        const AmbientGlowOrbs(
          primaryColor: AppColors.purpleDeep,
          secondaryColor: AppColors.cyan,
        ),
        SafeArea(
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  child: Text(
                    'Financial Analytics',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: TimeframeSelector(
                  selectedIndex: _selectedPeriodIndex,
                  onSelected: (idx) => setState(() => _selectedPeriodIndex = idx),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 16)),
              SliverToBoxAdapter(
                child: ExpenseDonutCard(
                  totalExpensesCents: totalExpenses,
                  breakdown: breakdown,
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 20)),
              SliverToBoxAdapter(
                child: CashflowTrendCard(
                  cashflow: cashflow,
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
