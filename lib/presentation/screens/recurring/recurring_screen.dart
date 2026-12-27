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
import '../transactions/widgets/category_selector_bar.dart';

enum _RecurringFilter { all, due, active, paused }

class RecurringScreen extends StatefulWidget {
  final VaultState vaultState;

  const RecurringScreen({
    super.key,
    required this.vaultState,
  });

  @override
  State<RecurringScreen> createState() => _RecurringScreenState();
}

class _RecurringScreenState extends State<RecurringScreen> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _viewportKey = GlobalKey();
  final FloatingPlusMorphController _morphController =
      FloatingPlusMorphController();
  RecurringRule? _editingRule;
  _RecurringFilter _filter = _RecurringFilter.all;

  static LiquidGlassSettings get _headerGlassSettings => LiquidGlassSettings(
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
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _showToast({
    required IconData icon,
    required Color iconColor,
    required String title,
    String? subtitle,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, size: 18, color: iconColor),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontFamily: 'PlusJakartaSans',
                        fontSize: 11.5,
                        color: AppColors.ink(0.62),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.sheetSurface,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: AppColors.ink(0.14), width: 1.0),
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _markPaid(RecurringRule rule) async {
    VaultHaptics.medium();
    final tx = await widget.vaultState.markRecurringPaid(rule.id);
    if (!mounted) return;
    if (tx == null) {
      _showToast(
        icon: Icons.error_outline_rounded,
        iconColor: AppColors.coralText,
        title: 'Add an active account first',
        subtitle: 'Recurring entries need an account to post to.',
      );
      return;
    }
    final accName = widget.vaultState.findAccountById(tx.accountId)?.name ?? 'Account';
    _showToast(
      icon: Icons.check_circle_rounded,
      iconColor: AppColors.emerald,
      title: 'Marked "${rule.title}" Paid',
      subtitle:
          '${CurrencyFormatter.formatCents(rule.amountCents)} logged to $accName · next cycle scheduled',
    );
  }

  Future<void> _skipCycle(RecurringRule rule) async {
    VaultHaptics.light();
    await widget.vaultState.skipRecurringCycle(rule.id);
    if (!mounted) return;
    _showToast(
      icon: Icons.fast_forward_rounded,
      iconColor: AppColors.textSecondary,
      title: 'Skipped "${rule.title}"',
      subtitle: 'Moved due date to next ${rule.frequencyLabel.toLowerCase()} cycle.',
    );
  }

  void _openRuleSheet({RecurringRule? existing}) {
    VaultHaptics.light();
    setState(() => _editingRule = existing);
    _morphController.open();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
                int dueNowCount = 0;
                int activeCount = 0;
                int pausedCount = 0;

                for (final r in rules) {
                  if (r.isActive) {
                    activeCount++;
                    if (r.isIncome) {
                      monthlyInCents += r.monthlyEquivalentCents;
                    } else {
                      monthlyOutCents += r.monthlyEquivalentCents;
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

                return Stack(
                  children: [
                    Column(
                      children: [
                        // Pinned Header (exact Accounts screen style)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                          child: Row(
                            children: [
                              AdaptiveLiquidGlassLayer(
                                settings: _headerGlassSettings,
                                quality: GlassQuality.premium,
                                child: GlassButton.custom(
                                  onTap: () {
                                    VaultHaptics.light();
                                    Navigator.of(context).pop();
                                  },
                                  width: 40,
                                  height: 40,
                                  shape: const LiquidOval(),
                                  settings: _headerGlassSettings,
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
                                settings: _headerGlassSettings,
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

                        // Scrollable Content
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
                              // Hero Run-Rate Card
                              GlassCard(
                                borderRadius: 24,
                                padding: const EdgeInsets.all(18),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'MONTHLY COMMITMENTS',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: 1.2,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                        if (dueNowCount > 0)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 9,
                                              vertical: 3.5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.amber
                                                  .withValues(alpha: 0.14),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              border: Border.all(
                                                color: AppColors.amber
                                                    .withValues(alpha: 0.40),
                                                width: 0.9,
                                              ),
                                            ),
                                            child: Text(
                                              '$dueNowCount due now',
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.amber,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      CurrencyFormatter.formatCents(monthlyOutCents),
                                      style: TextStyle(
                                        fontSize: 30,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -1.0,
                                        color: AppColors.textPrimary,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Row(
                                      children: [
                                        _MiniMetric(
                                          label: 'ACTIVE',
                                          value: '$activeCount',
                                        ),
                                        const SizedBox(width: 18),
                                        _MiniMetric(
                                          label: 'INCOME / MO',
                                          value: CurrencyFormatter.formatCents(
                                            monthlyInCents,
                                          ),
                                          valueColor: monthlyInCents > 0
                                              ? AppColors.emerald
                                              : null,
                                        ),
                                        const SizedBox(width: 18),
                                        _MiniMetric(
                                          label: 'PAUSED',
                                          value: '$pausedCount',
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 14),

                              // Filter Pills
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                physics: const BouncingScrollPhysics(),
                                child: Row(
                                  children: [
                                    _FilterPill(
                                      label: 'All (${rules.length})',
                                      selected: _filter == _RecurringFilter.all,
                                      onTap: () => setState(
                                        () => _filter = _RecurringFilter.all,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    _FilterPill(
                                      label: 'Due ($dueNowCount)',
                                      selected: _filter == _RecurringFilter.due,
                                      accent: AppColors.amber,
                                      onTap: () => setState(
                                        () => _filter = _RecurringFilter.due,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    _FilterPill(
                                      label: 'Active ($activeCount)',
                                      selected:
                                          _filter == _RecurringFilter.active,
                                      onTap: () => setState(
                                        () => _filter = _RecurringFilter.active,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    _FilterPill(
                                      label: 'Paused ($pausedCount)',
                                      selected:
                                          _filter == _RecurringFilter.paused,
                                      onTap: () => setState(
                                        () => _filter = _RecurringFilter.paused,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 14),

                              if (filtered.isEmpty)
                                _buildEmptyState(rules.isEmpty)
                              else
                                ...filtered.map(
                                  (rule) => Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: _RecurringRuleCard(
                                      rule: rule,
                                      accountName: widget.vaultState
                                              .findAccountById(rule.accountId)
                                              ?.name ??
                                          'Archived',
                                      now: now,
                                      onMarkPaid: () => _markPaid(rule),
                                      onSkip: () => _skipCycle(rule),
                                      onToggleActive: () {
                                        VaultHaptics.light();
                                        widget.vaultState
                                            .toggleRecurringActive(rule.id);
                                      },
                                      onEdit: () =>
                                          _openRuleSheet(existing: rule),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                      ],
                    ),
                    // Single Floating Bottom-Right '+' Droplet (exact Accounts screen style)
                    FloatingPlusMorph(
                      controller: _morphController,
                      onFabTap: () => _openRuleSheet(),
                      cardHeight: 540.0,
                      cardBuilder: (close) => _RecurringFormSheet(
                        key: ValueKey(_editingRule?.id ?? 'new_rec'),
                        vaultState: widget.vaultState,
                        existing: _editingRule,
                        isEmbedded: true,
                        onClose: close,
                        onSaved: (isNew, rule) {
                          _showToast(
                            icon: Icons.event_repeat_rounded,
                            iconColor: AppColors.emerald,
                            title: isNew
                                ? 'Added "${rule.title}"'
                                : 'Updated "${rule.title}"',
                            subtitle:
                                '${CurrencyFormatter.formatCents(rule.amountCents)} · ${rule.frequencyLabel}',
                          );
                        },
                        onDeleted: (rule) {
                          _showToast(
                            icon: Icons.delete_outline_rounded,
                            iconColor: AppColors.coralText,
                            title: 'Deleted "${rule.title}"',
                            subtitle:
                                'Past logged transactions remain in your Ledger.',
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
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
                ? 'Track subscriptions, rent, SIPs, or salary. Tap + in the bottom-right to add your first rule.'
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

class _RecurringRuleCard extends StatelessWidget {
  final RecurringRule rule;
  final String accountName;
  final DateTime now;
  final VoidCallback onMarkPaid;
  final VoidCallback onSkip;
  final VoidCallback onToggleActive;
  final VoidCallback onEdit;

  const _RecurringRuleCard({
    required this.rule,
    required this.accountName,
    required this.now,
    required this.onMarkPaid,
    required this.onSkip,
    required this.onToggleActive,
    required this.onEdit,
  });

  static final DateFormat _shortDate = DateFormat('MMM d');

  @override
  Widget build(BuildContext context) {
    final days = rule.daysUntilDue(now);
    final dueDate = DateTime.fromMillisecondsSinceEpoch(rule.nextDueMs);
    final rawColor = Color(
      rule.isIncome ? 0xFF10B981 : 0xFFA18CD1,
    );
    final accent = AppColors.adaptAccent(rawColor);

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

    return Opacity(
      opacity: rule.isActive ? 1.0 : 0.62,
      child: GlassCard(
        borderRadius: 22,
        padding: const EdgeInsets.all(16),
        onTap: onEdit,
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
                      width: 0.9,
                    ),
                  ),
                  child: Icon(
                    CategorySelectorBar.getCategoryIcon(rule.category),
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
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$accountName · ${rule.frequencyLabel}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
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
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: rule.isIncome
                            ? AppColors.emerald
                            : AppColors.textPrimary,
                        fontFeatures: const [FontFeature.tabularFigures()],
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
            const SizedBox(height: 12),
            Row(
              children: [
                if (rule.isActive) ...[
                  Expanded(
                    child: Material(
                      color: AppColors.emerald.withValues(alpha: 0.14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: AppColors.emerald.withValues(alpha: 0.38),
                          width: 0.9,
                        ),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: onMarkPaid,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.check_rounded,
                                size: 16,
                                color: AppColors.emerald,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                rule.isIncome ? 'Record Received' : 'Mark Paid',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.emerald,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _SmallActionChip(
                    icon: Icons.fast_forward_rounded,
                    tooltip: 'Skip Cycle',
                    onTap: onSkip,
                  ),
                  const SizedBox(width: 8),
                ],
                _SmallActionChip(
                  icon: rule.isActive
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  tooltip: rule.isActive ? 'Pause' : 'Resume',
                  onTap: onToggleActive,
                ),
                const SizedBox(width: 8),
                _SmallActionChip(
                  icon: Icons.edit_outlined,
                  tooltip: 'Edit',
                  onTap: onEdit,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RecurringFormSheet extends StatefulWidget {
  final VaultState vaultState;
  final RecurringRule? existing;
  final bool isEmbedded;
  final VoidCallback? onClose;
  final void Function(bool isNew, RecurringRule rule) onSaved;
  final void Function(RecurringRule rule) onDeleted;

  const _RecurringFormSheet({
    super.key,
    required this.vaultState,
    this.existing,
    this.isEmbedded = false,
    this.onClose,
    required this.onSaved,
    required this.onDeleted,
  });

  @override
  State<_RecurringFormSheet> createState() => _RecurringFormSheetState();
}

class _RecurringFormSheetState extends State<_RecurringFormSheet> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _amountCtrl;
  late final TextEditingController _noteCtrl;
  late String _txType;
  late String _frequency;
  late String _category;
  late String _accountId;
  late DateTime _nextDue;
  String? _error;

  static const _frequencies = ['DAILY', 'WEEKLY', 'MONTHLY', 'YEARLY'];

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    _txType = ex?.txType ?? 'EXPENSE';
    _frequency = ex?.frequency ?? 'MONTHLY';
    _titleCtrl = TextEditingController(text: ex?.title ?? '');
    _amountCtrl = TextEditingController(
      text: ex != null ? (ex.amountCents / 100.0).toStringAsFixed(2) : '',
    );
    _noteCtrl = TextEditingController(text: ex?.note ?? '');

    final cats = _txType == 'INCOME'
        ? widget.vaultState.incomeCategories
        : widget.vaultState.expenseCategories;
    _category = (ex != null && cats.contains(ex.category))
        ? ex.category
        : (cats.isNotEmpty ? cats.first : 'General');

    final accs = widget.vaultState.accounts;
    _accountId = (ex != null && accs.any((a) => a.id == ex.accountId))
        ? ex.accountId
        : (accs.isNotEmpty ? accs.first.id : '');

    _nextDue = ex != null
        ? DateTime.fromMillisecondsSinceEpoch(ex.nextDueMs)
        : DateTime.now();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _nextDue,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => _nextDue = picked);
    }
  }

  Future<void> _save() async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Please enter a name (e.g., Netflix, Rent).');
      return;
    }
    final rawAmt =
        double.tryParse(_amountCtrl.text.trim().replaceAll(',', ''));
    if (rawAmt == null || rawAmt <= 0) {
      setState(() => _error = 'Enter a valid amount greater than 0.');
      return;
    }
    if (_accountId.isEmpty) {
      setState(() => _error = 'Add an active account first.');
      return;
    }
    final cents = (rawAmt * 100).round();
    final isNew = widget.existing == null;
    final rule = RecurringRule(
      id: widget.existing?.id ??
          'rec_${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      amountCents: cents,
      txType: _txType,
      category: _category,
      accountId: _accountId,
      frequency: _frequency,
      nextDueMs: _nextDue.millisecondsSinceEpoch,
      isActive: widget.existing?.isActive ?? true,
      note: _noteCtrl.text.trim(),
      lastPaidMs: widget.existing?.lastPaidMs,
    );
    VaultHaptics.medium();
    if (isNew) {
      await widget.vaultState.addRecurringRule(rule);
    } else {
      await widget.vaultState.updateRecurringRule(rule);
    }
    if (!mounted) return;
    if (widget.isEmbedded) {
      widget.onClose?.call();
    } else {
      Navigator.of(context).pop();
    }
    widget.onSaved(isNew, rule);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final bottomSafe = MediaQuery.of(context).viewPadding.bottom;
    final cats = _txType == 'INCOME'
        ? widget.vaultState.incomeCategories
        : widget.vaultState.expenseCategories;
    final accounts = widget.vaultState.accounts;

    final innerContent = Padding(
      padding: EdgeInsets.only(bottom: widget.isEmbedded ? 0 : bottomInset),
      child: Column(
        mainAxisSize: widget.isEmbedded ? MainAxisSize.max : MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.ink(0.24),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 16, 8),
            child: Row(
              children: [
                Text(
                  widget.existing == null
                      ? 'New Recurring Rule'
                      : 'Edit Recurring Rule',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.3,
                  ),
                ),
                const Spacer(),
                if (widget.existing != null)
                  IconButton(
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      color: AppColors.coralText,
                      size: 21,
                    ),
                    onPressed: () async {
                      final rule = widget.existing!;
                      await widget.vaultState.deleteRecurringRule(rule.id);
                      if (!mounted) return;
                      if (widget.isEmbedded) {
                        widget.onClose?.call();
                      } else {
                        Navigator.of(context).pop();
                      }
                      widget.onDeleted(rule);
                    },
                  ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Expense / Income switch
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: AppColors.pillFill,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.ink(0.10)),
                    ),
                    child: Row(
                      children: [
                        for (final t in ['EXPENSE', 'INCOME'])
                          Expanded(
                            child: GestureDetector(
                              onTap: () {
                                VaultHaptics.selection();
                                setState(() {
                                  _txType = t;
                                  final list = t == 'INCOME'
                                      ? widget.vaultState.incomeCategories
                                      : widget.vaultState.expenseCategories;
                                  if (!list.contains(_category) &&
                                      list.isNotEmpty) {
                                    _category = list.first;
                                  }
                                });
                              },
                              child: Container(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 9),
                                decoration: BoxDecoration(
                                  color: _txType == t
                                      ? AppColors.pillSelected
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  t == 'EXPENSE' ? 'Expense / Bill' : 'Income',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: _txType == t
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: _txType == t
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
                  const SizedBox(height: 14),
                  _StyledField(
                    controller: _titleCtrl,
                    label: 'NAME',
                    hint: _txType == 'INCOME'
                        ? 'e.g. Monthly Salary'
                        : 'e.g. Netflix, Apartment Rent',
                  ),
                  const SizedBox(height: 12),
                  _StyledField(
                    controller: _amountCtrl,
                    label: 'AMOUNT (${CurrencyFormatter.currencySymbol})',
                    hint: '0.00',
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                  ),
                  const SizedBox(height: 14),
                  _Label('FREQUENCY'),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: _frequencies.map((freq) {
                      final sel = _frequency == freq;
                      return _ChoiceChip(
                        label: freq[0] + freq.substring(1).toLowerCase(),
                        selected: sel,
                        onTap: () {
                          VaultHaptics.selection();
                          setState(() => _frequency = freq);
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  _Label('NEXT DUE DATE'),
                  const SizedBox(height: 6),
                  GestureDetector(
                    onTap: _pickDate,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.pillFill,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.ink(0.11)),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.calendar_today_rounded,
                            size: 16,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            DateFormat('EEE, MMM d, y').format(_nextDue),
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            'Change',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.emerald,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _Label('CATEGORY'),
                  const SizedBox(height: 6),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: cats.map((c) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: _ChoiceChip(
                            label: CategorySelectorBar.stripLeadingEmoji(c),
                            selected: _category == c,
                            onTap: () => setState(() => _category = c),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _Label('ACCOUNT'),
                  const SizedBox(height: 6),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: accounts.map((a) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: _ChoiceChip(
                            label: a.name,
                            selected: _accountId == a.id,
                            onTap: () => setState(() => _accountId = a.id),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _StyledField(
                    controller: _noteCtrl,
                    label: 'NOTE (OPTIONAL)',
                    hint: 'Auto-debit card, renewal details…',
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _error!,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.coralText,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          // Sticky CTA Footer
          Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              8,
              20,
              widget.isEmbedded
                  ? 16
                  : (bottomSafe > 16 ? bottomSafe : 16) + 6,
            ),
            child: SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.emerald,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  widget.existing == null
                      ? 'Save Recurring Rule'
                      : 'Update Rule',
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );

    if (widget.isEmbedded) return innerContent;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.88,
          ),
          decoration: BoxDecoration(
            color: AppColors.isLight
                ? const Color(0xDCF7F6F3)
                : const Color(0xDC11141B),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(top: BorderSide(color: AppColors.ink(0.16), width: 1)),
          ),
          child: innerContent,
        ),
      ),
    );
  }
}

// Shared compact helper widgets
class _CircleHeaderButton extends StatelessWidget {
  final IconData icon;
  final double iconSize;
  final VoidCallback onTap;

  const _CircleHeaderButton({
    required this.icon,
    this.iconSize = 16,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.pillFill,
      shape: CircleBorder(
        side: BorderSide(color: AppColors.glassBorderLight, width: 1.0),
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Center(
            child: Icon(icon, size: iconSize, color: AppColors.textPrimary),
          ),
        ),
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _MiniMetric({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.9,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: valueColor ?? AppColors.textPrimary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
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

class _SmallActionChip extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _SmallActionChip({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.pillFill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(11),
          side: BorderSide(color: AppColors.ink(0.11), width: 0.8),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(11),
          onTap: onTap,
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(icon, size: 17, color: AppColors.textSecondary),
          ),
        ),
      ),
    );
  }
}

class _PrimaryPillButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _PrimaryPillButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      label: Text(
        label,
        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.emerald,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 10.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.0,
        color: AppColors.textMuted,
      ),
    );
  }
}

class _StyledField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final TextInputType? keyboardType;

  const _StyledField({
    required this.controller,
    required this.label,
    required this.hint,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Label(label),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
          cursorColor: AppColors.emerald,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              fontSize: 13.5,
              color: AppColors.textMuted,
              fontWeight: FontWeight.w400,
            ),
            filled: true,
            fillColor: AppColors.pillFill,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: AppColors.ink(0.11)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: AppColors.ink(0.11)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: AppColors.emerald, width: 1.2),
            ),
          ),
        ),
      ],
    );
  }
}

class _ChoiceChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ChoiceChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.emerald.withValues(alpha: 0.16)
              : AppColors.pillFill,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? AppColors.emerald.withValues(alpha: 0.48)
                : AppColors.ink(0.10),
            width: 0.9,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.2,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.emerald : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
