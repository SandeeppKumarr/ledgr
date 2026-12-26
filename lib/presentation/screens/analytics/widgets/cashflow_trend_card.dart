import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/vault_haptics.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../domain/models/models.dart';
import '../../../widgets/glass_card.dart';

class CashflowTrendCard extends StatefulWidget {
  final List<MonthlyCashflow> cashflow;

  const CashflowTrendCard({
    super.key,
    required this.cashflow,
  });

  @override
  State<CashflowTrendCard> createState() => _CashflowTrendCardState();
}

class _CashflowTrendCardState extends State<CashflowTrendCard> {
  // 0 = Bars (Income vs Expenses), 1 = Net (Monthly Net Cash Flow line)
  int _mode = 0;

  static const LinearGradient _incomeBarGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFF34D399),
      AppColors.emerald,
    ],
  );

  static const LinearGradient _expenseBarGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      AppColors.coralText,
      AppColors.coral,
    ],
  );

  double _computeNiceInterval(double range, int targetSteps) {
    if (range <= 0) return 100.0;
    final rough = range / targetSteps;
    final magnitude =
        math.pow(10, (math.log(rough) / math.ln10).floor()).toDouble();
    final residual = rough / magnitude;
    final double nice;
    if (residual <= 1.0) {
      nice = 1.0;
    } else if (residual <= 2.0) {
      nice = 2.0;
    } else if (residual <= 2.5) {
      nice = 2.5;
    } else if (residual <= 5.0) {
      nice = 5.0;
    } else {
      nice = 10.0;
    }
    return nice * magnitude;
  }

  @override
  Widget build(BuildContext context) {
    final cashflow = widget.cashflow;
    final maxBarCents = cashflow.fold<int>(
      0,
      (maxVal, item) =>
          math.max(maxVal, math.max(item.incomeCents, item.expenseCents)),
    );
    final hasData = cashflow.isNotEmpty && maxBarCents > 0;

    MonthlyCashflow? bestMonth;
    int avgNetCents = 0;
    if (hasData) {
      int sumNet = 0;
      for (final item in cashflow) {
        sumNet += item.netCents;
        if (bestMonth == null || item.netCents > bestMonth.netCents) {
          bestMonth = item;
        }
      }
      avgNetCents = (sumNet / cashflow.length).round();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GlassCard(
        padding: const EdgeInsets.all(20),
        borderRadius: 24,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header + Bars | Net toggle
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'CASH FLOW TREND',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                _buildModeToggle(),
              ],
            ),
            const SizedBox(height: 12),

            // Subtle Legend Row
            Row(
              children: [
                if (_mode == 0) ...[
                  _buildLegendDot('Income', AppColors.emerald),
                  const SizedBox(width: 12),
                  _buildLegendDot('Expenses', AppColors.coralText),
                ] else ...[
                  _buildLegendDot(
                    'Net cash flow',
                    avgNetCents >= 0 ? AppColors.emerald : AppColors.coralText,
                  ),
                ],
                const Spacer(),
                if (hasData)
                  const Text(
                    'Tap to inspect',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),

            // Inset Chart Frame
            Container(
              height: 204,
              padding: const EdgeInsets.fromLTRB(6, 16, 14, 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.08),
                  width: 0.9,
                ),
              ),
              child: !hasData
                  ? _buildEmptyState()
                  : AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeIn,
                      child: _mode == 0
                          ? _buildBarChart(cashflow, maxBarCents)
                          : _buildNetLineChart(cashflow),
                    ),
            ),
            const SizedBox(height: 12),

            // Compact Footer Strip (Best Month & Avg Net)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.08),
                  width: 0.85,
                ),
              ),
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    Expanded(
                      child: _buildFooterStat(
                        label: 'BEST MONTH',
                        value: bestMonth != null
                            ? '${bestMonth.monthName} · ${CurrencyFormatter.formatCents(bestMonth.netCents, showSign: bestMonth.netCents != 0, compact: true)}'
                            : '—',
                        valueColor: bestMonth == null
                            ? AppColors.textMuted
                            : (bestMonth.netCents >= 0
                                ? AppColors.emerald
                                : AppColors.coralText),
                      ),
                    ),
                    Container(
                      width: 0.8,
                      margin: const EdgeInsets.symmetric(horizontal: 12),
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                    Expanded(
                      child: _buildFooterStat(
                        label: 'AVG NET',
                        value: hasData
                            ? '${CurrencyFormatter.formatCents(avgNetCents, showSign: avgNetCents != 0, compact: true)}/mo'
                            : '—',
                        valueColor: !hasData
                            ? AppColors.textMuted
                            : (avgNetCents >= 0
                                ? AppColors.emerald
                                : AppColors.coralText),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModeToggle() {
    const labels = ['Bars', 'Net'];
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.10),
          width: 0.9,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(labels.length, (idx) {
          final isSelected = _mode == idx;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              if (_mode == idx) return;
              VaultHaptics.selection();
              setState(() => _mode = idx);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4.5),
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white.withValues(alpha: 0.15)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(
                  color: isSelected
                      ? Colors.white.withValues(alpha: 0.16)
                      : Colors.transparent,
                  width: 0.85,
                ),
              ),
              child: Text(
                labels[idx],
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildLegendDot(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6.5,
          height: 6.5,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5.5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
            letterSpacing: -0.1,
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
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
              _mode == 0 ? Icons.bar_chart_rounded : Icons.show_chart_rounded,
              size: 20,
              color: Colors.white.withValues(alpha: 0.45),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'No cashflow data for this period',
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBarChart(List<MonthlyCashflow> cashflow, int maxBarCents) {
    final maxDollars = maxBarCents / 100.0;
    final interval = _computeNiceInterval(maxDollars * 1.12, 3);
    final chartMaxY = math.max(interval, (maxDollars * 1.05 / interval).ceil() * interval);
    final barWidth = cashflow.length > 8
        ? 5.5
        : (cashflow.length > 5 ? 8.5 : 12.0);
    final labelFontSize = cashflow.length > 9 ? 9.5 : 10.5;

    return RepaintBoundary(
      key: const ValueKey('cashflow_bars'),
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: chartMaxY,
          minY: 0,
          barTouchData: BarTouchData(
            enabled: true,
            handleBuiltInTouches: true,
            touchTooltipData: BarTouchTooltipData(
              fitInsideHorizontally: true,
              fitInsideVertically: true,
              tooltipBorderRadius: BorderRadius.circular(12),
              tooltipPadding: const EdgeInsets.symmetric(
                horizontal: 11,
                vertical: 8,
              ),
              tooltipMargin: 10,
              getTooltipColor: (_) => const Color(0xF011151E),
              tooltipBorder: BorderSide(
                color: Colors.white.withValues(alpha: 0.16),
                width: 0.9,
              ),
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                if (groupIndex < 0 || groupIndex >= cashflow.length) {
                  return null;
                }
                final item = cashflow[groupIndex];
                final netColor = item.netCents >= 0
                    ? AppColors.emerald
                    : AppColors.coralText;
                return BarTooltipItem(
                  '${item.monthName}\n',
                  const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    height: 1.4,
                  ),
                  textAlign: TextAlign.left,
                  children: [
                    TextSpan(
                      text: 'In  ${CurrencyFormatter.formatCents(item.incomeCents, showSign: item.incomeCents > 0)}\n',
                      style: const TextStyle(
                        color: AppColors.emerald,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        height: 1.38,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    TextSpan(
                      text: 'Out ${item.expenseCents > 0 ? CurrencyFormatter.formatCents(-item.expenseCents) : CurrencyFormatter.formatCents(0)}\n',
                      style: const TextStyle(
                        color: AppColors.coralText,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        height: 1.38,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    TextSpan(
                      text: 'Net ${CurrencyFormatter.formatCents(item.netCents, showSign: item.netCents != 0)}',
                      style: TextStyle(
                        color: netColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        height: 1.45,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          titlesData: FlTitlesData(
            show: true,
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                getTitlesWidget: (value, meta) {
                  final idx = value.toInt();
                  if (idx >= 0 && idx < cashflow.length) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 7),
                      child: Text(
                        cashflow[idx].monthName,
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: labelFontSize,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 46,
                interval: interval,
                getTitlesWidget: (value, meta) {
                  if (value < 0) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        CurrencyFormatter.formatCents(
                          (value * 100).round(),
                          compact: true,
                        ),
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
          ),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: interval,
            getDrawingHorizontalLine: (_) => FlLine(
              color: Colors.white.withValues(alpha: 0.06),
              strokeWidth: 0.8,
            ),
          ),
          borderData: FlBorderData(
            show: true,
            border: Border(
              bottom: BorderSide(
                color: Colors.white.withValues(alpha: 0.12),
                width: 1,
              ),
            ),
          ),
          barGroups: cashflow.asMap().entries.map((entry) {
            final idx = entry.key;
            final item = entry.value;
            return BarChartGroupData(
              x: idx,
              barsSpace: 3,
              barRods: [
                BarChartRodData(
                  toY: item.incomeCents / 100.0,
                  gradient: _incomeBarGradient,
                  width: barWidth,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(4),
                  ),
                ),
                BarChartRodData(
                  toY: item.expenseCents / 100.0,
                  gradient: _expenseBarGradient,
                  width: barWidth,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(4),
                  ),
                ),
              ],
            );
          }).toList(),
        ),
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  Widget _buildNetLineChart(List<MonthlyCashflow> cashflow) {
    final spots = <FlSpot>[];
    double minNet = 0.0;
    double maxNet = 0.0;
    for (int i = 0; i < cashflow.length; i++) {
      final val = cashflow[i].netCents / 100.0;
      spots.add(FlSpot(i.toDouble(), val));
      if (val < minNet) minNet = val;
      if (val > maxNet) maxNet = val;
    }

    // Always include zero baseline and safe non-zero span
    if (minNet == maxNet) {
      minNet = -100.0;
      maxNet = 100.0;
    }
    final rawRange = maxNet - minNet;
    final interval = _computeNiceInterval(rawRange * 1.18, 3);
    final chartMinY = minNet < 0 ? (minNet / interval).floor() * interval : 0.0;
    final chartMaxY = maxNet > 0
        ? (maxNet / interval).ceil() * interval
        : math.max(interval, 0.0);
    final safeMaxY = chartMaxY <= chartMinY ? chartMinY + interval : chartMaxY;

    final isSinglePoint = cashflow.length == 1;
    final labelFontSize = cashflow.length > 9 ? 9.5 : 10.5;
    final overallNet = cashflow.fold<int>(0, (acc, e) => acc + e.netCents);
    final primaryLineColor = overallNet >= 0
        ? AppColors.emerald
        : AppColors.coralText;

    // Subtle vertical gradient coloring positive vs negative sides when crossing 0
    final crossesZero = minNet < 0 && maxNet > 0;
    final double zeroStop = crossesZero
        ? (maxNet / (maxNet - minNet)).clamp(0.08, 0.92)
        : 0.5;

    final lineGradient = crossesZero
        ? LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: const [
              Color(0xFF34D399),
              AppColors.emerald,
              AppColors.coralText,
              AppColors.coralText,
            ],
            stops: [0.0, zeroStop, math.min(1.0, zeroStop + 0.01), 1.0],
          )
        : LinearGradient(
            colors: [primaryLineColor, primaryLineColor],
          );

    return RepaintBoundary(
      key: const ValueKey('cashflow_net_line'),
      child: LineChart(
        LineChartData(
          minX: isSinglePoint ? -0.5 : 0.0,
          maxX: isSinglePoint ? 0.5 : (cashflow.length - 1).toDouble(),
          minY: chartMinY,
          maxY: safeMaxY,
          lineTouchData: LineTouchData(
            enabled: true,
            handleBuiltInTouches: true,
            getTouchedSpotIndicator: (barData, spotIndexes) {
              return spotIndexes.map((idx) {
                final val = barData.spots[idx].y;
                final dotColor =
                    val >= 0 ? AppColors.emerald : AppColors.coralText;
                return TouchedSpotIndicatorData(
                  FlLine(
                    color: Colors.white.withValues(alpha: 0.24),
                    strokeWidth: 1,
                    dashArray: const [4, 3],
                  ),
                  FlDotData(
                    show: true,
                    getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                      radius: 4.5,
                      color: dotColor,
                      strokeWidth: 2,
                      strokeColor: const Color(0xFF0B0E14),
                    ),
                  ),
                );
              }).toList();
            },
            touchTooltipData: LineTouchTooltipData(
              fitInsideHorizontally: true,
              fitInsideVertically: true,
              tooltipBorderRadius: BorderRadius.circular(12),
              tooltipPadding: const EdgeInsets.symmetric(
                horizontal: 11,
                vertical: 8,
              ),
              tooltipMargin: 12,
              getTooltipColor: (_) => const Color(0xF011151E),
              tooltipBorder: BorderSide(
                color: Colors.white.withValues(alpha: 0.16),
                width: 0.9,
              ),
              getTooltipItems: (touchedSpots) {
                return touchedSpots.map((spot) {
                  final idx = spot.x.round();
                  if (idx < 0 || idx >= cashflow.length) return null;
                  final item = cashflow[idx];
                  final netColor = item.netCents >= 0
                      ? AppColors.emerald
                      : AppColors.coralText;
                  return LineTooltipItem(
                    '${item.monthName}\n',
                    const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.left,
                    children: [
                      TextSpan(
                        text: 'Net ${CurrencyFormatter.formatCents(item.netCents, showSign: item.netCents != 0)}\n',
                        style: TextStyle(
                          color: netColor,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          height: 1.4,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      TextSpan(
                        text: 'In ${CurrencyFormatter.formatCents(item.incomeCents, compact: true)} · Out ${CurrencyFormatter.formatCents(item.expenseCents, compact: true)}',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          height: 1.45,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  );
                }).toList();
              },
            ),
          ),
          extraLinesData: ExtraLinesData(
            horizontalLines: [
              HorizontalLine(
                y: 0,
                color: Colors.white.withValues(alpha: 0.22),
                strokeWidth: 1.0,
                dashArray: const [4, 4],
              ),
            ],
          ),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: interval,
            getDrawingHorizontalLine: (_) => FlLine(
              color: Colors.white.withValues(alpha: 0.06),
              strokeWidth: 0.8,
            ),
          ),
          borderData: FlBorderData(
            show: true,
            border: Border(
              bottom: BorderSide(
                color: Colors.white.withValues(alpha: 0.12),
                width: 1,
              ),
            ),
          ),
          titlesData: FlTitlesData(
            show: true,
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                interval: 1,
                getTitlesWidget: (value, meta) {
                  if ((value - value.roundToDouble()).abs() > 0.01) {
                    return const SizedBox.shrink();
                  }
                  final idx = value.round();
                  if (idx >= 0 && idx < cashflow.length) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 7),
                      child: Text(
                        cashflow[idx].monthName,
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: labelFontSize,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 46,
                interval: interval,
                getTitlesWidget: (value, meta) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        CurrencyFormatter.formatCents(
                          (value * 100).round(),
                          compact: true,
                        ),
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: !isSinglePoint,
              preventCurveOverShooting: true,
              curveSmoothness: 0.28,
              barWidth: 2.5,
              isStrokeCapRound: true,
              gradient: lineGradient,
              dotData: FlDotData(
                show: true,
                getDotPainter: (spot, _, _, _) {
                  final dotColor = spot.y >= 0
                      ? AppColors.emerald
                      : AppColors.coralText;
                  return FlDotCirclePainter(
                    radius: isSinglePoint ? 4.5 : 2.8,
                    color: dotColor,
                    strokeWidth: 1.5,
                    strokeColor: const Color(0xFF0B0E14),
                  );
                },
              ),
              belowBarData: BarAreaData(
                show: !isSinglePoint,
                applyCutOffY: true,
                cutOffY: 0,
                gradient: crossesZero
                    ? LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          AppColors.emerald.withValues(alpha: 0.22),
                          AppColors.emerald.withValues(alpha: 0.03),
                          AppColors.coralText.withValues(alpha: 0.03),
                          AppColors.coralText.withValues(alpha: 0.18),
                        ],
                        stops: [
                          0.0,
                          zeroStop,
                          math.min(1.0, zeroStop + 0.01),
                          1.0,
                        ],
                      )
                    : LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: maxNet <= 0
                            ? [
                                AppColors.coralText.withValues(alpha: 0.03),
                                AppColors.coralText.withValues(alpha: 0.20),
                              ]
                            : [
                                AppColors.emerald.withValues(alpha: 0.22),
                                AppColors.emerald.withValues(alpha: 0.0),
                              ],
                      ),
              ),
            ),
          ],
        ),
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  Widget _buildFooterStat({
    required String label,
    required String value,
    required Color valueColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.9,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: valueColor,
              letterSpacing: -0.2,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}
