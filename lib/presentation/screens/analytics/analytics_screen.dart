import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../state/vault_state.dart';
import '../../widgets/ambient_glow_orbs.dart';
import '../overview/widgets/app_header.dart';
import 'widgets/cashflow_trend_card.dart';
import 'widgets/expense_donut_card.dart';
import 'widgets/timeframe_selector.dart';

class AnalyticsScreen extends StatelessWidget {
  final VaultState vaultState;

  const AnalyticsScreen({
    super.key,
    required this.vaultState,
  });

  @override
  Widget build(BuildContext context) {
    final analytics = vaultState.summary?.analytics;
    final totalExpenses = analytics?.totalExpensesCents ?? 0;
    final breakdown = analytics?.categoryBreakdown ?? [];
    final cashflow = analytics?.monthlyCashflow ?? [];
    final selectedPeriodIndex = TimeframeSelector.periods
        .indexOf(vaultState.analyticsPeriod)
        .clamp(0, TimeframeSelector.periods.length - 1);

    return Stack(
      children: [
        const AmbientGlowOrbs(
          primaryColor: AppColors.purpleDeep,
          secondaryColor: AppColors.cyan,
        ),
        SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Consistent App Title Bar
              const AppHeader(),
              const SizedBox(height: 4),

              // Timeframe Selector (Fixed)
              TimeframeSelector(
                selectedIndex: selectedPeriodIndex,
                onSelected: (idx) {
                  vaultState.setAnalyticsPeriod(TimeframeSelector.periods[idx]);
                },
              ),

              const SizedBox(height: 12),

              // Scrollable Cards
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    children: [
                      ExpenseDonutCard(
                        totalExpensesCents: totalExpenses,
                        breakdown: breakdown,
                      ),
                      const SizedBox(height: 20),
                      CashflowTrendCard(
                        cashflow: cashflow,
                      ),
                      const SizedBox(height: 130),
                    ],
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
