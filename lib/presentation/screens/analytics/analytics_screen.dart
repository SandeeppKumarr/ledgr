import 'package:flutter/material.dart';
import '../../../state/vault_state.dart';
import '../../widgets/ambient_glow_orbs.dart';
import '../../widgets/glass_card.dart';
import '../overview/widgets/app_header.dart';
import 'widgets/cashflow_trend_card.dart';
import 'widgets/expense_donut_card.dart';
import 'widgets/timeframe_selector.dart';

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
    final breakdown = analytics?.categoryBreakdown ?? [];
    final cashflow = analytics?.monthlyCashflow ?? [];
    final selectedPeriodIndex = TimeframeSelector.periods
        .indexOf(widget.vaultState.analyticsPeriod)
        .clamp(0, TimeframeSelector.periods.length - 1);

    return Stack(
      children: [
        const AmbientGlowOrbs(),
        SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Consistent App Title Bar
              AppHeader(
                onMenuPressed: widget.onMenuPressed ??
                    () => Scaffold.maybeOf(context)?.openDrawer(),
                onAvatarPressed: widget.onAvatarPressed ??
                    () => Scaffold.maybeOf(context)?.openDrawer(),
              ),
              const SizedBox(height: 4),

              // Timeframe Selector (Fixed)
              TimeframeSelector(
                selectedIndex: selectedPeriodIndex,
                onSelected: (idx) {
                  widget.vaultState
                      .setAnalyticsPeriod(TimeframeSelector.periods[idx]);
                },
              ),

              const SizedBox(height: 16),

              // Clipped Scrollable Viewport — GlassCards keep their rounded top corners
              // and glass rim intact as they scroll underneath the pinned header/timeframe chrome.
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
                          ExpenseDonutCard(
                            totalExpensesCents: totalExpenses,
                            breakdown: breakdown,
                          ),
                          const SizedBox(height: 16),
                          CashflowTrendCard(
                            cashflow: cashflow,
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
