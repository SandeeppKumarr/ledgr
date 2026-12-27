import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/vault_haptics.dart';
import '../../../../domain/models/models.dart';
import '../../../../state/vault_state.dart';
import '../../../widgets/glass_card.dart';

/// Savings Goals panel rendered inside the Budgets tab when the user switches
/// to the "Goals" segment. Complete CRUD + Deposit/Withdraw + target-date pace math.
class GoalsSection extends StatelessWidget {
  final VaultState vaultState;

  const GoalsSection({
    super.key,
    required this.vaultState,
  });

  static const List<MapEntry<String, IconData>> _iconOptions = [
    MapEntry('savings', Icons.savings_rounded),
    MapEntry('shield', Icons.shield_outlined),
    MapEntry('flight', Icons.flight_takeoff_rounded),
    MapEntry('laptop', Icons.laptop_mac_rounded),
    MapEntry('home', Icons.home_rounded),
    MapEntry('car', Icons.directions_car_rounded),
    MapEntry('school', Icons.school_rounded),
    MapEntry('star', Icons.star_rounded),
  ];

  static const List<int> _palette = [
    0xFF10B981, // Emerald
    0xFF00F2FE, // Cyan/Teal
    0xFFA18CD1, // Violet
    0xFFFFB800, // Amber
    0xFFD63B59, // Maroon/Rose
    0xFF3B82F6, // Blue
  ];

  static IconData iconForKey(String key) {
    for (final entry in _iconOptions) {
      if (entry.key == key) return entry.value;
    }
    return Icons.savings_rounded;
  }

  void _showToast(BuildContext context, String title, [String? subtitle]) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            if (subtitle != null)
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 11.5,
                  color: AppColors.ink(0.65),
                ),
              ),
          ],
        ),
        backgroundColor: AppColors.sheetSurface,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 96),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: AppColors.ink(0.14), width: 1),
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void openGoalSheet(BuildContext context, {SavingsGoal? existing}) {
    VaultHaptics.light();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: AppColors.sheetBackdrop,
      builder: (_) => _GoalFormSheet(
        vaultState: vaultState,
        existing: existing,
        onSaved: (isNew, g) => _showToast(
          context,
          isNew ? 'Created "${g.name}"' : 'Updated "${g.name}"',
          'Target: ${CurrencyFormatter.formatCents(g.targetCents)}',
        ),
        onDeleted: (g) => _showToast(context, 'Deleted "${g.name}"'),
      ),
    );
  }

  void _openContributeSheet(
    BuildContext context,
    SavingsGoal goal, {
    bool isWithdrawal = false,
  }) {
    VaultHaptics.light();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: AppColors.sheetBackdrop,
      builder: (_) => _GoalContributeSheet(
        vaultState: vaultState,
        goal: goal,
        initialWithdraw: isWithdrawal,
        onDone: (msg, sub) => _showToast(context, msg, sub),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final goals = vaultState.savingsGoals;
    final now = DateTime.now();

    int totalSaved = 0;
    int totalTarget = 0;
    int completedCount = 0;
    for (final g in goals) {
      totalSaved += g.currentCents;
      totalTarget += g.targetCents;
      if (g.isCompleted) completedCount++;
    }
    final overallPct =
        totalTarget <= 0 ? 0.0 : (totalSaved / totalTarget).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Hero Total Savings Progress Card
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: GlassCard(
            borderRadius: 24,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'TOTAL SAVED',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const Spacer(),
                    if (goals.isNotEmpty)
                      Text(
                        '${(overallPct * 100).round()}% of ${CurrencyFormatter.formatCents(totalTarget)}',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.emerald,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  CurrencyFormatter.formatCents(totalSaved),
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.0,
                    color: AppColors.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(100),
                  child: LinearProgressIndicator(
                    value: overallPct,
                    minHeight: 7,
                    backgroundColor: AppColors.ink(0.08),
                    valueColor: AlwaysStoppedAnimation<Color>(AppColors.emerald),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text(
                      '${goals.length} ${goals.length == 1 ? 'goal' : 'goals'} · $completedCount reached',
                      style: TextStyle(
                        fontSize: 11.8,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => openGoalSheet(context),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.emerald.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppColors.emerald.withValues(alpha: 0.40),
                            width: 0.85,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.add_rounded,
                              size: 14,
                              color: AppColors.emerald,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              'New Goal',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.emerald,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        if (goals.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: GlassCard(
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
                      Icons.flag_outlined,
                      size: 24,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Set your first savings goal',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Save toward an emergency fund, laptop, or trip with monthly pace targets and 1-tap deposits.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.45,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton.icon(
                    onPressed: () => openGoalSheet(context),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text(
                      'Create Goal',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.emerald,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 11,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: goals.map((goal) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _GoalCard(
                    goal: goal,
                    now: now,
                    onDeposit: () => _openContributeSheet(context, goal),
                    onWithdraw: () => _openContributeSheet(
                      context,
                      goal,
                      isWithdrawal: true,
                    ),
                    onEdit: () => openGoalSheet(context, existing: goal),
                  ),
                );
              }).toList(),
            ),
          ),
      ],
    );
  }
}

class _GoalCard extends StatelessWidget {
  final SavingsGoal goal;
  final DateTime now;
  final VoidCallback onDeposit;
  final VoidCallback onWithdraw;
  final VoidCallback onEdit;

  const _GoalCard({
    required this.goal,
    required this.now,
    required this.onDeposit,
    required this.onWithdraw,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.adaptAccent(Color(goal.colorValue));
    final pct = (goal.progress * 100).round();
    final monthlyNeeded = goal.requiredMonthlyCents(now);
    final daysLeft = goal.daysRemaining(now);

    String subtitle;
    if (goal.isCompleted) {
      subtitle = 'Goal reached!';
    } else if (monthlyNeeded != null && daysLeft != null) {
      subtitle = daysLeft > 0
          ? '${CurrencyFormatter.formatCents(monthlyNeeded)}/mo needed · ${daysLeft}d left'
          : 'Past target date · ${CurrencyFormatter.formatCents(goal.remainingCents)} left';
    } else {
      subtitle = '${CurrencyFormatter.formatCents(goal.remainingCents)} to go';
    }

    return GlassCard(
      borderRadius: 22,
      padding: const EdgeInsets.all(16),
      onTap: onEdit,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Circular Progress Ring with Icon
              SizedBox(
                width: 46,
                height: 46,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CircularProgressIndicator(
                      value: goal.progress,
                      strokeWidth: 3.4,
                      backgroundColor: AppColors.ink(0.09),
                      valueColor: AlwaysStoppedAnimation<Color>(accent),
                    ),
                    Icon(
                      GoalsSection.iconForKey(goal.iconKey),
                      size: 19,
                      color: accent,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.6,
                        color: goal.isCompleted
                            ? AppColors.emerald
                            : AppColors.textSecondary,
                        fontWeight: goal.isCompleted
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    CurrencyFormatter.formatCents(goal.currentCents),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    'of ${CurrencyFormatter.formatCents(goal.targetCents)} · $pct%',
                    style: TextStyle(
                      fontSize: 10.8,
                      fontWeight: FontWeight.w600,
                      color: accent,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Material(
                  color: accent.withValues(alpha: 0.14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                    side: BorderSide(
                      color: accent.withValues(alpha: 0.36),
                      width: 0.85,
                    ),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(11),
                    onTap: onDeposit,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8.5),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_rounded, size: 15, color: accent),
                          const SizedBox(width: 4),
                          Text(
                            'Add Funds',
                            style: TextStyle(
                              fontSize: 12.2,
                              fontWeight: FontWeight.w700,
                              color: accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (goal.currentCents > 0) ...[
                const SizedBox(width: 8),
                Material(
                  color: AppColors.pillFill,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                    side: BorderSide(color: AppColors.ink(0.11), width: 0.8),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(11),
                    onTap: onWithdraw,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8.5,
                      ),
                      child: Text(
                        'Withdraw',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _GoalFormSheet extends StatefulWidget {
  final VaultState vaultState;
  final SavingsGoal? existing;
  final void Function(bool isNew, SavingsGoal goal) onSaved;
  final void Function(SavingsGoal goal) onDeleted;

  const _GoalFormSheet({
    required this.vaultState,
    this.existing,
    required this.onSaved,
    required this.onDeleted,
  });

  @override
  State<_GoalFormSheet> createState() => _GoalFormSheetState();
}

class _GoalFormSheetState extends State<_GoalFormSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _targetCtrl;
  late final TextEditingController _startCtrl;
  late String _iconKey;
  late int _colorValue;
  DateTime? _targetDate;
  String? _error;

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    _nameCtrl = TextEditingController(text: ex?.name ?? '');
    _targetCtrl = TextEditingController(
      text: ex != null ? (ex.targetCents / 100.0).toStringAsFixed(2) : '',
    );
    _startCtrl = TextEditingController(
      text: ex != null && ex.currentCents > 0
          ? (ex.currentCents / 100.0).toStringAsFixed(2)
          : '',
    );
    _iconKey = ex?.iconKey ?? 'savings';
    _colorValue = ex?.colorValue ?? 0xFF10B981;
    _targetDate = ex?.targetDateMs != null
        ? DateTime.fromMillisecondsSinceEpoch(ex!.targetDateMs!)
        : null;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _targetCtrl.dispose();
    _startCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Enter a goal name (e.g., Emergency Fund).');
      return;
    }
    final rawTarget =
        double.tryParse(_targetCtrl.text.trim().replaceAll(',', ''));
    if (rawTarget == null || rawTarget <= 0) {
      setState(() => _error = 'Enter a target amount greater than 0.');
      return;
    }
    final rawStart =
        double.tryParse(_startCtrl.text.trim().replaceAll(',', '')) ?? 0.0;
    final targetCents = (rawTarget * 100).round();
    final currentCents = (rawStart * 100).round().clamp(0, 1 << 50);

    final isNew = widget.existing == null;
    final goal = SavingsGoal(
      id: widget.existing?.id ??
          'goal_${DateTime.now().microsecondsSinceEpoch}',
      name: name,
      targetCents: targetCents,
      currentCents: currentCents,
      targetDateMs: _targetDate?.millisecondsSinceEpoch,
      colorValue: _colorValue,
      iconKey: _iconKey,
      createdAtMs:
          widget.existing?.createdAtMs ?? DateTime.now().millisecondsSinceEpoch,
      contributions: widget.existing?.contributions ?? const [],
    );

    VaultHaptics.medium();
    if (isNew) {
      await widget.vaultState.addSavingsGoal(goal);
    } else {
      await widget.vaultState.updateSavingsGoal(goal);
    }
    if (!mounted) return;
    Navigator.of(context).pop();
    widget.onSaved(isNew, goal);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final bottomSafe = MediaQuery.of(context).viewPadding.bottom;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.88,
          ),
          padding: EdgeInsets.only(bottom: bottomInset),
          decoration: BoxDecoration(
            color: AppColors.isLight
                ? const Color(0xDCF7F6F3)
                : const Color(0xDC11141B),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(top: BorderSide(color: AppColors.ink(0.16), width: 1)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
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
                      widget.existing == null ? 'New Goal' : 'Edit Goal',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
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
                          final ex = widget.existing!;
                          await widget.vaultState.deleteSavingsGoal(ex.id);
                          if (!mounted) return;
                          Navigator.of(context).pop();
                          widget.onDeleted(ex);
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
                      _GoalField(
                        controller: _nameCtrl,
                        label: 'GOAL NAME',
                        hint: 'e.g. Emergency Fund, Trip, MacBook',
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _GoalField(
                              controller: _targetCtrl,
                              label:
                                  'TARGET (${CurrencyFormatter.currencySymbol})',
                              hint: '5000',
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _GoalField(
                              controller: _startCtrl,
                              label:
                                  'ALREADY SAVED (${CurrencyFormatter.currencySymbol})',
                              hint: '0',
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'TARGET DATE (OPTIONAL)',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.0,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      GestureDetector(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _targetDate ??
                                DateTime.now().add(const Duration(days: 180)),
                            firstDate: DateTime.now(),
                            lastDate: DateTime(2040),
                          );
                          if (picked != null) {
                            setState(() => _targetDate = picked);
                          }
                        },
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
                                size: 15,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                _targetDate != null
                                    ? DateFormat('MMM d, y')
                                        .format(_targetDate!)
                                    : 'No deadline',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: _targetDate != null
                                      ? AppColors.textPrimary
                                      : AppColors.textMuted,
                                ),
                              ),
                              const Spacer(),
                              if (_targetDate != null)
                                GestureDetector(
                                  onTap: () =>
                                      setState(() => _targetDate = null),
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 16,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'ICON & COLOR',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.0,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: GoalsSection._iconOptions.map((entry) {
                          final sel = _iconKey == entry.key;
                          final c = AppColors.adaptAccent(Color(_colorValue));
                          return GestureDetector(
                            onTap: () => setState(() => _iconKey = entry.key),
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: sel
                                    ? c.withValues(alpha: 0.18)
                                    : AppColors.pillFill,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: sel
                                      ? c.withValues(alpha: 0.55)
                                      : AppColors.ink(0.10),
                                ),
                              ),
                              child: Icon(
                                entry.value,
                                size: 19,
                                color: sel ? c : AppColors.textSecondary,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: GoalsSection._palette.map((cv) {
                          final sel = _colorValue == cv;
                          final c = AppColors.adaptAccent(Color(cv));
                          return Padding(
                            padding: const EdgeInsets.only(right: 10),
                            child: GestureDetector(
                              onTap: () => setState(() => _colorValue = cv),
                              child: Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: c,
                                  border: Border.all(
                                    color: sel
                                        ? AppColors.textPrimary
                                        : Colors.transparent,
                                    width: 2.2,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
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
              Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  8,
                  20,
                  (bottomSafe > 16 ? bottomSafe : 16) + 6,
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
                      widget.existing == null ? 'Create Goal' : 'Update Goal',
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
        ),
      ),
    );
  }
}

class _GoalContributeSheet extends StatefulWidget {
  final VaultState vaultState;
  final SavingsGoal goal;
  final bool initialWithdraw;
  final void Function(String title, String? sub) onDone;

  const _GoalContributeSheet({
    required this.vaultState,
    required this.goal,
    required this.initialWithdraw,
    required this.onDone,
  });

  @override
  State<_GoalContributeSheet> createState() => _GoalContributeSheetState();
}

class _GoalContributeSheetState extends State<_GoalContributeSheet> {
  final _amtCtrl = TextEditingController();
  late bool _isWithdraw;
  bool _recordTx = false;
  String? _accountId;
  String? _error;

  @override
  void initState() {
    super.initState();
    _isWithdraw = widget.initialWithdraw;
    final accs = widget.vaultState.accounts;
    _accountId = accs.isNotEmpty ? accs.first.id : null;
  }

  @override
  void dispose() {
    _amtCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final bottomSafe = MediaQuery.of(context).viewPadding.bottom;
    final accounts = widget.vaultState.accounts;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            bottomInset + (bottomSafe > 16 ? bottomSafe : 16) + 8,
          ),
          decoration: BoxDecoration(
            color: AppColors.isLight
                ? const Color(0xDCF7F6F3)
                : const Color(0xDC11141B),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(top: BorderSide(color: AppColors.ink(0.16), width: 1)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.ink(0.24),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _isWithdraw
                    ? 'Withdraw from ${widget.goal.name}'
                    : 'Add to ${widget.goal.name}',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Currently ${CurrencyFormatter.formatCents(widget.goal.currentCents)} of ${CurrencyFormatter.formatCents(widget.goal.targetCents)}',
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              _GoalField(
                controller: _amtCtrl,
                label: 'AMOUNT (${CurrencyFormatter.currencySymbol})',
                hint: '100.00',
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
              ),
              if (accounts.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.pillFill,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.ink(0.10)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Also log in Ledger',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Switch.adaptive(
                        value: _recordTx,
                        activeTrackColor:
                            AppColors.emerald.withValues(alpha: 0.45),
                        activeThumbColor: AppColors.emerald,
                        onChanged: (v) => setState(() => _recordTx = v),
                      ),
                    ],
                  ),
                ),
                if (_recordTx) ...[
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: accounts.map((a) {
                        final sel = _accountId == a.id;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: GestureDetector(
                            onTap: () => setState(() => _accountId = a.id),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: sel
                                    ? AppColors.emerald.withValues(alpha: 0.16)
                                    : AppColors.pillFill,
                                borderRadius: BorderRadius.circular(11),
                                border: Border.all(
                                  color: sel
                                      ? AppColors.emerald
                                          .withValues(alpha: 0.48)
                                      : AppColors.ink(0.10),
                                ),
                              ),
                              child: Text(
                                a.name,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight:
                                      sel ? FontWeight.w700 : FontWeight.w500,
                                  color: sel
                                      ? AppColors.emerald
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ],
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.coralText,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () async {
                    final raw = double.tryParse(
                      _amtCtrl.text.trim().replaceAll(',', ''),
                    );
                    if (raw == null || raw <= 0) {
                      setState(() => _error = 'Enter a valid amount.');
                      return;
                    }
                    final cents = (raw * 100).round();
                    VaultHaptics.medium();
                    await widget.vaultState.addGoalContribution(
                      goalId: widget.goal.id,
                      amountCents: cents,
                      isWithdrawal: _isWithdraw,
                      accountId: _accountId,
                      recordTransaction: _recordTx && accounts.isNotEmpty,
                    );
                    if (!mounted) return;
                    Navigator.of(context).pop();
                    widget.onDone(
                      _isWithdraw
                          ? 'Withdrew ${CurrencyFormatter.formatCents(cents)}'
                          : 'Added ${CurrencyFormatter.formatCents(cents)}',
                      widget.goal.name,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        _isWithdraw ? AppColors.coral : AppColors.emerald,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    _isWithdraw ? 'Confirm Withdrawal' : 'Add to Goal',
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GoalField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final TextInputType? keyboardType;

  const _GoalField({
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
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.0,
            color: AppColors.textMuted,
          ),
        ),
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
            hintStyle: TextStyle(color: AppColors.textMuted, fontSize: 13.5),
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
