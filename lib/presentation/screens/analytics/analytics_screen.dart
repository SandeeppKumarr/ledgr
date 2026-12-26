import 'package:flutter/material.dart';
import '../../../state/vault_state.dart';
import '../../widgets/ambient_glow_orbs.dart';
import '../../widgets/glass_card.dart';
import '../overview/widgets/app_header.dart';
import '../transactions/widgets/category_selector_bar.dart';
import 'widgets/analytics_kpi_hero_card.dart';
import 'widgets/cashflow_trend_card.dart';
import 'widgets/expense_donut_card.dart';
import 'widgets/spending_insights_card.dart';
import 'widgets/timeframe_selector.dart';
import 'widgets/top_merchants_card.dart';

class AnalyticsScreen extends StatefulWidget {
  final VaultState vaultState;
  final VoidCallback? onMenuPressed;
  final VoidCallback? onAvatarPressed;

  const AnalyticsScreen({
    super.key,
    required this.vaultState,
    this.onMenuPressed,
    this.onAvatarPressed,
  });

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _viewportKey = GlobalKey();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final analytics = widget.vaultState.summary?.analytics;
    final totalExpenses = analytics?.totalExpensesCents ?? 0;
    final breakdown = analytics?.categoryBreakdown ?? const [];
    final cashflow = analytics?.monthlyCashflow ?? const [];
    final topMerchants = analytics?.topMerchants ?? const [];
    final selectedPeriod = widget.vaultState.analyticsPeriod;
    final selectedPeriodIndex = TimeframeSelector.periods
        .indexOf(selectedPeriod)
        .clamp(0, TimeframeSelector.periods.length - 1);

    return Stack(
      children: [
        const AmbientGlowOrbs(),
        SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Pinned App Title Bar
              AppHeader(
                onMenuPressed: widget.onMenuPressed ??
                    () => Scaffold.maybeOf(context)?.openDrawer(),
                onAvatarPressed: widget.onAvatarPressed ??
                    () => Scaffold.maybeOf(context)?.openDrawer(),
              ),
              const SizedBox(height: 4),

              // Pinned Timeframe Selector
              TimeframeSelector(
                selectedIndex: selectedPeriodIndex,
                onSelected: (idx) {
                  widget.vaultState
                      .setAnalyticsPeriod(TimeframeSelector.periods[idx]);
                },
              ),

              const SizedBox(height: 16),

              // Clipped Scrollable Viewport — GlassCards keep rounded top corners
              // and 1px specular rim intact underneath the pinned top chrome.
              Expanded(
                child: ClipRect(
                  key: _viewportKey,
                  child: ScrollViewportBoundary(
                    controller: _scrollController,
                    viewportKey: _viewportKey,
                    child: SingleChildScrollView(
                      controller: _scrollController,
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        children: [
                          AnalyticsKpiHeroCard(
                            summary: analytics,
                            periodLabel: selectedPeriod,
                          ),
                          const SizedBox(height: 16),
                          SpendingInsightsCard(
                            summary: analytics,
                            periodLabel: selectedPeriod,
                            onTapLargestExpense: (tx) {
                              final query = tx.payee.trim().isNotEmpty
                                  ? tx.payee.trim()
                                  : CategorySelectorBar.stripLeadingEmoji(
                                      tx.category,
                                    );
                              widget.vaultState.openLedgerWithSearch(query);
                            },
                          ),
                          const SizedBox(height: 16),
                          CashflowTrendCard(
                            cashflow: cashflow,
                          ),
                          const SizedBox(height: 16),
                          ExpenseDonutCard(
                            totalExpensesCents: totalExpenses,
                            breakdown: breakdown,
                            onSelectCategory: (category) {
                              widget.vaultState.openLedgerWithSearch(category);
                            },
                          ),
                          const SizedBox(height: 16),
                          TopMerchantsCard(
                            merchants: topMerchants,
                            onTapMerchant: (merchantName) {
                              widget.vaultState
                                  .openLedgerWithSearch(merchantName);
                            },
                          ),
                          // Clearance above floating navbar (matching Overview's 100px rhythm)
                          const SizedBox(height: 100),
                        ],
                      ),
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
