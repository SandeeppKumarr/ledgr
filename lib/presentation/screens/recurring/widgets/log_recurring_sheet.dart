import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/vault_haptics.dart';
import '../../../../domain/models/models.dart';
import '../../../../state/vault_state.dart';
import '../../../widgets/obsidian_calculator_keypad.dart';
import '../../transactions/manage_categories_screen.dart';
import '../../transactions/widgets/account_selector_bar.dart';
import '../../transactions/widgets/category_selector_bar.dart';

/// Non-scrollable liquid glass Recurring Commitment / Income flyer built out of
/// the exact same components, spacing, and calculator keypad as LogExpenseSheet.
class LogRecurringSheet extends StatefulWidget {
  final VaultState vaultState;
  final bool isIncome;
  final RecurringRule? existing;
  final VoidCallback onClose;
  final void Function(bool isNew, RecurringRule rule) onSaved;

  const LogRecurringSheet({
    super.key,
    required this.vaultState,
    required this.isIncome,
    this.existing,
    required this.onClose,
    required this.onSaved,
  });

  static const double targetHeight = 512.0;

  @override
  State<LogRecurringSheet> createState() => _LogRecurringSheetState();
}

class _LogRecurringSheetState extends State<LogRecurringSheet> {
  static const List<String> _frequencies = [
    'DAILY',
    'WEEKLY',
    'MONTHLY',
    'YEARLY',
  ];

  static final DateFormat _shortDateFmt = DateFormat('MMM d');

  late final TextEditingController _nameController;
  late final TextEditingController _amountController;
  late final TextEditingController _notesController;

  late String _selectedCategory;
  late String _selectedAccountId;
  late DateTime _selectedDate;
  late String _frequency;
  double _amount = 0.0;
  String _formula = '';
  bool _showCalculator = false;
  bool _isSubmitting = false;

  bool get _isEditing => widget.existing != null;
  bool get _isIncome =>
      widget.existing != null ? widget.existing!.isIncome : widget.isIncome;

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    _nameController = TextEditingController(text: ex?.title ?? '');
    _notesController = TextEditingController(text: ex?.note ?? '');
    _amount = ex != null ? ex.amountCents / 100.0 : 0.0;
    _amountController = TextEditingController(
      text: _amount > 0 ? _amount.toStringAsFixed(2) : '',
    );
    _frequency = ex?.frequency ?? 'MONTHLY';
    _selectedDate = ex != null
        ? DateTime.fromMillisecondsSinceEpoch(ex.nextDueMs)
        : DateTime.now();

    final cats = _isIncome
        ? widget.vaultState.incomeCategories
        : widget.vaultState.expenseCategories;
    _selectedCategory = (ex != null && cats.contains(ex.category))
        ? ex.category
        : (cats.isNotEmpty ? cats.first : (_isIncome ? 'Salary' : 'General'));

    final accounts = widget.vaultState.accounts;
    _selectedAccountId =
        (ex != null && accounts.any((a) => a.id == ex.accountId))
            ? ex.accountId
            : (accounts.isNotEmpty ? accounts.first.id : '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _onAmountTextChanged(String text) {
    final cleaned = text.replaceAll(',', '').trim();
    final parsed = double.tryParse(cleaned);
    setState(() {
      _amount = (parsed != null && parsed >= 0) ? parsed : 0.0;
    });
  }

  String _formatDateLabel(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(dt.year, dt.month, dt.day);
    final diff = d.difference(today).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Tomorrow';
    if (diff == -1) return 'Yesterday';
    return _shortDateFmt.format(dt);
  }

  Future<void> _pickDate() async {
    VaultHaptics.selection();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
    }
  }

  void _cycleFrequency() {
    VaultHaptics.selection();
    final idx = _frequencies.indexOf(_frequency.toUpperCase());
    setState(() {
      _frequency = _frequencies[(idx + 1) % _frequencies.length];
    });
  }

  void _openManageCategories() {
    VaultHaptics.light();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ManageCategoriesScreen(
          vaultState: widget.vaultState,
          isIncome: _isIncome,
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      HapticFeedback.vibrate();
      return;
    }
    if (_amount <= 0) {
      HapticFeedback.vibrate();
      return;
    }
    if (_selectedAccountId.isEmpty) {
      HapticFeedback.vibrate();
      return;
    }

    setState(() => _isSubmitting = true);
    VaultHaptics.medium();

    final ex = widget.existing;
    final rule = RecurringRule(
      id: ex?.id ?? 'rec_${DateTime.now().microsecondsSinceEpoch}',
      title: name,
      amountCents: (_amount * 100).round(),
      txType: _isIncome ? 'INCOME' : 'EXPENSE',
      category: _selectedCategory,
      accountId: _selectedAccountId,
      frequency: _frequency,
      nextDueMs: _selectedDate.millisecondsSinceEpoch,
      isActive: ex?.isActive ?? true,
      note: _notesController.text.trim(),
      lastPaidMs: ex?.lastPaidMs,
      lastPaidTxId: ex?.lastPaidTxId,
      previousDueMs: ex?.previousDueMs,
    );

    if (_isEditing) {
      await widget.vaultState.updateRecurringRule(rule);
    } else {
      await widget.vaultState.addRecurringRule(rule);
    }

    if (!mounted) return;
    widget.onClose();
    widget.onSaved(!_isEditing, rule);
  }

  String get _freqLabel {
    switch (_frequency.toUpperCase()) {
      case 'DAILY':
        return 'Daily';
      case 'WEEKLY':
        return 'Weekly';
      case 'YEARLY':
        return 'Yearly';
      case 'MONTHLY':
      default:
        return 'Monthly';
    }
  }

  Widget _buildCalculatorView() {
    return SizedBox(
      height: LogRecurringSheet.targetHeight - 18.0,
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
          Text(
            'Calculator',
            style: TextStyle(
              fontSize: 18.5,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: AppColors.textPrimary,
              fontFamily: 'PlusJakartaSans',
            ),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.ink(0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.ink(0.14), width: 1.0),
            ),
            child: Row(
              children: [
                Text(
                  CurrencyFormatter.currencySymbol,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink(0.75),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _formula.isNotEmpty
                            ? _formula
                            : (_amount > 0 ? _amount.toStringAsFixed(2) : '0.00'),
                        maxLines: 1,
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                          fontFamily: 'PlusJakartaSans',
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          ObsidianCalculatorKeypad(
            initialAmount: _amount,
            onAmountChanged: (val) => setState(() => _amount = val),
            onFormulaChanged: (f) => setState(() => _formula = f),
          ),
          const Spacer(),
          GestureDetector(
            onTap: () {
              VaultHaptics.selection();
              _amountController.text =
                  _amount > 0 ? _amount.toStringAsFixed(2) : '';
              setState(() => _showCalculator = false);
            },
            child: Container(
              height: 46,
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.ink(0.16),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.ink(0.38),
                  width: 1.1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.ink(0.12),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  'Done',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'PlusJakartaSans',
                    letterSpacing: -0.2,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accounts = widget.vaultState.accounts;
    final titleText = _isEditing
        ? (_isIncome ? 'Edit Income' : 'Edit Commitment')
        : (_isIncome ? 'New Income' : 'New Commitment');
    final submitLabel = _isEditing
        ? 'Save Changes'
        : (_isIncome ? 'Add Income' : 'Add Commitment');

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 340),
        switchInCurve: Curves.easeOutQuart,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) {
          final isCalc = child.key == const ValueKey('calc');
          final beginOffset = isCalc
              ? const Offset(0.0, 0.12)
              : const Offset(0.0, -0.06);
          return FadeTransition(
            opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
            child: SlideTransition(
              position: Tween<Offset>(
                begin: beginOffset,
                end: Offset.zero,
              ).animate(animation),
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.95, end: 1.0).animate(animation),
                child: child,
              ),
            ),
          );
        },
        child: _showCalculator
            ? KeyedSubtree(
                key: const ValueKey('calc'),
                child: _buildCalculatorView(),
              )
            : KeyedSubtree(
                key: const ValueKey('form'),
                child: SizedBox(
                  height: LogRecurringSheet.targetHeight - 18.0,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top Drag Indicator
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

                      // Header
                      Text(
                        titleText,
                        style: TextStyle(
                          fontSize: 18.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                          color: AppColors.textPrimary,
                          fontFamily: 'PlusJakartaSans',
                        ),
                      ),
                      const SizedBox(height: 10),

                      // 1. Name Field (exact LogExpenseSheet style)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: AppColors.ink(0.08),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.ink(0.14),
                            width: 1.0,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _isIncome
                                  ? Icons.work_outline_rounded
                                  : Icons.shopping_bag_outlined,
                              color: AppColors.ink(0.60),
                              size: 17,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: _nameController,
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 13.0,
                                  fontWeight: FontWeight.w600,
                                  fontFamily: 'PlusJakartaSans',
                                ),
                                cursorColor: AppColors.textPrimary,
                                decoration: InputDecoration(
                                  hintText: _isIncome
                                      ? 'Name (e.g. Monthly Salary)'
                                      : 'Name (e.g. Netflix, Rent)',
                                  hintStyle: TextStyle(
                                    color: AppColors.ink(0.50),
                                    fontSize: 12.5,
                                  ),
                                  border: InputBorder.none,
                                  isDense: true,
                                  contentPadding:
                                      const EdgeInsets.symmetric(vertical: 9),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),

                      // 2. Date & Frequency (Single compact row!)
                      Text(
                        'DATE & FREQUENCY',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                          color: AppColors.ink(0.85),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          // Date picker pill
                          Expanded(
                            flex: 6,
                            child: GestureDetector(
                              onTap: _pickDate,
                              behavior: HitTestBehavior.opaque,
                              child: Container(
                                height: 36,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                decoration: BoxDecoration(
                                  color: AppColors.ink(0.08),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: AppColors.ink(0.14),
                                    width: 1.0,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.calendar_today_rounded,
                                      size: 13.5,
                                      color: AppColors.ink(0.75),
                                    ),
                                    const SizedBox(width: 7),
                                    Expanded(
                                      child: Text(
                                        _formatDateLabel(_selectedDate),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12.2,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textPrimary,
                                          fontFamily: 'PlusJakartaSans',
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Frequency selector pill (tap to cycle Daily/Weekly/Monthly/Yearly)
                          Expanded(
                            flex: 5,
                            child: GestureDetector(
                              onTap: _cycleFrequency,
                              behavior: HitTestBehavior.opaque,
                              child: Container(
                                height: 36,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                decoration: BoxDecoration(
                                  color: AppColors.ink(0.12),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: AppColors.ink(0.24),
                                    width: 1.0,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.event_repeat_rounded,
                                      size: 14,
                                      color: AppColors.ink(0.85),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        _freqLabel,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12.2,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary,
                                          fontFamily: 'PlusJakartaSans',
                                        ),
                                      ),
                                    ),
                                    Icon(
                                      Icons.unfold_more_rounded,
                                      size: 14,
                                      color: AppColors.ink(0.65),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // 3. Category (exact CategorySelectorBar from LogExpenseSheet!)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'CATEGORY',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              color: AppColors.ink(0.85),
                            ),
                          ),
                          GestureDetector(
                            onTap: _openManageCategories,
                            behavior: HitTestBehavior.opaque,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 2,
                              ),
                              child: Icon(
                                Icons.edit_rounded,
                                size: 14,
                                color: AppColors.ink(0.75),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      CategorySelectorBar(
                        vaultState: widget.vaultState,
                        selectedCategory: _selectedCategory,
                        isIncome: _isIncome,
                        onCategorySelected: (cat) =>
                            setState(() => _selectedCategory = cat),
                      ),
                      const SizedBox(height: 10),

                      // 4. Account (exact AccountSelectorBar from LogExpenseSheet!)
                      Text(
                        _isIncome ? 'DEPOSIT TO' : 'PAID FROM',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                          color: AppColors.ink(0.85),
                        ),
                      ),
                      const SizedBox(height: 6),
                      AccountSelectorBar(
                        accounts: accounts,
                        accountBalances:
                            widget.vaultState.summary?.accountBalances ??
                                const {},
                        selectedAccountId: _selectedAccountId,
                        onAccountSelected: (id) =>
                            setState(() => _selectedAccountId = id),
                      ),
                      const SizedBox(height: 10),

                      // 5. Amount + Calculator Toggle (exact LogExpenseSheet style!)
                      Text(
                        'AMOUNT',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                          color: AppColors.ink(0.85),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        height: 48,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: AppColors.ink(0.08),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.ink(0.14),
                            width: 1.0,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                              CurrencyFormatter.currencySymbol,
                              style: TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                                color: AppColors.ink(0.85),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: TextField(
                                controller: _amountController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                onChanged: _onAmountTextChanged,
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 21,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.6,
                                  fontFamily: 'PlusJakartaSans',
                                ),
                                cursorColor: AppColors.textPrimary,
                                decoration: InputDecoration(
                                  hintText: '0.00',
                                  hintStyle: TextStyle(
                                    color: AppColors.ink(0.45),
                                    fontSize: 21,
                                    fontWeight: FontWeight.w800,
                                  ),
                                  border: InputBorder.none,
                                  isDense: true,
                                  contentPadding: EdgeInsets.zero,
                                ),
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                VaultHaptics.selection();
                                FocusScope.of(context).unfocus();
                                setState(() => _showCalculator = true);
                              },
                              behavior: HitTestBehavior.opaque,
                              child: Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: AppColors.ink(0.12),
                                  borderRadius: BorderRadius.circular(9),
                                  border: Border.all(
                                    color: AppColors.ink(0.30),
                                    width: 0.9,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.ink(0.10),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                alignment: Alignment.center,
                                child: Icon(
                                  Icons.calculate_rounded,
                                  size: 17,
                                  color: AppColors.ink(0.85),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // 6. Optional Note (exact LogExpenseSheet style!)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: AppColors.ink(0.08),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.ink(0.14),
                            width: 1.0,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.edit_note_rounded,
                              color: AppColors.ink(0.60),
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: _notesController,
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 13.0,
                                  fontWeight: FontWeight.w500,
                                  fontFamily: 'PlusJakartaSans',
                                ),
                                cursorColor: AppColors.textPrimary,
                                decoration: InputDecoration(
                                  hintText: 'Note (optional)',
                                  hintStyle: TextStyle(
                                    color: AppColors.ink(0.50),
                                    fontSize: 12.5,
                                  ),
                                  border: InputBorder.none,
                                  isDense: true,
                                  contentPadding:
                                      const EdgeInsets.symmetric(vertical: 9),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const Spacer(),

                      // 7. Submit Button (exact LogExpenseSheet style!)
                      GestureDetector(
                        onTap: _isSubmitting ? () {} : _submit,
                        child: Container(
                          height: 46,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: AppColors.ink(0.16),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: AppColors.ink(0.38),
                              width: 1.1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.ink(0.12),
                                blurRadius: 10,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Center(
                            child: _isSubmitting
                                ? SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.0,
                                      color: AppColors.textPrimary,
                                    ),
                                  )
                                : Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        _isEditing
                                            ? Icons.check_rounded
                                            : Icons.add_rounded,
                                        color: AppColors.textPrimary,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        submitLabel,
                                        style: TextStyle(
                                          color: AppColors.textPrimary,
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w700,
                                          fontFamily: 'PlusJakartaSans',
                                          letterSpacing: -0.2,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
