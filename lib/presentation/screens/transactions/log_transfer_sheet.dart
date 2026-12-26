import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../domain/models/models.dart';
import '../../../../state/vault_state.dart';
import '../../widgets/obsidian_calculator_keypad.dart';
import 'widgets/account_selector_bar.dart';
import 'widgets/date_time_selector.dart';

class LogTransferSheet extends StatefulWidget {
  final VaultState vaultState;
  final Transaction? transaction;
  final VoidCallback? onClose;
  final bool isEmbedded;

  const LogTransferSheet({
    super.key,
    required this.vaultState,
    this.transaction,
    this.onClose,
    this.isEmbedded = false,
  });

  @override
  State<LogTransferSheet> createState() => _LogTransferSheetState();
}

class _LogTransferSheetState extends State<LogTransferSheet> {
  final _notesController = TextEditingController();
  final _amountController = TextEditingController();

  double _amount = 0.0;
  String _formula = '';
  late String _fromAccountId;
  late String _toAccountId;
  DateTime _selectedDateTime = DateTime.now();
  bool _isSubmitting = false;
  bool _showCalculator = false;

  @override
  void initState() {
    super.initState();
    final tx = widget.transaction;
    final accounts = widget.vaultState.accounts;

    if (tx != null) {
      _notesController.text = tx.notes;
      _amount = tx.amountCents / 100.0;
      _formula = _amount > 0 ? _amount.toStringAsFixed(2) : '';
      _amountController.text = _amount > 0 ? _amount.toStringAsFixed(2) : '';
      _fromAccountId = tx.accountId;
      _toAccountId = tx.toAccountId ??
          accounts
              .firstWhere((a) => a.id != _fromAccountId, orElse: () => accounts.first)
              .id;
      _selectedDateTime = DateTime.fromMillisecondsSinceEpoch(tx.timestampMs);
    } else {
      if (accounts.length >= 2) {
        _fromAccountId = accounts[0].id;
        _toAccountId = accounts[1].id;
      } else if (accounts.isNotEmpty) {
        _fromAccountId = accounts[0].id;
        _toAccountId = accounts[0].id;
      } else {
        _fromAccountId = '';
        _toAccountId = '';
      }
    }
  }

  @override
  void dispose() {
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
          content: Text('Please enter a valid transfer amount'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    if (_fromAccountId.isEmpty || _toAccountId.isEmpty) {
      HapticFeedback.vibrate();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select both from and to accounts'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    if (_fromAccountId == _toAccountId) {
      HapticFeedback.vibrate();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cannot transfer to the same account'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    final amountCents = (_amount * 100).round();
    setState(() => _isSubmitting = true);
    HapticFeedback.heavyImpact();

    final bool isEditing = widget.transaction != null;
    final bool success;

    if (isEditing) {
      success = await widget.vaultState.editTransaction(
        id: widget.transaction!.id,
        accountId: _fromAccountId,
        toAccountId: _toAccountId,
        txType: 'TRANSFER',
        amountCents: amountCents,
        category: 'Transfer',
        payee: '',
        notes: _notesController.text.trim(),
        timestampMs: _selectedDateTime.millisecondsSinceEpoch,
      );
    } else {
      success = await widget.vaultState.createTransfer(
        fromAccountId: _fromAccountId,
        toAccountId: _toAccountId,
        amountCents: amountCents,
        notes: _notesController.text.trim(),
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

  Widget _buildCalculatorView() {
    final resultText = '${CurrencyFormatter.currencySymbol}${_amount.toStringAsFixed(2)}';
    final exprText = _formula.isNotEmpty ? _formula : '0';

    return SizedBox(
      height: 496.0 - 18.0,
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
          const SizedBox(height: 10),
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
          : KeyedSubtree(
              key: const ValueKey('form'),
              child: SizedBox(
            height: 496.0 - 18.0,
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

                Text(
                  isEditing ? 'Edit Transfer' : 'Transfer Funds',
                  style: const TextStyle(
                    fontSize: 18.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    color: Colors.white,
                    fontFamily: 'PlusJakartaSans',
                  ),
                ),
                const SizedBox(height: 10),

                // 1. Date & Time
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

                // 2. From Account
                Text(
                  'FROM ACCOUNT',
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
                  selectedAccountId: _fromAccountId,
                  onAccountSelected: (id) => setState(() => _fromAccountId = id),
                ),
                const SizedBox(height: 10),

                // 3. To Account (with 1-tap Swap From ↔ To button)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'TO ACCOUNT',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: Colors.white.withOpacity(0.85),
                      ),
                    ),
                    if (accounts.length >= 2)
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() {
                            final tmp = _fromAccountId;
                            _fromAccountId = _toAccountId;
                            _toAccountId = tmp;
                          });
                        },
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(100),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.16),
                              width: 0.85,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.swap_vert_rounded,
                                size: 12.5,
                                color: Colors.white.withOpacity(0.85),
                              ),
                              const SizedBox(width: 3),
                              Text(
                                'Swap',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white.withOpacity(0.85),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                AccountSelectorBar(
                  accounts: accounts,
                  accountBalances: widget.vaultState.summary?.accountBalances ?? const {},
                  selectedAccountId: _toAccountId,
                  onAccountSelected: (id) => setState(() => _toAccountId = id),
                ),
                const SizedBox(height: 10),

                // 5. Amount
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
                // 4. Optional Note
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
                            contentPadding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                const Spacer(),

                // 6. Submit Button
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
                                  isEditing ? Icons.check_rounded : Icons.swap_horiz_rounded,
                                  color: Colors.white,
                                  size: 18,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  isEditing ? 'Save Changes' : 'Transfer Funds',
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
