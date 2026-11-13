import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../domain/models/models.dart';
import '../../../../state/vault_state.dart';
import '../../widgets/obsidian_calculator_keypad.dart';
import 'widgets/account_selector_bar.dart';
import 'widgets/category_selector_bar.dart';
import 'widgets/date_time_selector.dart';

class LogIncomeSheet extends StatefulWidget {
  final VaultState vaultState;
  final Transaction? transaction;
  final VoidCallback? onClose;
  final bool isEmbedded;

  const LogIncomeSheet({
    super.key,
    required this.vaultState,
    this.transaction,
    this.onClose,
    this.isEmbedded = false,
  });

  @override
  State<LogIncomeSheet> createState() => _LogIncomeSheetState();
}

class _LogIncomeSheetState extends State<LogIncomeSheet> {
  final _payerController = TextEditingController();
  final _notesController = TextEditingController();

  double _amount = 0.0;
  String _formula = '';
  late String _selectedCategory;
  late String _selectedAccountId;
  DateTime _selectedDateTime = DateTime.now();
  bool _isSubmitting = false;

  static const Color _accentColor = AppColors.cyan;

  @override
  void initState() {
    super.initState();
    final tx = widget.transaction;
    final accounts = widget.vaultState.accounts;
    final categories = widget.vaultState.incomeCategories;

    if (tx != null) {
      _payerController.text = tx.payee;
      _notesController.text = tx.notes;
      _amount = tx.amountCents / 100.0;
      _formula = _amount.toStringAsFixed(2);
      _selectedCategory = tx.category;
      _selectedAccountId = tx.accountId;
      _selectedDateTime = DateTime.fromMillisecondsSinceEpoch(tx.timestampMs);
    } else {
      _selectedCategory = categories.firstWhere(
        (c) => c.toLowerCase().contains('salary') || c.toLowerCase().contains('income'),
        orElse: () => categories.isNotEmpty ? categories.first : 'Salary',
      );
      _selectedAccountId = accounts.isNotEmpty ? accounts.first.id : '';
    }
  }

  @override
  void dispose() {
    _payerController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final payer = _payerController.text.trim();
    if (payer.isEmpty) {
      HapticFeedback.vibrate();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter an income source or payer'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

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
          content: Text('Please select a destination account'),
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
        accountId: _selectedAccountId,
        txType: 'INCOME',
        amountCents: amountCents,
        category: _selectedCategory,
        payee: payer,
        notes: _notesController.text.trim(),
        timestampMs: _selectedDateTime.millisecondsSinceEpoch,
      );
    } else {
      success = await widget.vaultState.createTransaction(
        accountId: _selectedAccountId,
        txType: 'INCOME',
        amountCents: amountCents,
        category: _selectedCategory,
        payee: payer,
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

  @override
  Widget build(BuildContext context) {
    final accounts = widget.vaultState.accounts;
    final isEditing = widget.transaction != null;

    final content = SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Drag Indicator (Obsidian pill)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.only(top: 2, bottom: 8),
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

          // Header Title
          Row(
            children: [
              Text(
                isEditing ? 'Edit Income' : 'Add Income',
                style: const TextStyle(
                  fontSize: 19.0,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  color: Colors.white,
                  fontFamily: 'PlusJakartaSans',
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _accentColor.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _accentColor.withOpacity(0.40),
                    width: 0.8,
                  ),
                ),
                child: const Text(
                  'INCOME',
                  style: TextStyle(
                    color: _accentColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 1. Payer / Income Source (Glass Input Well)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: Colors.white.withOpacity(0.22),
                width: 1.0,
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.payments_outlined,
                  color: _accentColor,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _payerController,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14.0,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'PlusJakartaSans',
                    ),
                    cursorColor: _accentColor,
                    decoration: InputDecoration(
                      hintText: 'Income Source (e.g. Acme Corp Salary)',
                      hintStyle: TextStyle(
                        color: Colors.white.withOpacity(0.55),
                        fontSize: 13.0,
                        fontWeight: FontWeight.w400,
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
          const SizedBox(height: 12),

          // 2. Amount Hero Display + Live Formula
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: Colors.white.withOpacity(0.22),
                width: 1.0,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'AMOUNT RECEIVED',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: Colors.white.withOpacity(0.90),
                      ),
                    ),
                    if (_formula.isNotEmpty && _formula != _amount.toStringAsFixed(2))
                      Text(
                        _formula,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: _accentColor.withOpacity(0.85),
                          fontFamily: 'PlusJakartaSans',
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Text(
                      '+\$',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: _accentColor,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _amount.toStringAsFixed(2),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                        fontFamily: 'PlusJakartaSans',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // 3. Compact Obsidian Calculator Keypad
          ObsidianCalculatorKeypad(
            initialAmount: _amount,
            accentColor: _accentColor,
            onAmountChanged: (val) {
              setState(() => _amount = val);
            },
            onFormulaChanged: (f) {
              setState(() => _formula = f);
            },
          ),
          const SizedBox(height: 14),

          // 4. Category Selector (Horizontal Scrolling with + New)
          Text(
            'CATEGORY',
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: Colors.white.withOpacity(0.90),
            ),
          ),
          const SizedBox(height: 6),
          CategorySelectorBar(
            vaultState: widget.vaultState,
            selectedCategory: _selectedCategory,
            accentColor: _accentColor,
            isIncome: true,
            onCategorySelected: (cat) => setState(() => _selectedCategory = cat),
          ),
          const SizedBox(height: 14),

          // 5. Destination Account Selector
          Text(
            'DEPOSIT TO',
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: Colors.white.withOpacity(0.90),
            ),
          ),
          const SizedBox(height: 6),
          AccountSelectorBar(
            accounts: accounts,
            selectedAccountId: _selectedAccountId,
            accentColor: _accentColor,
            onAccountSelected: (id) => setState(() => _selectedAccountId = id),
          ),
          const SizedBox(height: 14),

          // 6. Date & Time Selector
          Text(
            'DATE & TIME',
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: Colors.white.withOpacity(0.90),
            ),
          ),
          const SizedBox(height: 6),
          DateTimeSelectorBar(
            selectedDateTime: _selectedDateTime,
            accentColor: _accentColor,
            onDateTimeChanged: (dt) => setState(() => _selectedDateTime = dt),
          ),
          const SizedBox(height: 14),

          // 7. Optional Notes
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: Colors.white.withOpacity(0.22),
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
                    cursorColor: _accentColor,
                    decoration: InputDecoration(
                      hintText: 'Notes (optional)',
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
          const SizedBox(height: 18),

          // 8. Submit Button: Translucent Emerald Glass with Accent Border & Glow
          GestureDetector(
            onTap: _isSubmitting ? () {} : _submit,
            child: Container(
              height: 46,
              width: double.infinity,
              decoration: BoxDecoration(
                color: _accentColor.withOpacity(0.22),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _accentColor.withOpacity(0.85),
                  width: 1.4,
                ),
                boxShadow: [
                  BoxShadow(
                    color: _accentColor.withOpacity(0.35),
                    blurRadius: 14,
                    offset: const Offset(0, 3),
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
                            isEditing ? 'Save Changes' : 'Add Income',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15.0,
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
          // Ample bottom breathing room: button NEVER cut off!
          const SizedBox(height: 22),
        ],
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
        left: 12,
        right: 12,
        top: 10,
        bottom: MediaQuery.of(context).viewInsets.bottom + 12,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          gradient: AppGradients.specularBorder,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.65),
              blurRadius: 40,
              offset: const Offset(0, 16),
            ),
          ],
        ),
        padding: const EdgeInsets.all(1.2),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(29),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
            child: Container(
              color: const Color(0x650D111E),
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}
