import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import '../../domain/models/models.dart';

class VaultRepository {
  static final VaultRepository instance = VaultRepository._();
  VaultRepository._();

  bool _initialized = false;
  File? _dataFile;

  final List<Account> _accounts = [];
  final List<Transaction> _transactions = [];
  final List<Budget> _budgets = [];
  final List<String> _expenseCategories = [];
  final List<String> _incomeCategories = [];
  final Map<String, int> _categoryColors = {};

  List<String> get expenseCategories => List.unmodifiable(_expenseCategories);
  List<String> get incomeCategories => List.unmodifiable(_incomeCategories);
  List<String> get categories => List.unmodifiable(_expenseCategories);

  static const int defaultCategoryColor = 0xFF00F2FE;

  int getCategoryColorValue(String category) {
    return _categoryColors[category.trim()] ?? defaultCategoryColor;
  }

  Future<void> init() async {
    if (_initialized) return;
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      _dataFile = File('${docsDir.path}${Platform.pathSeparator}ledgr_vault.json');

      if (await _dataFile!.exists()) {
        final content = await _dataFile!.readAsString();
        if (content.isNotEmpty) {
          final data = jsonDecode(content) as Map<String, dynamic>;
          _accounts.clear();
          _transactions.clear();
          _budgets.clear();
          _expenseCategories.clear();
          _incomeCategories.clear();
          _categoryColors.clear();

          if (data['accounts'] is List) {
            for (final a in data['accounts']) {
              _accounts.add(Account.fromJson(a as Map<String, dynamic>));
            }
          }
          if (data['transactions'] is List) {
            for (final t in data['transactions']) {
              _transactions.add(Transaction.fromJson(t as Map<String, dynamic>));
            }
          }
          if (data['budgets'] is List) {
            for (final b in data['budgets']) {
              _budgets.add(Budget.fromJson(b as Map<String, dynamic>));
            }
          }
          if (data['expenseCategories'] is List) {
            for (final c in data['expenseCategories']) {
              if (c is String && c.trim().isNotEmpty && !_expenseCategories.contains(c.trim())) {
                _expenseCategories.add(c.trim());
              }
            }
          }
          if (data['incomeCategories'] is List) {
            for (final c in data['incomeCategories']) {
              if (c is String && c.trim().isNotEmpty && !_incomeCategories.contains(c.trim())) {
                _incomeCategories.add(c.trim());
              }
            }
          }
          if (data['categoryColors'] is Map) {
            (data['categoryColors'] as Map).forEach((k, v) {
              if (k is String && v is int) {
                _categoryColors[k] = v;
              }
            });
          }
          // Legacy fallback
          if (_expenseCategories.isEmpty && data['categories'] is List) {
            for (final c in data['categories']) {
              if (c is String && c.trim().isNotEmpty && !_expenseCategories.contains(c.trim())) {
                _expenseCategories.add(c.trim());
              }
            }
          }
        }
      }

      // If empty, seed initial starter data matching original
      if (_accounts.isEmpty) {
        _seedStarterData();
        await _persist();
      } else if (_expenseCategories.isEmpty || _incomeCategories.isEmpty) {
        _seedDefaultCategories();
        await _persist();
      }

      _initialized = true;
    } catch (e) {
      debugPrint('VaultRepository pure Dart init error: $e');
      if (_accounts.isEmpty) {
        _seedStarterData();
      }
      _initialized = true;
    }
  }

  void _seedStarterData() {
    _accounts.addAll([
      const Account(
        id: 'acc_1',
        name: 'Chase Checking',
        accountType: 'BANK',
        balanceCents: 2415000,
        currency: 'USD',
        subtitle: '',
        colorValue: 0xFF00F2FE,
      ),
      const Account(
        id: 'acc_2',
        name: 'Apple Card',
        accountType: 'CREDIT',
        balanceCents: 342050,
        currency: 'USD',
        subtitle: '',
        colorValue: 0xFFA81D37,
      ),
      const Account(
        id: 'acc_3',
        name: 'Fidelity HYSA',
        accountType: 'HIGH_YIELD',
        balanceCents: 1872000,
        currency: 'USD',
        subtitle: '',
        colorValue: 0xFF10B981,
      ),
      const Account(
        id: 'acc_4',
        name: 'Cash Wallet',
        accountType: 'CASH',
        balanceCents: 200000,
        currency: 'USD',
        subtitle: '',
        colorValue: 0xFFFFB800,
      ),
    ]);

    _budgets.addAll([
      const Budget(id: 'b_1', category: 'Housing', limitCents: 185000, spentCents: 0, period: 'MONTHLY'),
      const Budget(id: 'b_2', category: 'Dining', limitCents: 80000, spentCents: 0, period: 'MONTHLY'),
      const Budget(id: 'b_3', category: 'Groceries', limitCents: 60000, spentCents: 0, period: 'MONTHLY'),
      const Budget(id: 'b_4', category: 'Tech', limitCents: 50000, spentCents: 0, period: 'MONTHLY'),
      const Budget(id: 'b_5', category: 'Entertainment', limitCents: 25000, spentCents: 0, period: 'MONTHLY'),
    ]);

    final now = DateTime.now().millisecondsSinceEpoch;
    _transactions.addAll([
      Transaction(
        id: 'tx_1',
        accountId: 'acc_1',
        txType: 'EXPENSE',
        amountCents: 29900,
        category: 'Tech',
        payee: 'Apple Store',
        notes: 'USB-C Studio Cable & MagSafe',
        timestampMs: now - 3600000 * 2,
      ),
      Transaction(
        id: 'tx_2',
        accountId: 'acc_2',
        txType: 'EXPENSE',
        amountCents: 14580,
        category: 'Groceries',
        payee: 'Whole Foods Market',
        notes: 'Weekly organic groceries',
        timestampMs: now - 3600000 * 5,
      ),
      Transaction(
        id: 'tx_3',
        accountId: 'acc_4',
        txType: 'EXPENSE',
        amountCents: 850,
        category: 'Dining',
        payee: 'Blue Bottle Coffee',
        notes: 'Iced latte & croissant',
        timestampMs: now - 3600000 * 8,
      ),
      Transaction(
        id: 'tx_4',
        accountId: 'acc_2',
        txType: 'EXPENSE',
        amountCents: 32540,
        category: 'Dining',
        payee: 'Nobu Downtown',
        notes: 'Dinner with team',
        timestampMs: now - 86400000 * 1,
      ),
      Transaction(
        id: 'tx_5',
        accountId: 'acc_1',
        txType: 'EXPENSE',
        amountCents: 6400,
        category: 'Travel',
        payee: 'Uber',
        notes: 'Airport ride',
        timestampMs: now - 86400000 * 1 - 3600000 * 4,
      ),
      Transaction(
        id: 'tx_6',
        accountId: 'acc_1',
        txType: 'INCOME',
        amountCents: 845000,
        category: 'Salary',
        payee: 'Acme Tech Corp',
        notes: 'Bi-weekly payroll',
        timestampMs: now - 86400000 * 2,
      ),
      Transaction(
        id: 'tx_7',
        accountId: 'acc_1',
        txType: 'TRANSFER',
        amountCents: 100000,
        category: 'Transfer',
        payee: 'Transfer to Fidelity HYSA',
        notes: 'Monthly savings sweep',
        timestampMs: now - 86400000 * 2 - 3600000 * 3,
      ),
      Transaction(
        id: 'tx_8',
        accountId: 'acc_1',
        txType: 'EXPENSE',
        amountCents: 185000,
        category: 'Housing',
        payee: 'Equinox Tower Rent',
        notes: 'Monthly apartment lease',
        timestampMs: now - 86400000 * 3,
      ),
      Transaction(
        id: 'tx_9',
        accountId: 'acc_2',
        txType: 'EXPENSE',
        amountCents: 1299,
        category: 'Entertainment',
        payee: 'Spotify Duo',
        notes: 'Monthly subscription',
        timestampMs: now - 86400000 * 4,
      ),
      Transaction(
        id: 'tx_10',
        accountId: 'acc_1',
        txType: 'EXPENSE',
        amountCents: 9420,
        category: 'Utilities',
        payee: 'ConEdison Electric',
        notes: 'Monthly power bill',
        timestampMs: now - 86400000 * 5,
      ),
      Transaction(
        id: 'tx_11',
        accountId: 'acc_3',
        txType: 'INCOME',
        amountCents: 42500,
        category: 'Freelance',
        payee: 'UI Consulting',
        notes: 'Design review milestone',
        timestampMs: now - 86400000 * 6,
      ),
      Transaction(
        id: 'tx_12',
        accountId: 'acc_2',
        txType: 'EXPENSE',
        amountCents: 18900,
        category: 'Shopping',
        payee: 'Uniqlo',
        notes: 'Fall jacket & basics',
        timestampMs: now - 86400000 * 7,
      ),
      Transaction(
        id: 'tx_13',
        accountId: 'acc_1',
        txType: 'EXPENSE',
        amountCents: 5500,
        category: 'Health',
        payee: 'Equinox Fitness',
        notes: 'Gym recovery pass',
        timestampMs: now - 86400000 * 8,
      ),
      Transaction(
        id: 'tx_14',
        accountId: 'acc_3',
        txType: 'INCOME',
        amountCents: 6840,
        category: 'Dividends',
        payee: 'Vanguard ETF',
        notes: 'Quarterly dividend payout',
        timestampMs: now - 86400000 * 10,
      ),
      Transaction(
        id: 'tx_15',
        accountId: 'acc_4',
        txType: 'EXPENSE',
        amountCents: 4200,
        category: 'Groceries',
        payee: 'Trader Joes',
        notes: 'Snacks & produce',
        timestampMs: now - 86400000 * 11,
      ),
      Transaction(
        id: 'tx_16',
        accountId: 'acc_2',
        txType: 'EXPENSE',
        amountCents: 7800,
        category: 'Tech',
        payee: 'Cloudflare & Domains',
        notes: 'Annual domain renewal',
        timestampMs: now - 86400000 * 12,
      ),
    ]);

    _seedDefaultCategories();
  }

  void _seedDefaultCategories() {
    _expenseCategories.clear();
    _expenseCategories.addAll([
      'Dining',
      'Groceries',
      'Housing',
      'Tech',
      'Travel',
      'Entertainment',
      'Shopping',
      'Health',
      'Utilities',
      'General',
    ]);

    _incomeCategories.clear();
    _incomeCategories.addAll([
      'Salary',
      'Freelance',
      'Investments',
      'Bonus',
      'Rental',
      'Refund',
      'Dividends',
      'General',
    ]);

    _categoryColors.addAll({
      'Dining': 0xFFA18CD1,
      'Groceries': 0xFF00F2FE,
      'Housing': 0xFF10B981,
      'Tech': 0xFF00F2FE,
      'Travel': 0xFFFFB800,
      'Entertainment': 0xFFA18CD1,
      'Shopping': 0xFFA81D37,
      'Health': 0xFF10B981,
      'Utilities': 0xFFFFB800,
      'General': 0xFF00F2FE,
      'Salary': 0xFF10B981,
      'Freelance': 0xFF00F2FE,
      'Investments': 0xFFA18CD1,
      'Bonus': 0xFFFFB800,
      'Rental': 0xFF10B981,
      'Refund': 0xFFA81D37,
      'Dividends': 0xFFA18CD1,
    });
  }

  Future<bool> addCategory(String name) => addExpenseCategory(name);

  Future<bool> addExpenseCategory(String name, {int? colorValue}) async {
    final clean = name.trim();
    if (clean.isEmpty) return false;
    final formatted = clean[0].toUpperCase() + clean.substring(1);
    if (_expenseCategories.contains(formatted)) return true;
    if (_expenseCategories.length >= 20) return false; // Capped at 20
    _expenseCategories.add(formatted);
    _categoryColors[formatted] = colorValue ?? defaultCategoryColor;
    await _persist();
    return true;
  }

  Future<bool> addIncomeCategory(String name, {int? colorValue}) async {
    final clean = name.trim();
    if (clean.isEmpty) return false;
    final formatted = clean[0].toUpperCase() + clean.substring(1);
    if (_incomeCategories.contains(formatted)) return true;
    if (_incomeCategories.length >= 20) return false; // Capped at 20
    _incomeCategories.add(formatted);
    _categoryColors[formatted] = colorValue ?? defaultCategoryColor;
    await _persist();
    return true;
  }

  Future<bool> editExpenseCategory(int index, String newName, {int? colorValue}) async {
    final clean = newName.trim();
    if (clean.isEmpty || index < 0 || index >= _expenseCategories.length) return false;
    final oldName = _expenseCategories[index];
    final formatted = clean[0].toUpperCase() + clean.substring(1);
    _expenseCategories[index] = formatted;
    final prevColor = _categoryColors.remove(oldName) ?? defaultCategoryColor;
    _categoryColors[formatted] = colorValue ?? prevColor;
    await _persist();
    return true;
  }

  Future<bool> deleteExpenseCategory(int index) async {
    if (_expenseCategories.length <= 1 || index < 0 || index >= _expenseCategories.length) {
      return false;
    }
    final removed = _expenseCategories.removeAt(index);
    _categoryColors.remove(removed);
    await _persist();
    return true;
  }

  Future<void> reorderExpenseCategories(int oldIndex, int newIndex) async {
    if (oldIndex < 0 || oldIndex >= _expenseCategories.length) return;
    if (newIndex > oldIndex) newIndex -= 1;
    if (newIndex < 0 || newIndex >= _expenseCategories.length) return;
    final item = _expenseCategories.removeAt(oldIndex);
    _expenseCategories.insert(newIndex, item);
    await _persist();
  }

  Future<bool> editIncomeCategory(int index, String newName, {int? colorValue}) async {
    final clean = newName.trim();
    if (clean.isEmpty || index < 0 || index >= _incomeCategories.length) return false;
    final oldName = _incomeCategories[index];
    final formatted = clean[0].toUpperCase() + clean.substring(1);
    _incomeCategories[index] = formatted;
    final prevColor = _categoryColors.remove(oldName) ?? defaultCategoryColor;
    _categoryColors[formatted] = colorValue ?? prevColor;
    await _persist();
    return true;
  }

  Future<bool> deleteIncomeCategory(int index) async {
    if (_incomeCategories.length <= 1 || index < 0 || index >= _incomeCategories.length) {
      return false;
    }
    final removed = _incomeCategories.removeAt(index);
    _categoryColors.remove(removed);
    await _persist();
    return true;
  }

  Future<void> reorderIncomeCategories(int oldIndex, int newIndex) async {
    if (oldIndex < 0 || oldIndex >= _incomeCategories.length) return;
    if (newIndex > oldIndex) newIndex -= 1;
    if (newIndex < 0 || newIndex >= _incomeCategories.length) return;
    final item = _incomeCategories.removeAt(oldIndex);
    _incomeCategories.insert(newIndex, item);
    await _persist();
  }

  Future<void> _persist() async {
    try {
      if (_dataFile != null) {
        final data = {
          'accounts': _accounts.map((a) => a.toJson()).toList(),
          'transactions': _transactions.map((t) => t.toJson()).toList(),
          'budgets': _budgets.map((b) => b.toJson()).toList(),
          'expenseCategories': _expenseCategories,
          'incomeCategories': _incomeCategories,
          'categoryColors': _categoryColors,
        };
        await _dataFile!.writeAsString(jsonEncode(data), flush: true);
      }
    } catch (e) {
      debugPrint('VaultRepository persist error: $e');
    }
  }

  Future<FinancialSummary?> fetchSummary() async {
    if (!_initialized) await init();

    // 1. Preserve user-defined account order
    final sortedAccounts = List<Account>.from(_accounts);

    // 2. Sort transactions by timestamp desc
    final sortedTxs = List<Transaction>.from(_transactions)
      ..sort((a, b) => b.timestampMs.compareTo(a.timestampMs));

    // 3. Compute live spent per budget category
    final liveBudgets = _budgets.map((b) {
      final spent = _transactions
          .where((t) => t.txType == 'EXPENSE' && t.category == b.category)
          .fold<int>(0, (sum, t) => sum + t.amountCents);
      return Budget(
        id: b.id,
        category: b.category,
        limitCents: b.limitCents,
        spentCents: spent,
        period: b.period,
      );
    }).toList();

    // 4. Aggregate totals
    final totalNetBalance = _accounts.fold<int>(0, (sum, a) => sum + a.balanceCents);
    final monthlyIncome = _transactions
        .where((t) => t.txType == 'INCOME')
        .fold<int>(0, (sum, t) => sum + t.amountCents);
    final monthlyExpenses = _transactions
        .where((t) => t.txType == 'EXPENSE')
        .fold<int>(0, (sum, t) => sum + t.amountCents);

    final savingsRate = monthlyIncome > 0
        ? (((monthlyIncome - monthlyExpenses) / monthlyIncome) * 100).clamp(0, 100).toInt()
        : 0;

    // 5. Category breakdown
    final Map<String, int> catTotals = {};
    for (final tx in _transactions.where((t) => t.txType == 'EXPENSE')) {
      catTotals[tx.category] = (catTotals[tx.category] ?? 0) + tx.amountCents;
    }

    final breakdown = catTotals.entries.map((entry) {
      final pct = monthlyExpenses > 0 ? (entry.value / monthlyExpenses) * 100 : 0.0;
      return CategoryBreakdown(
        category: entry.key,
        totalCents: entry.value,
        percentage: pct,
      );
    }).toList()
      ..sort((a, b) => b.totalCents.compareTo(a.totalCents));

    // 6. Monthly cashflow
    final cashflow = [
      MonthlyCashflow(monthName: 'Jun', incomeCents: 750000, expenseCents: 310000),
      MonthlyCashflow(monthName: 'Jul', incomeCents: 780000, expenseCents: 295000),
      MonthlyCashflow(monthName: 'Aug', incomeCents: 820000, expenseCents: 340000),
      MonthlyCashflow(monthName: 'Sep', incomeCents: 810000, expenseCents: 315000),
      MonthlyCashflow(monthName: 'Oct', incomeCents: 845000, expenseCents: 335000),
      MonthlyCashflow(monthName: 'Nov', incomeCents: monthlyIncome, expenseCents: monthlyExpenses),
    ];

    return FinancialSummary(
      totalNetBalanceCents: totalNetBalance,
      monthlyIncomeCents: monthlyIncome,
      monthlyExpensesCents: monthlyExpenses,
      savingsRatePct: savingsRate,
      accounts: sortedAccounts,
      recentTransactions: sortedTxs,
      budgets: liveBudgets,
      analytics: AnalyticsSummary(
        totalExpensesCents: monthlyExpenses,
        totalIncomeCents: monthlyIncome,
        categoryBreakdown: breakdown,
        monthlyCashflow: cashflow,
      ),
    );
  }

  Future<bool> insertTransaction({
    required String accountId,
    required String txType,
    required int amountCents,
    required String category,
    required String payee,
    required String notes,
    int? timestampMs,
  }) async {
    final newTx = Transaction(
      id: 'tx_${DateTime.now().millisecondsSinceEpoch}',
      accountId: accountId,
      txType: txType,
      amountCents: amountCents,
      category: category,
      payee: payee,
      notes: notes,
      timestampMs: timestampMs ?? DateTime.now().millisecondsSinceEpoch,
    );
    _transactions.insert(0, newTx);

    // Update account balance
    final accIndex = _accounts.indexWhere((a) => a.id == accountId);
    if (accIndex != -1) {
      final acc = _accounts[accIndex];
      final newBalance = txType == 'INCOME'
          ? acc.balanceCents + amountCents
          : acc.balanceCents - amountCents;
      _accounts[accIndex] = Account(
        id: acc.id,
        name: acc.name,
        accountType: acc.accountType,
        balanceCents: newBalance,
        currency: acc.currency,
        subtitle: acc.subtitle,
        colorValue: acc.colorValue,
      );
    }

    await _persist();
    return true;
  }

  Future<bool> createTransfer({
    required String fromAccountId,
    required String toAccountId,
    required int amountCents,
    required String notes,
    int? timestampMs,
  }) async {
    final now = timestampMs ?? DateTime.now().millisecondsSinceEpoch;
    final toAcc = _accounts.firstWhere((a) => a.id == toAccountId, orElse: () => _accounts.first);

    final newTx = Transaction(
      id: 'tx_${DateTime.now().millisecondsSinceEpoch}',
      accountId: fromAccountId,
      txType: 'TRANSFER',
      amountCents: amountCents,
      category: 'Transfer',
      payee: 'Transfer to ${toAcc.name}',
      notes: notes,
      timestampMs: now,
    );
    _transactions.insert(0, newTx);

    // Debit fromAccount
    final fromIdx = _accounts.indexWhere((a) => a.id == fromAccountId);
    if (fromIdx != -1) {
      final acc = _accounts[fromIdx];
      _accounts[fromIdx] = Account(
        id: acc.id,
        name: acc.name,
        accountType: acc.accountType,
        balanceCents: acc.balanceCents - amountCents,
        currency: acc.currency,
        subtitle: acc.subtitle,
        colorValue: acc.colorValue,
      );
    }

    // Credit toAccount
    final toIdx = _accounts.indexWhere((a) => a.id == toAccountId);
    if (toIdx != -1) {
      final acc = _accounts[toIdx];
      _accounts[toIdx] = Account(
        id: acc.id,
        name: acc.name,
        accountType: acc.accountType,
        balanceCents: acc.balanceCents + amountCents,
        currency: acc.currency,
        subtitle: acc.subtitle,
        colorValue: acc.colorValue,
      );
    }

    await _persist();
    return true;
  }

  Future<bool> updateTransaction({
    required String id,
    required String accountId,
    required String txType,
    required int amountCents,
    required String category,
    required String payee,
    required String notes,
    int? timestampMs,
  }) async {
    final idx = _transactions.indexWhere((t) => t.id == id);
    if (idx != -1) {
      final oldTx = _transactions[idx];
      // 1. Revert old transaction effect on old account
      final oldAccIdx = _accounts.indexWhere((a) => a.id == oldTx.accountId);
      if (oldAccIdx != -1) {
        final acc = _accounts[oldAccIdx];
        final revertedBalance = oldTx.txType == 'INCOME'
            ? acc.balanceCents - oldTx.amountCents
            : acc.balanceCents + oldTx.amountCents;
        _accounts[oldAccIdx] = Account(
          id: acc.id,
          name: acc.name,
          accountType: acc.accountType,
          balanceCents: revertedBalance,
          currency: acc.currency,
          subtitle: acc.subtitle,
          colorValue: acc.colorValue,
        );
      }

      // 2. Apply new transaction effect on new account
      final newAccIdx = _accounts.indexWhere((a) => a.id == accountId);
      if (newAccIdx != -1) {
        final acc = _accounts[newAccIdx];
        final newBalance = txType == 'INCOME'
            ? acc.balanceCents + amountCents
            : acc.balanceCents - amountCents;
        _accounts[newAccIdx] = Account(
          id: acc.id,
          name: acc.name,
          accountType: acc.accountType,
          balanceCents: newBalance,
          currency: acc.currency,
          subtitle: acc.subtitle,
          colorValue: acc.colorValue,
        );
      }

      // 3. Update transaction record
      _transactions[idx] = Transaction(
        id: id,
        accountId: accountId,
        txType: txType,
        amountCents: amountCents,
        category: category,
        payee: payee,
        notes: notes,
        timestampMs: timestampMs ?? oldTx.timestampMs,
      );

      await _persist();
      return true;
    }
    return false;
  }

  Future<bool> removeTransaction(String id) async {
    final idx = _transactions.indexWhere((t) => t.id == id);
    if (idx != -1) {
      final tx = _transactions.removeAt(idx);
      // Revert account balance
      final accIndex = _accounts.indexWhere((a) => a.id == tx.accountId);
      if (accIndex != -1) {
        final acc = _accounts[accIndex];
        final newBalance = tx.txType == 'INCOME'
            ? acc.balanceCents - tx.amountCents
            : acc.balanceCents + tx.amountCents;
        _accounts[accIndex] = Account(
          id: acc.id,
          name: acc.name,
          accountType: acc.accountType,
          balanceCents: newBalance,
          currency: acc.currency,
          subtitle: acc.subtitle,
          colorValue: acc.colorValue,
        );
      }
      await _persist();
      return true;
    }
    return false;
  }

  Future<bool> insertAccount({
    required String name,
    required String accountType,
    required int balanceCents,
    required String currency,
    required String subtitle,
    required int colorValue,
  }) async {
    if (_accounts.length >= 20) return false; // Capped at 20 accounts!
    final newAcc = Account(
      id: 'acc_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      accountType: accountType,
      balanceCents: balanceCents,
      currency: currency,
      subtitle: subtitle,
      colorValue: colorValue,
    );
    _accounts.add(newAcc);
    await _persist();
    return true;
  }

  Future<bool> updateAccount({
    required String id,
    required String name,
    required String accountType,
    required int balanceCents,
    required int colorValue,
  }) async {
    final idx = _accounts.indexWhere((a) => a.id == id);
    if (idx != -1) {
      final existing = _accounts[idx];
      _accounts[idx] = Account(
        id: id,
        name: name,
        accountType: accountType,
        balanceCents: balanceCents,
        currency: existing.currency,
        subtitle: existing.subtitle,
        colorValue: colorValue,
      );
      await _persist();
      return true;
    }
    return false;
  }

  Future<void> reorderAccounts(int oldIndex, int newIndex) async {
    if (oldIndex < 0 || oldIndex >= _accounts.length) return;
    if (newIndex > oldIndex) newIndex -= 1;
    if (newIndex < 0 || newIndex >= _accounts.length) return;
    final item = _accounts.removeAt(oldIndex);
    _accounts.insert(newIndex, item);
    await _persist();
  }

  Future<bool> removeAccount(String id) async {
    _accounts.removeWhere((a) => a.id == id);
    // Retain all transactions associated with this account, marking their account as 'archived'
    for (int i = 0; i < _transactions.length; i++) {
      if (_transactions[i].accountId == id) {
        final t = _transactions[i];
        _transactions[i] = Transaction(
          id: t.id,
          accountId: 'archived',
          txType: t.txType,
          amountCents: t.amountCents,
          category: t.category,
          payee: t.payee,
          notes: t.notes,
          timestampMs: t.timestampMs,
        );
      }
    }
    await _persist();
    return true;
  }

  Future<bool> saveBudget({
    required String category,
    required int limitCents,
    String period = 'MONTHLY',
  }) async {
    final idx = _budgets.indexWhere((b) => b.category == category);
    if (idx != -1) {
      final existing = _budgets[idx];
      _budgets[idx] = Budget(
        id: existing.id,
        category: category,
        limitCents: limitCents,
        spentCents: existing.spentCents,
        period: period,
      );
    } else {
      _budgets.add(Budget(
        id: 'b_${DateTime.now().millisecondsSinceEpoch}',
        category: category,
        limitCents: limitCents,
        spentCents: 0,
        period: period,
      ));
    }
    await _persist();
    return true;
  }

  Future<bool> deleteBudget(String id) async => removeBudget(id);

  Future<bool> removeBudget(String id) async {
    _budgets.removeWhere((b) => b.id == id);
    await _persist();
    return true;
  }
}
