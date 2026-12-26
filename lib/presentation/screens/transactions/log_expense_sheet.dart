import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../domain/models/models.dart';
import '../../../../state/vault_state.dart';
import '../../widgets/obsidian_calculator_keypad.dart';
import 'manage_categories_screen.dart';
import 'widgets/account_selector_bar.dart';
import 'widgets/category_selector_bar.dart';
import 'widgets/date_time_selector.dart';

class LogExpenseSheet extends StatefulWidget {
  final VaultState vaultState;
  final Transaction? transaction;
  final VoidCallback? onClose;
  final bool isEmbedded;

  const LogExpenseSheet({
    super.key,
    required this.vaultState,
    this.transaction,
    this.onClose,
    this.isEmbedded = false,
  });

  @override
  State<LogExpenseSheet> createState() => _LogExpenseSheetState();
}

class _LogExpenseSheetState extends State<LogExpenseSheet> {
  final _payeeController = TextEditingController();
  final _notesController = TextEditingController();
  final _amountController = TextEditingController();

  double _amount = 0.0;
  String _formula = '';
  late String _selectedCategory;
  late String _selectedAccountId;
  DateTime _selectedDateTime = DateTime.now();
  bool _isSubmitting = false;
  bool _showCalculator = false;
  bool _showRecent = false;

  @override
  void initState() {
    super.initState();
    final tx = widget.transaction;
    final accounts = widget.vaultState.accounts;
    final categories = widget.vaultState.expenseCategories;

    if (tx != null) {
      final cleanCat = CategorySelectorBar.stripLeadingEmoji(tx.category);
      _payeeController.text =
          (tx.payee != tx.category && tx.payee != cleanCat) ? tx.payee : '';
      _notesController.text = tx.notes;
      _amount = tx.amountCents / 100.0;
      _formula = _amount > 0 ? _amount.toStringAsFixed(2) : '';
      _amountController.text = _amount > 0 ? _amount.toStringAsFixed(2) : '';
      _selectedCategory = tx.category;
      _selectedAccountId = tx.accountId;
      _selectedDateTime = DateTime.fromMillisecondsSinceEpoch(tx.timestampMs);
    } else {
      _selectedCategory = categories.isNotEmpty ? categories.first : 'Dining';
      _selectedAccountId = accounts.isNotEmpty ? accounts.first.id : '';
    }
  }

  @override
  void dispose() {
    _payeeController.dispose();
    _notesController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  void _onAmountTextChanged(String value) {
    final parsed = double.tryParse(value.replaceAll(',', '').trim()) ?? 0.0;
    setState(() {
      _amount = parsed;
      _formula = value;
    });
  }

  Future<void> _submit() async {
    if (_amount <= 0.0) {
      HapticFeedback.vibrate();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid amount'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    if (_selectedAccountId.isEmpty) {
      HapticFeedback.vibrate();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select an account'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    final customName = _payeeController.text.trim();
    final payee = customName.isNotEmpty
        ? customName
        : CategorySelectorBar.stripLeadingEmoji(_selectedCategory);
    final noteText = _notesController.text.trim();
    final amountCents = (_amount * 100).round();

    setState(() => _isSubmitting = true);
    HapticFeedback.heavyImpact();

    final bool isEditing = widget.transaction != null;
    final bool success;

    if (isEditing) {
      success = await widget.vaultState.editTransaction(
        id: widget.transaction!.id,
        accountId: _selectedAccountId,
        txType: 'EXPENSE',
        amountCents: amountCents,
        category: _selectedCategory,
        payee: payee,
        notes: noteText,
        timestampMs: _selectedDateTime.millisecondsSinceEpoch,
      );
    } else {
      success = await widget.vaultState.createTransaction(
        accountId: _selectedAccountId,
        txType: 'EXPENSE',
        amountCents: amountCents,
        category: _selectedCategory,
        payee: payee,
        notes: noteText,
        timestampMs: _selectedDateTime.millisecondsSinceEpoch,
      );
    }

    if (mounted) {
      setState(() => _isSubmitting = false);
      if (success) {
        if (widget.onClose != null) {
          widget.onClose!();
        } else {
          Navigator.of(context).pop();
        }
      }
    }
  }

  void _openManageCategories() {
    HapticFeedback.selectionClick();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ManageCategoriesScreen(
          vaultState: widget.vaultState,
          isIncome: false,
        ),
      ),
    ).then((_) {
      if (!mounted) return;
      final cats = widget.vaultState.expenseCategories;
      if (cats.isNotEmpty && !cats.contains(_selectedCategory)) {
        setState(() => _selectedCategory = cats.first);
      } else {
        setState(() {});
      }
    });
  }

  List<Transaction> _recentExpenses() {
    final seen = <String>{};
    final out = <Transaction>[];
    final txs = widget.vaultState.summary?.recentTransactions ?? const <Transaction>[];
    for (final tx in txs) {
      if (tx.txType != 'EXPENSE') continue;
      final key = '${tx.payee.toLowerCase()}|${tx.category.toLowerCase()}|${tx.amountCents}';
      if (!seen.add(key)) continue;
      out.add(tx);
      if (out.length >= 6) break;
    }
    return out;
  }

  void _applyRecent(Transaction tx) {
    HapticFeedback.selectionClick();
    final accounts = widget.vaultState.accounts;
    setState(() {
      _payeeController.text = tx.payee;
      _notesController.text = tx.notes;
      _amount = tx.amountCents / 100.0;
      _formula = _amount > 0 ? _amount.toStringAsFixed(2) : '';
      _amountController.text = _amount > 0 ? _amount.toStringAsFixed(2) : '';
      final cats = widget.vaultState.expenseCategories;
      final clean = CategorySelectorBar.stripLeadingEmoji(tx.category).toLowerCase();
      for (final c in cats) {
        if (CategorySelectorBar.stripLeadingEmoji(c).toLowerCase() == clean) {
          _selectedCategory = c;
          break;
        }
      }
      if (accounts.any((a) => a.id == tx.accountId)) {
        _selectedAccountId = tx.accountId;
      }
      _showRecent = false;
    });
  }

  Widget _buildRecentView() {
    final recent = _recentExpenses();
    final accountsById = widget.vaultState.summary?.accountsById ?? const <String, Account>{};
    return SizedBox(
      height: 512.0 - 18.0,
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
                  color: Colors.white.withOpacity(0.60),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Repeat Expense',
                style: TextStyle(
                  fontSize: 18.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  color: Colors.white,
                  fontFamily: 'PlusJakartaSans',
                ),
              ),
              GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _showRecent = false);
                },
                behavior: HitTestBehavior.opaque,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.18),
                      width: 0.9,
                    ),
                  ),
                  child: const Text(
                    'Back',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: recent.isEmpty
                ? Center(
                    child: Text(
                      'No recent expenses to repeat yet.',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white.withOpacity(0.55),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: EdgeInsets.zero,
                    itemCount: recent.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final tx = recent[i];
                      final title = tx.payee.trim().isNotEmpty
                          ? tx.payee.trim()
                          : CategorySelectorBar.stripLeadingEmoji(tx.category);
                      final accName = accountsById[tx.accountId]?.name ?? 'Account';
                      return Material(
                        color: Colors.white.withOpacity(0.06),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color: Colors.white.withOpacity(0.12),
                            width: 0.9,
                          ),
                        ),
                        child: InkWell(
                          onTap: () => _applyRecent(tx),
                          borderRadius: BorderRadius.circular(14),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${CategorySelectorBar.stripLeadingEmoji(tx.category)} · $accName',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: Colors.white.withOpacity(0.58),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  CurrencyFormatter.formatCents(-tx.amountCents),
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                    fontFeatures: [FontFeature.tabularFigures()],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalculatorView() {
    final resultText = '${CurrencyFormatter.currencySymbol}${_amount.toStringAsFixed(2)}';
    final exprText = _formula.isNotEmpty ? _formula : '0';

    return SizedBox(
      height: 512.0 - 18.0,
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
                  color: Colors.white.withOpacity(0.60),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
          const Text(
            'Calculate Amount',
            style: TextStyle(
              fontSize: 18.5,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: Colors.white,
              fontFamily: 'PlusJakartaSans',
            ),
          ),
          const SizedBox(height: 10),
          Container(
            height: 68,
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withOpacity(0.14), width: 1.0),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (RegExp(r'[+\-×÷]').hasMatch(_formula)) ...[
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    reverse: true,
                    child: Text(
                      '= ${_amount.toStringAsFixed(2)}',
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.55),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'PlusJakartaSans',
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                ],
                Row(
                  children: [
                    Text(
                      CurrencyFormatter.currencySymbol,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Colors.white.withOpacity(0.85),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          reverse: true,
                          child: Text(
                            exprText,
                            maxLines: 1,
                            softWrap: false,
                            style: const TextStyle(
                              color: Colors.white,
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
              HapticFeedback.selectionClick();
              _amountController.text =
                  _amount > 0 ? _amount.toStringAsFixed(2) : '';
              setState(() => _showCalculator = false);
            },
            child: Container(
              height: 46,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.16),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: Colors.white.withOpacity(0.38),
                  width: 1.1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.white.withOpacity(0.12),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Center(
                child: Text(
                  'Done',
                  style: TextStyle(
                    color: Colors.white,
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
    final isEditing = widget.transaction != null;

    final Widget content = AnimatedSwitcher(
      duration: const Duration(milliseconds: 360),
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
          : _showRecent
              ? KeyedSubtree(
                  key: const ValueKey('recent'),
                  child: _buildRecentView(),
                )
              : KeyedSubtree(
                  key: const ValueKey('form'),
              child: SizedBox(
            height: 512.0 - 18.0,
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
                        color: Colors.white.withOpacity(0.60),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),

                // Header Title + in-card Repeat Recent morph trigger
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isEditing ? 'Edit Expense' : 'Log Expense',
                      style: const TextStyle(
                        fontSize: 18.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                        color: Colors.white,
                        fontFamily: 'PlusJakartaSans',
                      ),
                    ),
                    if (!isEditing && _recentExpenses().isNotEmpty)
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          FocusScope.of(context).unfocus();
                          setState(() => _showRecent = true);
                        },
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(100),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.16),
                              width: 0.9,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.history_rounded,
                                size: 13,
                                color: Colors.white.withOpacity(0.85),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Recent',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white.withOpacity(0.88),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),

                // 1. Optional Transaction Name (First field)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.14),
                      width: 1.0,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.shopping_bag_outlined,
                        color: Colors.white.withOpacity(0.60),
                        size: 17,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _payeeController,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13.0,
                            fontWeight: FontWeight.w600,
                            fontFamily: 'PlusJakartaSans',
                          ),
                          cursorColor: Colors.white,
                          decoration: InputDecoration(
                            hintText: 'Name (optional)',
                            hintStyle: TextStyle(
                              color: Colors.white.withOpacity(0.50),
                              fontSize: 12.5,
                            ),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(vertical: 9),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // 2. Date & Time
                Text(
                  'DATE & TIME',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: Colors.white.withOpacity(0.85),
                  ),
                ),
                const SizedBox(height: 6),
                DateTimeSelectorBar(
                  selectedDateTime: _selectedDateTime,
                  onDateTimeChanged: (dt) => setState(() => _selectedDateTime = dt),
                ),
                const SizedBox(height: 10),

                // 3. Category (with Manage Edit Icon)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'CATEGORY',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: Colors.white.withOpacity(0.85),
                      ),
                    ),
                    GestureDetector(
                      onTap: _openManageCategories,
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                        child: Icon(
                          Icons.edit_rounded,
                          size: 14,
                          color: Colors.white.withOpacity(0.75),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                CategorySelectorBar(
                  vaultState: widget.vaultState,
                  selectedCategory: _selectedCategory,
                  isIncome: false,
                  onCategorySelected: (cat) => setState(() => _selectedCategory = cat),
                ),
                const SizedBox(height: 10),

                // 4. Paid From Account
                Text(
                  'PAID FROM',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: Colors.white.withOpacity(0.85),
                  ),
                ),
                const SizedBox(height: 6),
                AccountSelectorBar(
                  accounts: accounts,
                  accountBalances: widget.vaultState.summary?.accountBalances ?? const {},
                  selectedAccountId: _selectedAccountId,
                  onAccountSelected: (id) => setState(() => _selectedAccountId = id),
                ),
                const SizedBox(height: 10),

                // 6. Amount
                Text(
                  'AMOUNT',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: Colors.white.withOpacity(0.85),
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.14),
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
                          color: Colors.white.withOpacity(0.85),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: TextField(
                          controller: _amountController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          onChanged: _onAmountTextChanged,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.6,
                            fontFamily: 'PlusJakartaSans',
                          ),
                          cursorColor: Colors.white,
                          decoration: InputDecoration(
                            hintText: '0.00',
                            hintStyle: TextStyle(
                              color: Colors.white.withOpacity(0.45),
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
                          HapticFeedback.selectionClick();
                          FocusScope.of(context).unfocus();
                          setState(() => _showCalculator = true);
                        },
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.30),
                              width: 0.9,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.white.withOpacity(0.10),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.calculate_rounded,
                            size: 17,
                            color: Colors.white.withOpacity(0.85),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                // 5. Optional Note
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.14),
                      width: 1.0,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.edit_note_rounded,
                        color: Colors.white.withOpacity(0.60),
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _notesController,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13.0,
                            fontWeight: FontWeight.w500,
                            fontFamily: 'PlusJakartaSans',
                          ),
                          cursorColor: Colors.white,
                          decoration: InputDecoration(
                            hintText: 'Note (optional)',
                            hintStyle: TextStyle(
                              color: Colors.white.withOpacity(0.50),
                              fontSize: 12.5,
                            ),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(vertical: 9),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                const Spacer(),

                // 7. Submit Button
                GestureDetector(
                  onTap: _isSubmitting ? () {} : _submit,
                  child: Container(
                    height: 46,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.16),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.38),
                        width: 1.1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.white.withOpacity(0.12),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Center(
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.0,
                                color: Colors.white,
                              ),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  isEditing ? Icons.check_rounded : Icons.add_rounded,
                                  color: Colors.white,
                                  size: 18,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  isEditing ? 'Save Changes' : 'Log Expense',
                                  style: const TextStyle(
                                    color: Colors.white,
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
    );

    if (widget.isEmbedded) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
        child: content,
      );
    }

    return Padding(
      padding: EdgeInsets.only(
        left: 14,
        right: 14,
        top: 14,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          gradient: AppGradients.specularBorder,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.55),
              blurRadius: 36,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        padding: const EdgeInsets.all(1.0),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(29),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: Container(
              color: const Color(0xCC0E1117),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}
