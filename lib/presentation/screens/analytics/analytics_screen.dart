import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../state/vault_state.dart';
import '../../widgets/ambient_glow_orbs.dart';
import '../overview/widgets/app_header.dart';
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
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Consistent App Title Bar
              const AppHeader(),
              const SizedBox(height: 4),

              // Timeframe Selector (Fixed)
              TimeframeSelector(
                selectedIndex: _selectedPeriodIndex,
                onSelected: (idx) => setState(() => _selectedPeriodIndex = idx),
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
