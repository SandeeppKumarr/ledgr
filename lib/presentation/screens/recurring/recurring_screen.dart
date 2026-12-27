import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' hide GlassCard;
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/vault_haptics.dart';
import '../../../domain/models/models.dart';
import '../../../state/vault_state.dart';
import '../../widgets/ambient_glow_orbs.dart';
import '../../widgets/floating_plus_morph.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/ledgr_toast.dart';
import '../overview/widgets/delete_confirm_sheet.dart';
import '../transactions/widgets/category_selector_bar.dart';
import 'widgets/log_recurring_sheet.dart';

enum _RecurringFilter { all, due, active, paused }

enum _RecurringMorphMode {
  form,
  confirmMarkPaid,
  confirmUnmark,
  confirmSkip,
  confirmTogglePause,
  confirmDelete,
}

class RecurringScreen extends StatefulWidget {
  final VaultState vaultState;

  const RecurringScreen({
    super.key,
    required this.vaultState,
  });

  @override
  State<RecurringScreen> createState() => _RecurringScreenState();
}

class _RecurringScreenState extends State<RecurringScreen>
    with SingleTickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _viewportKey = GlobalKey();
  final FloatingPlusMorphController _morphController =
      FloatingPlusMorphController();
  final ValueNotifier<String?> _openSwipeId = ValueNotifier<String?>(null);

  late final AnimationController _dialController;
  late final Animation<double> _dialRotation;
  late final Animation<double> _pill1Anim;
  late final Animation<double> _pill2Anim;
  bool _isDialOpen = false;

  _RecurringFilter _filter = _RecurringFilter.all;
  _RecurringMorphMode _morphMode = _RecurringMorphMode.form;
  RecurringRule? _activeRule;
  bool _newIsIncome = false;

  static LiquidGlassSettings get _glassSettings => LiquidGlassSettings(
        glassColor: AppColors.isLight
            ? const Color(0x14FFFFFF)
            : const Color(0x0AFFFFFF),
        thickness: 24,
        blur: 1.5,
        chromaticAberration: 0.015,
        saturation: AppColors.isLight ? 1.25 : 1.6,
        lightIntensity: AppColors.isLight ? 0.25 : 0.15,
        ambientStrength: AppColors.isLight ? 0.22 : 0.2,
      );

  @override
  void initState() {
    super.initState();
    _dialController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
      reverseDuration: const Duration(milliseconds: 220),
    );
    _dialRotation = Tween<double>(begin: 0.0, end: 0.125).animate(
      CurvedAnimation(parent: _dialController, curve: Curves.easeOutBack),
    );
    _pill1Anim = CurvedAnimation(
      parent: _dialController,
      curve: const Interval(0.0, 0.78, curve: Curves.easeOutBack),
    );
    _pill2Anim = CurvedAnimation(
      parent: _dialController,
      curve: const Interval(0.18, 1.0, curve: Curves.easeOutBack),
    );
  }

  @override
  void dispose() {
    _dialController.dispose();
    _scrollController.dispose();
    _openSwipeId.dispose();
    super.dispose();
  }

  void _toggleDial() {
    VaultHaptics.light();
    setState(() {
      _isDialOpen = !_isDialOpen;
      if (_isDialOpen) {
        _openSwipeId.value = null;
        _dialController.forward();
      } else {
        _dialController.reverse();
      }
    });
  }

  void _closeDial() {
    if (!_isDialOpen) return;
    setState(() => _isDialOpen = false);
    _dialController.reverse();
  }

  void _openCreateForm({required bool isIncome}) {
    _closeDial();
    setState(() {
      _morphMode = _RecurringMorphMode.form;
      _activeRule = null;
      _newIsIncome = isIncome;
    });
    _morphController.open();
  }

  void _openEditForm(RecurringRule rule) {
    _closeDial();
    setState(() {
      _morphMode = _RecurringMorphMode.form;
      _activeRule = rule;
      _newIsIncome = rule.isIncome;
    });
    _morphController.open();
  }

  void _confirmMarkPaid(RecurringRule rule) {
    _closeDial();
    VaultHaptics.light();
    setState(() {
      _morphMode = _RecurringMorphMode.confirmMarkPaid;
      _activeRule = rule;
    });
    _morphController.open();
  }

  void _confirmUnmark(RecurringRule rule) {
    _closeDial();
    VaultHaptics.light();
    setState(() {
      _morphMode = _RecurringMorphMode.confirmUnmark;
      _activeRule = rule;
    });
    _morphController.open();
  }

  void _confirmSkip(RecurringRule rule) {
    _closeDial();
    VaultHaptics.light();
    setState(() {
      _morphMode = _RecurringMorphMode.confirmSkip;
      _activeRule = rule;
    });
    _morphController.open();
  }

  void _confirmTogglePause(RecurringRule rule) {
    _closeDial();
    VaultHaptics.light();
    setState(() {
      _morphMode = _RecurringMorphMode.confirmTogglePause;
      _activeRule = rule;
    });
    _morphController.open();
  }

  void _confirmDelete(RecurringRule rule) {
    _closeDial();
    VaultHaptics.light();
    setState(() {
      _morphMode = _RecurringMorphMode.confirmDelete;
      _activeRule = rule;
    });
    _morphController.open();
  }

  Future<void> _executeMarkPaid(RecurringRule rule) async {
    VaultHaptics.medium();
    final tx = await widget.vaultState.markRecurringPaid(rule.id);
    if (!mounted) return;
    if (tx == null) {
      LedgrToast.show(
        context,
        icon: Icons.error_outline_rounded,
        iconColor: AppColors.coralText,
        title: 'Add an active account first',
        subtitle: 'Recurring entries need an account to log to.',
      );
      return;
    }
    final accName =
        widget.vaultState.findAccountById(tx.accountId)?.name ?? 'Account';
    LedgrToast.show(
      context,
      icon: Icons.check_circle_rounded,
      iconColor: AppColors.emerald,
      title: rule.isIncome
          ? 'Recorded "${rule.title}"'
          : 'Marked "${rule.title}" Paid',
      subtitle:
          '${CurrencyFormatter.formatCents(rule.amountCents)} → $accName',
      actionLabel: 'UNMARK',
      onAction: () => _executeUnmark(rule.id, rule.title),
    );
  }

  Future<void> _executeUnmark(String ruleId, String title) async {
    VaultHaptics.light();
    final ok = await widget.vaultState.unmarkRecurringPaid(ruleId);
    if (!mounted || !ok) return;
    LedgrToast.show(
      context,
      icon: Icons.undo_rounded,
      iconColor: AppColors.textPrimary,
      title: 'Unmarked "$title"',
      subtitle: 'Removed logged entry and restored previous due date.',
    );
  }

  Future<void> _skipCycle(RecurringRule rule) async {
    VaultHaptics.light();
    await widget.vaultState.skipRecurringCycle(rule.id);
    if (!mounted) return;
    LedgrToast.show(
      context,
      icon: Icons.fast_forward_rounded,
      iconColor: AppColors.textSecondary,
      title: 'Skipped "${rule.title}"',
      subtitle:
          'Moved due date to next ${rule.frequencyLabel.toLowerCase()} cycle.',
    );
  }

  double get _morphCardHeight {
    switch (_morphMode) {
      case _RecurringMorphMode.form:
        return LogRecurringSheet.targetHeight;
      case _RecurringMorphMode.confirmMarkPaid:
      case _RecurringMorphMode.confirmUnmark:
      case _RecurringMorphMode.confirmSkip:
      case _RecurringMorphMode.confirmTogglePause:
      case _RecurringMorphMode.confirmDelete:
        return 178.0;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: _morphController.isOpenNotifier,
      builder: (context, isCardOpen, child) {
        return PopScope(
          canPop: !isCardOpen && !_isDialOpen,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) {
              if (isCardOpen) {
                _morphController.close();
              } else if (_isDialOpen) {
                _closeDial();
              }
            }
          },
          child: child!,
        );
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Stack(
          children: [
            const AmbientGlowOrbs(),
            SafeArea(
              bottom: false,
              child: AnimatedBuilder(
                animation: widget.vaultState,
                builder: (context, _) {
                  final rules = widget.vaultState.recurringRules;
                  final now = DateTime.now();

                  int monthlyOutCents = 0;
                  int monthlyInCents = 0;
                  int activeOutCount = 0;
                  int activeInCount = 0;
                  int dueNowCount = 0;
                  int activeCount = 0;
                  int pausedCount = 0;

                  for (final r in rules) {
                    if (r.isActive) {
                      activeCount++;
                      if (r.isIncome) {
                        monthlyInCents += r.monthlyEquivalentCents;
                        activeInCount++;
                      } else {
                        monthlyOutCents += r.monthlyEquivalentCents;
                        activeOutCount++;
                      }
                      if (r.daysUntilDue(now) <= 0) dueNowCount++;
                    } else {
                      pausedCount++;
                    }
                  }

                  final filtered = rules.where((r) {
                    switch (_filter) {
                      case _RecurringFilter.all:
                        return true;
                      case _RecurringFilter.due:
                        return r.isActive && r.daysUntilDue(now) <= 0;
                      case _RecurringFilter.active:
                        return r.isActive;
                      case _RecurringFilter.paused:
                        return !r.isActive;
                    }
                  }).toList()
                    ..sort((a, b) {
                      if (a.isActive != b.isActive) return a.isActive ? -1 : 1;
                      return a.nextDueMs.compareTo(b.nextDueMs);
                    });

                  return ValueListenableBuilder<bool>(
                    valueListenable: _morphController.isOpenNotifier,
                    builder: (context, isCardOpen, _) {
                      return Stack(
                        children: [
                          Column(
                            children: [
                              // 1. Pinned Header (Exact Accounts Screen Style)
                              Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 12, 16, 10),
                                child: Row(
                                  children: [
                                    AdaptiveLiquidGlassLayer(
                                      settings: _glassSettings,
                                      quality: GlassQuality.premium,
                                      child: GlassButton.custom(
                                        onTap: () {
                                          VaultHaptics.light();
                                          Navigator.of(context).pop();
                                        },
                                        width: 40,
                                        height: 40,
                                        shape: const LiquidOval(),
                                        settings: _glassSettings,
                                        quality: GlassQuality.premium,
                                        ambientBaseLight: 0.0,
                                        glowRadius: 0.0,
                                        glowOpacity: 0.0,
                                        child: Center(
                                          child: Icon(
                                            Icons.arrow_back_ios_new_rounded,
                                            color: AppColors.textPrimary,
                                            size: 16,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        'Recurring',
                                        style: TextStyle(
                                          fontSize: 19,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.4,
                                          color: AppColors.textPrimary,
                                          fontFamily: 'PlusJakartaSans',
                                        ),
                                      ),
                                    ),
                                    AdaptiveLiquidGlassLayer(
                                      settings: _glassSettings,
                                      quality: GlassQuality.premium,
                                      child: AdaptiveGlass.grouped(
                                        shape: const LiquidRoundedRectangle(
                                          borderRadius: 16,
                                        ),
                                        quality: GlassQuality.premium,
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 6,
                                          ),
                                          child: Text(
                                            '$activeCount active ${activeCount == 1 ? 'rule' : 'rules'}',
                                            style: TextStyle(
                                              color: AppColors.textPrimary,
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                              fontFamily: 'PlusJakartaSans',
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              // 2. Scrollable Content
                              Expanded(
                                child: ClipRect(
                                  key: _viewportKey,
                                  child: ScrollViewportBoundary(
                                    controller: _scrollController,
                                    viewportKey: _viewportKey,
                                    child: ListView(
                                      controller: _scrollController,
                                      physics: const BouncingScrollPhysics(),
                                      padding: const EdgeInsets.fromLTRB(
                                        16,
                                        4,
                                        16,
                                        108,
                                      ),
                                      children: [
                                        // Top 2-Column Summary Card (Committed Left | Income Right)
                                        GlassCard(
                                          borderRadius: 24,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 18,
                                            vertical: 16,
                                          ),
                                          child: IntrinsicHeight(
                                            child: Row(
                                              children: [
                                                // LEFT: Monthly Committed
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        'MONTHLY COMMITTED',
                                                        style: TextStyle(
                                                          fontSize: 9.8,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          letterSpacing: 1.0,
                                                          color: AppColors
                                                              .textSecondary,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 6),
                                                      FittedBox(
                                                        fit: BoxFit.scaleDown,
                                                        alignment: Alignment
                                                            .centerLeft,
                                                        child: Text(
                                                          CurrencyFormatter
                                                              .formatCents(
                                                            monthlyOutCents,
                                                          ),
                                                          style: TextStyle(
                                                            fontSize: 22,
                                                            fontWeight:
                                                                FontWeight.w800,
                                                            letterSpacing: -0.7,
                                                            color: AppColors
                                                                .textPrimary,
                                                            fontFeatures: const [
                                                              FontFeature
                                                                  .tabularFigures(),
                                                            ],
                                                          ),
                                                        ),
                                                      ),
                                                      const SizedBox(height: 5),
                                                      Row(
                                                        children: [
                                                          Text(
                                                            '$activeOutCount ${activeOutCount == 1 ? 'bill' : 'bills'}',
                                                            style: TextStyle(
                                                              fontSize: 11.2,
                                                              color: AppColors
                                                                  .textMuted,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w500,
                                                            ),
                                                          ),
                                                          if (dueNowCount >
                                                              0) ...[
                                                            const SizedBox(
                                                              width: 6,
                                                            ),
                                                            Container(
                                                              padding:
                                                                  const EdgeInsets
                                                                      .symmetric(
                                                                horizontal: 6,
                                                                vertical: 1.5,
                                                              ),
                                                              decoration:
                                                                  BoxDecoration(
                                                                color: AppColors
                                                                    .amber
                                                                    .withValues(
                                                                  alpha: 0.16,
                                                                ),
                                                                borderRadius:
                                                                    BorderRadius
                                                                        .circular(
                                                                  6,
                                                                ),
                                                              ),
                                                              child: Text(
                                                                '$dueNowCount due',
                                                                style:
                                                                    TextStyle(
                                                                  fontSize: 9.8,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w700,
                                                                  color: AppColors
                                                                      .amber,
                                                                ),
                                                              ),
                                                            ),
                                                          ],
                                                        ],
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                // Hairline Divider
                                                Container(
                                                  width: 1,
                                                  margin: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 14,
                                                    vertical: 4,
                                                  ),
                                                  color: AppColors.ink(0.10),
                                                ),
                                                // RIGHT: Monthly Income
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment.end,
                                                    children: [
                                                      Text(
                                                        'MONTHLY INCOME',
                                                        style: TextStyle(
                                                          fontSize: 9.8,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          letterSpacing: 1.0,
                                                          color: AppColors
                                                              .textSecondary,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 6),
                                                      FittedBox(
                                                        fit: BoxFit.scaleDown,
                                                        alignment: Alignment
                                                            .centerRight,
                                                        child: Text(
                                                          CurrencyFormatter
                                                              .formatCents(
                                                            monthlyInCents,
                                                            showSign:
                                                                monthlyInCents >
                                                                    0,
                                                          ),
                                                          style: TextStyle(
                                                            fontSize: 22,
                                                            fontWeight:
                                                                FontWeight.w800,
                                                            letterSpacing: -0.7,
                                                            color: monthlyInCents >
                                                                    0
                                                                ? AppColors
                                                                    .emerald
                                                                : AppColors
                                                                    .textPrimary,
                                                            fontFeatures: const [
                                                              FontFeature
                                                                  .tabularFigures(),
                                                            ],
                                                          ),
                                                        ),
                                                      ),
                                                      const SizedBox(height: 5),
                                                      Text(
                                                        '$activeInCount recurring · $pausedCount paused',
                                                        style: TextStyle(
                                                          fontSize: 11.2,
                                                          color: AppColors
                                                              .textMuted,
                                                          fontWeight:
                                                              FontWeight.w500,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),

                                        const SizedBox(height: 14),

                                        // Filter Pills
                                        SingleChildScrollView(
                                          scrollDirection: Axis.horizontal,
                                          physics:
                                              const BouncingScrollPhysics(),
                                          child: Row(
                                            children: [
                                              _FilterPill(
                                                label: 'All (${rules.length})',
                                                selected: _filter ==
                                                    _RecurringFilter.all,
                                                onTap: () => setState(
                                                  () => _filter =
                                                      _RecurringFilter.all,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              _FilterPill(
                                                label: 'Due ($dueNowCount)',
                                                selected: _filter ==
                                                    _RecurringFilter.due,
                                                accent: AppColors.amber,
                                                onTap: () => setState(
                                                  () => _filter =
                                                      _RecurringFilter.due,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              _FilterPill(
                                                label: 'Active ($activeCount)',
                                                selected: _filter ==
                                                    _RecurringFilter.active,
                                                onTap: () => setState(
                                                  () => _filter =
                                                      _RecurringFilter.active,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              _FilterPill(
                                                label: 'Paused ($pausedCount)',
                                                selected: _filter ==
                                                    _RecurringFilter.paused,
                                                onTap: () => setState(
                                                  () => _filter =
                                                      _RecurringFilter.paused,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),

                                        const SizedBox(height: 14),

                                        if (filtered.isEmpty)
                                          _buildEmptyState(rules.isEmpty)
                                        else
                                          GlassCard(
                                            borderRadius: 24,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 6,
                                            ),
                                            child: Column(
                                              children: [
                                                for (int i = 0;
                                                    i < filtered.length;
                                                    i++) ...[
                                                  _SwipeableRecurringTile(
                                                    rule: filtered[i],
                                                    accountName: widget
                                                            .vaultState
                                                            .findAccountById(
                                                              filtered[i]
                                                                  .accountId,
                                                            )
                                                            ?.name ??
                                                        'Archived',
                                                    now: now,
                                                    openIdNotifier:
                                                        _openSwipeId,
                                                    onMarkPaid: () =>
                                                        _confirmMarkPaid(
                                                      filtered[i],
                                                    ),
                                                    onUnmark: () =>
                                                        _confirmUnmark(
                                                      filtered[i],
                                                    ),
                                                    onSkip: () =>
                                                        _confirmSkip(
                                                      filtered[i],
                                                    ),
                                                    onToggleActive: () =>
                                                        _confirmTogglePause(
                                                      filtered[i],
                                                    ),
                                                    onEdit: () => _openEditForm(
                                                      filtered[i],
                                                    ),
                                                    onDelete: () =>
                                                        _confirmDelete(
                                                      filtered[i],
                                                    ),
                                                  ),
                                                  if (i < filtered.length - 1)
                                                    Divider(
                                                      height: 1,
                                                      thickness: 0.6,
                                                      color: AppColors.ink(
                                                        0.07,
                                                      ),
                                                      indent: 58,
                                                      endIndent: 10,
                                                    ),
                                                ],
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

                          // 3. Unified FloatingPlusMorph (Hosts '+' FAB + Form/Confirm flyers)
                          FloatingPlusMorph(
                            controller: _morphController,
                            onFabTap: _toggleDial,
                            cardHeight: _morphCardHeight,
                            cardBuilder: (close) => _buildMorphCard(close),
                          ),

                          // 4. Speed-Dial Scrim, Exact Overview Liquid Glass Pills & Rotating '×'
                          // Rendered ABOVE FloatingPlusMorph so taps are 100% responsive!
                          if (_isDialOpen && !isCardOpen) ...[
                            Positioned.fill(
                              child: GestureDetector(
                                onTap: _closeDial,
                                behavior: HitTestBehavior.opaque,
                                child: Container(
                                  color: Colors.black.withValues(
                                    alpha: AppColors.isLight ? 0.14 : 0.36,
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              right: 16,
                              bottom: 98,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _buildDialPill(
                                    label: 'Income',
                                    animation: _pill2Anim,
                                    onTap: () => _openCreateForm(isIncome: true),
                                  ),
                                  const SizedBox(height: 12),
                                  _buildDialPill(
                                    label: 'Commitment',
                                    animation: _pill1Anim,
                                    onTap: () => _openCreateForm(isIncome: false),
                                  ),
                                ],
                              ),
                            ),
                            Positioned(
                              right: 16,
                              bottom: 20,
                              child: GestureDetector(
                                onTap: _toggleDial,
                                behavior: HitTestBehavior.opaque,
                                child: SizedBox(
                                  width: 64,
                                  height: 64,
                                  child: Center(
                                    child: AnimatedBuilder(
                                      animation: _dialRotation,
                                      builder: (_, __) => Transform.rotate(
                                        angle:
                                            _dialRotation.value * 2 * math.pi,
                                        child: Icon(
                                          Icons.add_rounded,
                                          size: 28,
                                          color: AppColors.isLight
                                              ? AppColors.textPrimary
                                              : Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Exact copy of Overview's `_buildSpeedDialPill` (`main.dart`)!
  Widget _buildDialPill({
    required String label,
    required Animation<double> animation,
    required VoidCallback onTap,
  }) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final val = animation.value;
        if (val <= 0.001) return const SizedBox.shrink();

        return Opacity(
          opacity: val.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, 24 * (1.0 - val)),
            child: Transform.scale(
              scale: 0.85 + (val * 0.15),
              alignment: Alignment.centerRight,
              child: GlassButton.custom(
                onTap: onTap,
                width: 126,
                height: 44,
                shape: const LiquidRoundedRectangle(borderRadius: 22.0),
                ambientBaseLight: 0.0,
                glowRadius: 0.0,
                glowOpacity: 0.0,
                settings: LiquidGlassSettings(
                  glassColor: AppColors.isLight
                      ? const Color(0x12FFFFFF)
                      : const Color(0x06FFFFFF),
                  thickness: 20,
                  blur: 1.5,
                  chromaticAberration: 0.012,
                  saturation: AppColors.isLight ? 1.2 : 1.3,
                  lightIntensity: AppColors.isLight ? 0.24 : 0.12,
                  ambientStrength: AppColors.isLight ? 0.22 : 0.15,
                  shadowElevation: 6.0,
                ),
                quality: GlassQuality.premium,
                useOwnLayer: true,
                child: Center(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: AppColors.isLight
                          ? AppColors.textPrimary
                          : Colors.white,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'PlusJakartaSans',
                      letterSpacing: 0.1,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMorphCard(VoidCallback close) {
    final rule = _activeRule;
    switch (_morphMode) {
      case _RecurringMorphMode.form:
        return LogRecurringSheet(
          key: ValueKey(rule?.id ?? 'new_rec_$_newIsIncome'),
          vaultState: widget.vaultState,
          isIncome: _newIsIncome,
          existing: rule,
          onClose: close,
          onSaved: (isNew, saved) {
            LedgrToast.show(
              context,
              icon: Icons.event_repeat_rounded,
              iconColor: AppColors.emerald,
              title: isNew
                  ? 'Added "${saved.title}"'
                  : 'Updated "${saved.title}"',
              subtitle:
                  '${CurrencyFormatter.formatCents(saved.amountCents)} · ${saved.frequencyLabel}',
            );
          },
        );
      case _RecurringMorphMode.confirmMarkPaid:
        if (rule == null) return const SizedBox.shrink();
        final accName =
            widget.vaultState.findAccountById(rule.accountId)?.name ??
                'active account';
        final nextDue = DateTime.fromMillisecondsSinceEpoch(
          RecurringRule.advanceDueMs(rule.nextDueMs, rule.frequency),
        );
        return _ConfirmActionSheet(
          title: rule.isIncome
              ? 'Record "${rule.title}"?'
              : 'Mark "${rule.title}" paid?',
          message:
              'Logs ${CurrencyFormatter.formatCents(rule.amountCents)} to $accName and moves next due date to ${DateFormat('MMM d').format(nextDue)}.',
          confirmLabel: rule.isIncome ? 'Record' : 'Mark Paid',
          confirmColor: AppColors.emerald,
          onCancel: close,
          onConfirm: () {
            close();
            _executeMarkPaid(rule);
          },
        );
      case _RecurringMorphMode.confirmUnmark:
        if (rule == null) return const SizedBox.shrink();
        return _ConfirmActionSheet(
          title: 'Unmark "${rule.title}"?',
          message:
              'Removes the last auto-logged entry from your Ledger, restores the account balance, and reverts the due date.',
          confirmLabel: 'Unmark',
          confirmColor: AppColors.amber,
          onCancel: close,
          onConfirm: () {
            close();
            _executeUnmark(rule.id, rule.title);
          },
        );
      case _RecurringMorphMode.confirmSkip:
        if (rule == null) return const SizedBox.shrink();
        final nextCycle = DateTime.fromMillisecondsSinceEpoch(
          RecurringRule.advanceDueMs(rule.nextDueMs, rule.frequency),
        );
        return _ConfirmActionSheet(
          title: 'Skip "${rule.title}"?',
          message:
              'Moves the due date to ${DateFormat('MMM d').format(nextCycle)} without logging a transaction.',
          confirmLabel: 'Skip',
          confirmColor: AppColors.textPrimary,
          onCancel: close,
          onConfirm: () {
            close();
            _skipCycle(rule);
          },
        );
      case _RecurringMorphMode.confirmTogglePause:
        if (rule == null) return const SizedBox.shrink();
        final pausing = rule.isActive;
        return _ConfirmActionSheet(
          title: pausing
              ? 'Pause "${rule.title}"?'
              : 'Resume "${rule.title}"?',
          message: pausing
              ? 'Paused rules stay saved but won\'t count toward monthly totals or show as due.'
              : 'Resumes tracking this rule toward your monthly commitments and due alerts.',
          confirmLabel: pausing ? 'Pause' : 'Resume',
          confirmColor: pausing ? AppColors.amber : AppColors.emerald,
          onCancel: close,
          onConfirm: () async {
            close();
            VaultHaptics.light();
            await widget.vaultState.toggleRecurringActive(rule.id);
            if (!mounted) return;
            LedgrToast.show(
              context,
              icon: pausing ? Icons.pause_rounded : Icons.play_arrow_rounded,
              iconColor: pausing ? AppColors.amber : AppColors.emerald,
              title: pausing
                  ? 'Paused "${rule.title}"'
                  : 'Resumed "${rule.title}"',
            );
          },
        );
      case _RecurringMorphMode.confirmDelete:
        if (rule == null) return const SizedBox.shrink();
        return DeleteConfirmSheet(
          key: ValueKey('del_rec_${rule.id}'),
          title: 'Delete "${rule.title}"?',
          message:
              'Removes this recurring rule. Any past transactions already logged stay in your Ledger.',
          onCancel: close,
          onConfirm: () async {
            close();
            VaultHaptics.medium();
            await widget.vaultState.deleteRecurringRule(rule.id);
            if (!mounted) return;
            LedgrToast.show(
              context,
              icon: Icons.delete_outline_rounded,
              iconColor: AppColors.coralText,
              title: 'Deleted "${rule.title}"',
              subtitle: 'Past logged entries remain in Ledger.',
            );
          },
        );
    }
  }

  Widget _buildEmptyState(bool noRulesAtAll) {
    return GlassCard(
      borderRadius: 24,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 34),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.ink(0.06),
              border: Border.all(color: AppColors.ink(0.12)),
            ),
            child: Icon(
              Icons.event_repeat_rounded,
              size: 24,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            noRulesAtAll ? 'No recurring entries yet' : 'Nothing in this filter',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            noRulesAtAll
                ? 'Tap + in the bottom-right to add a Commitment or Recurring Income.'
                : 'Try switching filters above to see your other rules.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.45,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Exact same swipe-left Edit & Delete glass droplet reveal as Overview's Recent Activity!
class _SwipeableRecurringTile extends StatefulWidget {
  final RecurringRule rule;
  final String accountName;
  final DateTime now;
  final ValueNotifier<String?> openIdNotifier;
  final VoidCallback onMarkPaid;
  final VoidCallback onUnmark;
  final VoidCallback onSkip;
  final VoidCallback onToggleActive;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _SwipeableRecurringTile({
    required this.rule,
    required this.accountName,
    required this.now,
    required this.openIdNotifier,
    required this.onMarkPaid,
    required this.onUnmark,
    required this.onSkip,
    required this.onToggleActive,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  State<_SwipeableRecurringTile> createState() =>
      _SwipeableRecurringTileState();
}

class _SwipeableRecurringTileState extends State<_SwipeableRecurringTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  double _dragExtent = 0.0;
  static const double _revealDistance = 96.0;
  static final DateFormat _shortDate = DateFormat('MMM d');

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    widget.openIdNotifier.addListener(_onOpenChanged);
  }

  @override
  void dispose() {
    widget.openIdNotifier.removeListener(_onOpenChanged);
    _controller.dispose();
    super.dispose();
  }

  void _onOpenChanged() {
    if (widget.openIdNotifier.value != widget.rule.id &&
        _controller.value > 0.0) {
      _close();
    }
  }

  void _onDragStart(DragStartDetails details) {
    widget.openIdNotifier.value = widget.rule.id;
  }

  void _onDragUpdate(DragUpdateDetails details) {
    setState(() {
      _dragExtent += details.primaryDelta ?? 0.0;
      if (_dragExtent > 0.0) {
        _dragExtent = 0.0;
      } else if (_dragExtent < -(_revealDistance + 20.0)) {
        _dragExtent = -(_revealDistance + 20.0);
      }
      _controller.value = (-_dragExtent / _revealDistance).clamp(0.0, 1.0);
    });
  }

  void _onDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0.0;
    if (velocity < -250 || _dragExtent < -38.0) {
      VaultHaptics.light();
      _controller.animateTo(1.0, curve: Curves.easeOutCubic);
      _dragExtent = -_revealDistance;
      widget.openIdNotifier.value = widget.rule.id;
    } else {
      _close();
    }
  }

  void _close() {
    if (mounted) {
      _controller.animateTo(0.0, curve: Curves.easeOutCubic);
      setState(() => _dragExtent = 0.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rule = widget.rule;
    final days = rule.daysUntilDue(widget.now);
    final dueDate = DateTime.fromMillisecondsSinceEpoch(rule.nextDueMs);
    final accent = AppColors.adaptAccent(
      Color(rule.isIncome ? 0xFF10B981 : 0xFFA18CD1),
    );

    final String dueLabel;
    final Color dueColor;
    if (!rule.isActive) {
      dueLabel = 'Paused';
      dueColor = AppColors.textMuted;
    } else if (days < 0) {
      dueLabel = 'Overdue ${-days}d';
      dueColor = AppColors.coralText;
    } else if (days == 0) {
      dueLabel = 'Due today';
      dueColor = AppColors.amber;
    } else if (days <= 7) {
      dueLabel = 'In ${days}d · ${_shortDate.format(dueDate)}';
      dueColor = AppColors.textPrimary;
    } else {
      dueLabel = _shortDate.format(dueDate);
      dueColor = AppColors.textSecondary;
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final progress = _controller.value;
        final offset = -progress * _revealDistance;

        return Stack(
          alignment: Alignment.centerRight,
          children: [
            Transform.translate(
              offset: Offset(offset, 0),
              child: GestureDetector(
                onHorizontalDragStart: _onDragStart,
                onHorizontalDragUpdate: _onDragUpdate,
                onHorizontalDragEnd: _onDragEnd,
                onTap: progress > 0.05 ? _close : null,
                behavior: HitTestBehavior.opaque,
                child: Opacity(
                  opacity: rule.isActive ? 1.0 : 0.60,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 12,
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: accent.withValues(alpha: 0.14),
                                border: Border.all(
                                  color: accent.withValues(alpha: 0.28),
                                  width: 0.85,
                                ),
                              ),
                              child: Icon(
                                CategorySelectorBar.getCategoryIcon(
                                  rule.category,
                                ),
                                size: 20,
                                color: accent,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    rule.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${widget.accountName} · ${rule.frequencyLabel}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.8,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '${rule.isIncome ? '+' : '-'}${CurrencyFormatter.formatCents(rule.amountCents)}',
                                  style: TextStyle(
                                    fontSize: 14.8,
                                    fontWeight: FontWeight.w700,
                                    color: rule.isIncome
                                        ? AppColors.emerald
                                        : AppColors.textPrimary,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  dueLabel,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: dueColor,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        // Action Row (Mark Paid + optional Unmark + Skip + Pause)
                        Row(
                          children: [
                            if (rule.isActive) ...[
                              Expanded(
                                child: GestureDetector(
                                  onTap: widget.onMarkPaid,
                                  behavior: HitTestBehavior.opaque,
                                  child: Container(
                                    height: 33,
                                    decoration: BoxDecoration(
                                      color: AppColors.emerald
                                          .withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: AppColors.emerald
                                            .withValues(alpha: 0.36),
                                        width: 0.85,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.check_rounded,
                                          size: 15,
                                          color: AppColors.emerald,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          rule.isIncome
                                              ? 'Record Received'
                                              : 'Mark Paid',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.emerald,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              if (rule.canUnmarkPaid) ...[
                                const SizedBox(width: 7),
                                GestureDetector(
                                  onTap: widget.onUnmark,
                                  behavior: HitTestBehavior.opaque,
                                  child: Container(
                                    height: 33,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.amber
                                          .withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: AppColors.amber
                                            .withValues(alpha: 0.36),
                                        width: 0.85,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.undo_rounded,
                                          size: 14,
                                          color: AppColors.amber,
                                        ),
                                        const SizedBox(width: 3),
                                        Text(
                                          'Unmark',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.amber,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(width: 7),
                              _MiniIconBtn(
                                icon: Icons.fast_forward_rounded,
                                tooltip: 'Skip Cycle',
                                onTap: widget.onSkip,
                              ),
                              const SizedBox(width: 7),
                            ],
                            _MiniIconBtn(
                              icon: rule.isActive
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              tooltip: rule.isActive ? 'Pause' : 'Resume',
                              onTap: widget.onToggleActive,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Swipe-revealed Edit & Delete frosted circular droplets (exact transaction pattern!)
            if (progress > 0.001)
              Positioned(
                right: 4,
                top: 0,
                bottom: 0,
                width: _revealDistance,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Opacity(
                    opacity: progress.clamp(0.0, 1.0),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Transform.scale(
                          scale: (0.50 + 0.50 * progress).clamp(0.0, 1.0),
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              _close();
                              VaultHaptics.light();
                              widget.onEdit();
                            },
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: AppColors.ink(0.08),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.ink(0.16),
                                  width: 0.8,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.25),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.edit_rounded,
                                size: 16.5,
                                color: AppColors.ink(0.92),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Transform.scale(
                          scale: (0.50 + 0.50 * progress).clamp(0.0, 1.0),
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              _close();
                              VaultHaptics.medium();
                              widget.onDelete();
                            },
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: const Color(0x22EF4444),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0x55EF4444),
                                  width: 0.8,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0x30EF4444),
                                    blurRadius: 10,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.delete_rounded,
                                size: 17,
                                color: Color(0xFFF87171),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Reusable confirmation dialog matching DeleteConfirmSheet pixel-for-pixel.
class _ConfirmActionSheet extends StatelessWidget {
  final String title;
  final String message;
  final String confirmLabel;
  final Color confirmColor;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  const _ConfirmActionSheet({
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.confirmColor,
    required this.onCancel,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.only(top: 4, bottom: 6),
            child: Center(
              child: Container(
                width: 40,
                height: 4.5,
                decoration: BoxDecoration(
                  color: AppColors.ink(0.60),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              fontSize: 18.0,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: AppColors.textPrimary,
              fontFamily: 'PlusJakartaSans',
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.40,
              color: AppColors.ink(0.70),
              fontFamily: 'PlusJakartaSans',
            ),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: onCancel,
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.ink(0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.ink(0.14),
                        width: 0.8,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'Cancel',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14.0,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'PlusJakartaSans',
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: onConfirm,
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: confirmColor.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: confirmColor.withValues(alpha: 0.50),
                        width: 1.0,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      confirmLabel,
                      style: TextStyle(
                        color: confirmColor,
                        fontSize: 14.0,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'PlusJakartaSans',
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final Color? accent;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final activeCol = accent ?? AppColors.textPrimary;
    return GestureDetector(
      onTap: () {
        VaultHaptics.selection();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? activeCol.withValues(alpha: 0.14)
              : AppColors.pillFill,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected
                ? activeCol.withValues(alpha: 0.45)
                : AppColors.ink(0.10),
            width: 0.9,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? activeCol : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _MiniIconBtn extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _MiniIconBtn({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: 33,
          height: 33,
          decoration: BoxDecoration(
            color: AppColors.pillFill,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.ink(0.11), width: 0.8),
          ),
          child: Icon(icon, size: 16, color: AppColors.textSecondary),
        ),
      ),
    );
  }
}
