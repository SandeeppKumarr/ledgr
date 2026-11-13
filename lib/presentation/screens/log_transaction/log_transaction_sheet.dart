import '../../../../domain/models/models.dart';
import 'dart:ui';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../state/vault_state.dart';
import 'widgets/category_picker.dart';
import 'widgets/numeric_keypad.dart';
import 'widgets/transaction_type_selector.dart';

class LogTransactionSheet extends StatefulWidget {
  final VaultState vaultState;
  final String initialType;
  final Transaction? transaction;

  const LogTransactionSheet({
    super.key,
    required this.vaultState,
    this.initialType = 'EXPENSE',
    this.transaction,
  });

  @override
  State<LogTransactionSheet> createState() => _LogTransactionSheetState();
}

class _LogTransactionSheetState extends State<LogTransactionSheet> {
  late String _txType;
  String _amountString = '0.00';
  String _selectedCategory = 'Dining';
  String _selectedAccountId = '';
  final TextEditingController _payeeController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.transaction != null) {
      final tx = widget.transaction!;
      _txType = tx.txType;
      _amountString = (tx.amountCents / 100.0).toStringAsFixed(2);
      _selectedCategory = tx.category;
      _selectedAccountId = tx.accountId;
      _payeeController.text = tx.payee;
      _notesController.text = tx.notes;
    } else {
      _txType = widget.initialType;
      final accounts = widget.vaultState.summary?.accounts ?? [];
      if (accounts.isNotEmpty) {
        _selectedAccountId = accounts.first.id;
      }
    }
  }

  void _onKeypadTap(String key) {
    setState(() {
      if (key == 'C') {
        _amountString = '0.00';
        return;
      }
      if (key == '⌫') {
        if (_amountString.length > 1) {
          _amountString = _amountString.substring(0, _amountString.length - 1);
        } else {
          _amountString = '0';
        }
        return;
      }
      if (_amountString == '0.00' || _amountString == '0') {
        _amountString = key;
      } else {
        if (key == '.' && _amountString.contains('.')) return;
        _amountString += key;
      }
    });
  }

  Future<void> _submitTransaction() async {
    final parsedAmount = double.tryParse(_amountString) ?? 0.0;
    if (parsedAmount <= 0) return;

    final amountCents = (parsedAmount * 100).round();
    final payee = _payeeController.text.trim().isEmpty
        ? _selectedCategory
        : _payeeController.text.trim();

    final bool success;
    if (widget.transaction != null) {
      success = await widget.vaultState.editTransaction(
        id: widget.transaction!.id,
        accountId: _selectedAccountId,
        txType: _txType,
        amountCents: amountCents,
        category: _selectedCategory,
        payee: payee,
        notes: _notesController.text.trim(),
      );
    } else {
      success = await widget.vaultState.createTransaction(
        accountId: _selectedAccountId,
        txType: _txType,
        amountCents: amountCents,
        category: _selectedCategory,
        payee: payee,
        notes: _notesController.text.trim(),
      );
    }

    if (mounted && success) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final accounts = widget.vaultState.summary?.accounts ?? [];

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xF5131622),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        border: Border(
          top: BorderSide(color: Colors.white.withOpacity(0.18), width: 1.2),
        ),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              left: 20,
              right: 20,
              top: 14,
            ),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 42,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.25),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    widget.transaction != null ? 'Edit Transaction' : 'New Transaction',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Segmented Type Selector
                  TransactionTypeSelector(
                    selectedType: _txType,
                    onTypeChanged: (type) => setState(() => _txType = type),
                  ),
                  const SizedBox(height: 18),

                  // Live Amount Display
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      '\$$_amountString',
                      style: TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1.0,
                        color: _txType == 'INCOME'
                            ? AppColors.emerald
                            : _txType == 'EXPENSE'
                                ? AppColors.coral
                                : AppColors.cyan,
                      ),
                    ),
                  ),

                  // Category Selector Chips
                  CategoryPicker(
                    selectedCategory: _selectedCategory,
                    onSelected: (cat) => setState(() => _selectedCategory = cat),
                  ),
                  const SizedBox(height: 16),

                  // Account Selector
                  if (accounts.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.04),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white.withOpacity(0.08)),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedAccountId.isNotEmpty ? _selectedAccountId : accounts.first.id,
                          dropdownColor: AppColors.surfaceElevated,
                          isExpanded: true,
                          icon: const Icon(Icons.arrow_drop_down_rounded, color: AppColors.cyan),
                          items: accounts.map((acc) {
                            return DropdownMenuItem<String>(
                              value: acc.id,
                              child: Text(
                                '${acc.name} (${acc.subtitle})',
                                style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                              ),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) setState(() => _selectedAccountId = val);
                          },
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),

                  // Payee Field
                  TextField(
                    controller: _payeeController,
                    style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.white.withOpacity(0.04),
                      hintText: 'Payee or Merchant (e.g. Trader Joe\'s)',
                      hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: Colors.white.withOpacity(0.08)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Numeric Keypad
                  NumericKeypad(onKeyTap: _onKeypadTap),
                  const SizedBox(height: 18),

                  // Submit Button
                  GestureDetector(
                    onTap: _submitTransaction,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        gradient: AppGradients.cyanGlow,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.cyan.withOpacity(0.35),
                            blurRadius: 16,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          widget.transaction != null ? 'Update Transaction' : 'Save Transaction',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF080C14),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
