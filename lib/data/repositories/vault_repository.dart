import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import '../../domain/models/models.dart';

class VaultRepository {
  VaultRepository._internal();
  VaultRepository.forTesting(this._storageDirOverride);

  static final VaultRepository instance = VaultRepository._internal();

  Directory? _storageDirOverride;
  File? _dataFile;
  bool _initialized = false;

  // Revision-tracked caches so repeated reads and tab switches do zero redundant work.
  int _dataRevision = 0;
  Future<void> _persistChain = Future<void>.value();
  final ValueNotifier<bool> saveFailed = ValueNotifier<bool>(false);
  FinancialSummary? _cachedSummary;
  int _cachedSummaryRevision = -1;
  String? _cachedSummaryPeriod;
  int _cachedSummaryDayKey = -1;
  final Map<String, AnalyticsSummary> _analyticsCache = {};
  int _analyticsCacheRevision = -1;
  int _analyticsCacheDayKey = -1;

  void _invalidateCaches() {
    _dataRevision++;
    _cachedSummary = null;
    _cachedSummaryRevision = -1;
    _cachedSummaryPeriod = null;
    _analyticsCache.clear();
    _analyticsCacheRevision = -1;
  }

  static int _dayKey(DateTime dt) => dt.year * 10000 + dt.month * 100 + dt.day;

  final List<Account> _accounts = [];
  final List<Transaction> _transactions = [];
  final List<Budget> _budgets = [];
  final List<String> _expenseCategories = [];
  final List<String> _incomeCategories = [];
  final Map<String, int> _categoryColors = {};

  // Offline user profile & app preferences (persisted inside ledgr_vault.json)
  String _displayName = 'Ledgr Vault';
  int _avatarIndex = 0;
  bool _defaultHiddenMode = true;
  bool _showCents = true;
  bool _hapticsEnabled = true;
  bool _isLightMode = false;
  String _currencyCode = 'USD';

  String get displayName => _displayName;
  int get avatarIndex => _avatarIndex;
  bool get defaultHiddenMode => _defaultHiddenMode;
  bool get showCents => _showCents;
  bool get hapticsEnabled => _hapticsEnabled;
  bool get isLightMode => _isLightMode;
  String get currencyCode => _currencyCode;

  List<String> get expenseCategories => List.unmodifiable(_expenseCategories);
  List<String> get incomeCategories => List.unmodifiable(_incomeCategories);
  List<String> get categories => List.unmodifiable(_expenseCategories);

  static const int defaultCategoryColor = 0xFF00F2FE;

  int getCategoryColorValue(String category) {
    return _categoryColors[category.trim()] ?? defaultCategoryColor;
  }

  static String stripLeadingEmoji(String text) {
    final trimmed = text.trimLeft();
    if (trimmed.isEmpty) return '';
    final cp = trimmed.runes.first;
    final isEmoji = (cp >= 0x1F300 && cp <= 0x1FAFF) ||
        (cp >= 0x2600 && cp <= 0x27BF) ||
        (cp >= 0x2300 && cp <= 0x23FF);
    if (!isEmoji) return trimmed.trim();
    final runes = trimmed.runes.toList();
    int end = 1;
    while (end < runes.length) {
      final next = runes[end];
      if (next == 0xFE0F ||
          next == 0xFE0E ||
          next == 0x200D ||
          (next >= 0x1F3FB && next <= 0x1F3FF)) {
        end++;
        if (next == 0x200D && end < runes.length) end++;
      } else {
        break;
      }
    }
    final rest = trimmed.substring(String.fromCharCodes(runes.sublist(0, end)).length).trim();
    return rest.isNotEmpty ? rest : trimmed;
  }

  Future<void> init({Directory? directoryOverride}) async {
    if (directoryOverride != null) {
      _storageDirOverride = directoryOverride;
    }
    if (_initialized) return;

    try {
      final docsDir = _storageDirOverride ?? await getApplicationDocumentsDirectory();
      _dataFile = File('${docsDir.path}${Platform.pathSeparator}ledgr_vault.json');

      bool needsReseed = true;
      if (await _dataFile!.exists()) {
        final content = await _dataFile!.readAsString();
        if (content.isNotEmpty) {
          final data = jsonDecode(content) as Map<String, dynamic>;
          if (data['coreV2'] == true) {
            needsReseed = false;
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
            if (data['preferences'] is Map) {
              final prefs = data['preferences'] as Map;
              if (prefs['displayName'] is String && (prefs['displayName'] as String).trim().isNotEmpty) {
                _displayName = (prefs['displayName'] as String).trim();
              }
              if (prefs['avatarIndex'] is int) {
                _avatarIndex = (prefs['avatarIndex'] as int).clamp(0, 9);
              }
              if (prefs['defaultHiddenMode'] is bool) {
                _defaultHiddenMode = prefs['defaultHiddenMode'] as bool;
              }
              if (prefs['showCents'] is bool) {
                _showCents = prefs['showCents'] as bool;
              }
              if (prefs['hapticsEnabled'] is bool) {
                _hapticsEnabled = prefs['hapticsEnabled'] as bool;
              }
              if (prefs['isLightMode'] is bool) {
                _isLightMode = prefs['isLightMode'] as bool;
              }
              if (prefs['currencyCode'] is String && (prefs['currencyCode'] as String).isNotEmpty) {
                _currencyCode = prefs['currencyCode'] as String;
              }
            }
          } else {
            // Delete old pre-Phase-1 dummy vault file and reseed cleanly
            await _dataFile!.delete();
          }
        }
      }

      if (needsReseed || _accounts.isEmpty) {
        _accounts.clear();
        _transactions.clear();
        _budgets.clear();
        _expenseCategories.clear();
        _incomeCategories.clear();
        _categoryColors.clear();
        _seedStarterData();
        await _persist();
      } else if (_expenseCategories.isEmpty || _incomeCategories.isEmpty) {
        _seedDefaultCategories();
        await _persist();
      }

      _initialized = true;
    } catch (e) {
      debugPrint('VaultRepository init error: $e');
      // Never silently overwrite an unreadable vault file with demo data.
      // Let VaultState display a safe error/retry screen instead.
      if (_dataFile != null && await _dataFile!.exists()) {
        rethrow;
      }
      if (_accounts.isEmpty) {
        _seedStarterData();
      }
      _initialized = true;
    }
  }

  void _seedStarterData() {
    final now = DateTime.now();
    final nowMs = now.millisecondsSinceEpoch;

    int daysAgo(int d, {int hour = 14}) => DateTime(
          now.year,
          now.month,
          now.day - d,
          hour,
          20,
        ).millisecondsSinceEpoch;

    int monthsAgo(int m, int day, {int hour = 12}) => DateTime(
          now.year,
          now.month - m,
          day,
          hour,
          15,
        ).millisecondsSinceEpoch;

    _accounts.addAll([
      const Account(
        id: 'acc_1',
        name: 'Chase Checking',
        accountType: 'BANK',
        openingBalanceCents: 1800000,
        currency: 'USD',
        colorValue: 0xFF00F2FE,
        sortOrder: 0,
      ),
      const Account(
        id: 'acc_2',
        name: 'Fidelity HYSA',
        accountType: 'HIGH_YIELD',
        openingBalanceCents: 1500000,
        currency: 'USD',
        colorValue: 0xFF10B981,
        sortOrder: 1,
      ),
      const Account(
        id: 'acc_3',
        name: 'Apple Card',
        accountType: 'CREDIT',
        openingBalanceCents: -250000,
        currency: 'USD',
        colorValue: 0xFFA81D37,
        sortOrder: 2,
      ),
      const Account(
        id: 'acc_4',
        name: 'Vanguard Brokerage',
        accountType: 'INVESTMENT',
        openingBalanceCents: 1200000,
        currency: 'USD',
        colorValue: 0xFFA18CD1,
        sortOrder: 3,
      ),
      const Account(
        id: 'acc_5',
        name: 'Cash Wallet',
        accountType: 'CASH',
        openingBalanceCents: 200000,
        currency: 'USD',
        colorValue: 0xFFFFB800,
        sortOrder: 4,
      ),
      Account(
        id: 'acc_6',
        name: 'Old Wells Fargo',
        accountType: 'BANK',
        openingBalanceCents: 50000,
        currency: 'USD',
        colorValue: 0xFF38BDF8,
        sortOrder: 5,
        isArchived: true,
        archivedAtMs: nowMs - 86400000 * 30,
      ),
    ]);

    _budgets.addAll([
      const Budget(id: 'b_1', category: 'Housing', limitCents: 200000, spentCents: 0, period: 'MONTHLY'),
      const Budget(id: 'b_2', category: 'Dining', limitCents: 60000, spentCents: 0, period: 'MONTHLY'),
      const Budget(id: 'b_3', category: 'Groceries', limitCents: 55000, spentCents: 0, period: 'MONTHLY'),
      const Budget(id: 'b_4', category: 'Tech', limitCents: 45000, spentCents: 0, period: 'MONTHLY'),
      const Budget(id: 'b_5', category: 'Entertainment', limitCents: 20000, spentCents: 0, period: 'MONTHLY'),
    ]);

    _transactions.addAll([
      // Current month & today
      Transaction(
        id: 'tx_1',
        accountId: 'acc_3',
        txType: 'EXPENSE',
        amountCents: 29900,
        category: 'Tech',
        payee: 'Apple Store',
        notes: 'USB-C Studio Cable & MagSafe',
        timestampMs: nowMs - 3600000 * 2,
      ),
      Transaction(
        id: 'tx_2',
        accountId: 'acc_3',
        txType: 'EXPENSE',
        amountCents: 14580,
        category: 'Groceries',
        payee: 'Whole Foods Market',
        notes: 'Weekly organic groceries',
        timestampMs: nowMs - 3600000 * 5,
      ),
      Transaction(
        id: 'tx_3',
        accountId: 'acc_5',
        txType: 'EXPENSE',
        amountCents: 850,
        category: 'Dining',
        payee: 'Blue Bottle Coffee',
        notes: 'Iced latte & croissant',
        timestampMs: daysAgo(1, hour: 9),
      ),
      Transaction(
        id: 'tx_4',
        accountId: 'acc_3',
        txType: 'EXPENSE',
        amountCents: 32540,
        category: 'Dining',
        payee: 'Nobu Downtown',
        notes: 'Dinner with team',
        timestampMs: daysAgo(1, hour: 20),
      ),
      Transaction(
        id: 'tx_5',
        accountId: 'acc_1',
        txType: 'INCOME',
        amountCents: 845000,
        category: 'Salary',
        payee: 'Acme Tech Corp',
        notes: 'Monthly payroll',
        timestampMs: daysAgo(2, hour: 10),
      ),
      // Transfer: Checking -> Savings
      Transaction(
        id: 'tx_6',
        accountId: 'acc_1',
        toAccountId: 'acc_2',
        txType: 'TRANSFER',
        amountCents: 150000,
        category: 'Transfer',
        payee: '',
        notes: 'Monthly savings sweep',
        timestampMs: daysAgo(2, hour: 16),
      ),
      // Card Payment: Checking -> Apple Card (moves negative credit balance toward 0)
      Transaction(
        id: 'tx_7',
        accountId: 'acc_1',
        toAccountId: 'acc_3',
        txType: 'TRANSFER',
        amountCents: 80000,
        category: 'Transfer',
        payee: '',
        notes: 'Apple Card statement payment',
        timestampMs: daysAgo(3, hour: 11),
      ),
      Transaction(
        id: 'tx_8',
        accountId: 'acc_1',
        txType: 'EXPENSE',
        amountCents: 185000,
        category: 'Housing',
        payee: 'Equinox Tower Rent',
        notes: 'Monthly apartment lease',
        timestampMs: daysAgo(4, hour: 9),
      ),
      // Past 5 months for real multi-month analytics
      Transaction(
        id: 'tx_9',
        accountId: 'acc_1',
        txType: 'INCOME',
        amountCents: 820000,
        category: 'Salary',
        payee: 'Acme Tech Corp',
        notes: 'Payroll',
        timestampMs: monthsAgo(1, 5),
      ),
      Transaction(
        id: 'tx_10',
        accountId: 'acc_1',
        txType: 'EXPENSE',
        amountCents: 185000,
        category: 'Housing',
        payee: 'Equinox Tower Rent',
        notes: 'Rent',
        timestampMs: monthsAgo(1, 2),
      ),
      Transaction(
        id: 'tx_11',
        accountId: 'acc_3',
        txType: 'EXPENSE',
        amountCents: 41200,
        category: 'Groceries',
        payee: 'Trader Joes',
        notes: 'Monthly groceries',
        timestampMs: monthsAgo(1, 14),
      ),
      Transaction(
        id: 'tx_12',
        accountId: 'acc_1',
        txType: 'INCOME',
        amountCents: 820000,
        category: 'Salary',
        payee: 'Acme Tech Corp',
        notes: 'Payroll',
        timestampMs: monthsAgo(2, 5),
      ),
      Transaction(
        id: 'tx_13',
        accountId: 'acc_1',
        txType: 'EXPENSE',
        amountCents: 245000,
        category: 'Travel',
        payee: 'Delta Airlines',
        notes: 'Weekend trip',
        timestampMs: monthsAgo(2, 18),
      ),
      Transaction(
        id: 'tx_14',
        accountId: 'acc_1',
        txType: 'INCOME',
        amountCents: 790000,
        category: 'Salary',
        payee: 'Acme Tech Corp',
        notes: 'Payroll',
        timestampMs: monthsAgo(3, 5),
      ),
      Transaction(
        id: 'tx_15',
        accountId: 'acc_1',
        txType: 'EXPENSE',
        amountCents: 198000,
        category: 'Housing',
        payee: 'Equinox Tower Rent',
        notes: 'Rent & utilities',
        timestampMs: monthsAgo(3, 3),
      ),
      Transaction(
        id: 'tx_16',
        accountId: 'acc_4',
        txType: 'INCOME',
        amountCents: 68400,
        category: 'Dividends',
        payee: 'Vanguard ETF',
        notes: 'Quarterly dividend payout',
        timestampMs: monthsAgo(4, 15),
      ),
      Transaction(
        id: 'tx_17',
        accountId: 'acc_6', // Archived account history!
        txType: 'EXPENSE',
        amountCents: 12400,
        category: 'Shopping',
        payee: 'Uniqlo',
        notes: 'Paid before closing Wells Fargo',
        timestampMs: monthsAgo(4, 20),
      ),
      Transaction(
        id: 'tx_18',
        accountId: 'acc_1',
        txType: 'INCOME',
        amountCents: 780000,
        category: 'Salary',
        payee: 'Acme Tech Corp',
        notes: 'Payroll',
        timestampMs: monthsAgo(5, 5),
      ),
      Transaction(
        id: 'tx_19',
        accountId: 'acc_2',
        txType: 'EXPENSE',
        amountCents: 185000,
        category: 'Housing',
        payee: 'Equinox Tower Rent',
        notes: 'Rent',
        timestampMs: monthsAgo(5, 2),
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
    if (_expenseCategories.length >= 20) return false;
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
    if (_incomeCategories.length >= 20) return false;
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

  Future<void> retrySave() => _persist();

  Future<void> _persist() async {
    _invalidateCaches();
    final file = _dataFile;
    if (file == null) return;

    // Snapshot payload immediately so subsequent mutations never race with encoding.
    final payload = jsonEncode({
      'coreV2': true,
      'accounts': _accounts.map((a) => a.toJson()).toList(),
      'transactions': _transactions.map((t) => t.toJson()).toList(),
      'budgets': _budgets.map((b) => b.toJson()).toList(),
      'expenseCategories': _expenseCategories,
      'incomeCategories': _incomeCategories,
      'categoryColors': _categoryColors,
      'preferences': {
        'displayName': _displayName,
        'avatarIndex': _avatarIndex,
        'defaultHiddenMode': _defaultHiddenMode,
        'showCents': _showCents,
        'hapticsEnabled': _hapticsEnabled,
        'isLightMode': _isLightMode,
        'currencyCode': _currencyCode,
      },
    });

    // Serialize atomic write (.tmp -> rename) so rapid edits never corrupt the vault file.
    _persistChain = _persistChain.then((_) async {
      try {
        final tmpFile = File('${file.path}.tmp');
        await tmpFile.writeAsString(payload, flush: true);
        await tmpFile.rename(file.path);
        saveFailed.value = false;
      } catch (e) {
        saveFailed.value = true;
        debugPrint('VaultRepository persist error: $e');
      }
    });
    await _persistChain;
  }

  /// Single-pass derived balances: openingBalanceCents + sum of transaction effects.
  Map<String, int> computeAccountBalances() {
    final balances = <String, int>{};
    for (final acc in _accounts) {
      balances[acc.id] = acc.openingBalanceCents;
    }
    for (final tx in _transactions) {
      if (tx.txType == 'EXPENSE') {
        if (balances.containsKey(tx.accountId)) {
          balances[tx.accountId] = balances[tx.accountId]! - tx.amountCents;
        }
      } else if (tx.txType == 'INCOME') {
        if (balances.containsKey(tx.accountId)) {
          balances[tx.accountId] = balances[tx.accountId]! + tx.amountCents;
        }
      } else if (tx.txType == 'TRANSFER') {
        if (balances.containsKey(tx.accountId)) {
          balances[tx.accountId] = balances[tx.accountId]! - tx.amountCents;
        }
        if (tx.toAccountId != null && balances.containsKey(tx.toAccountId)) {
          balances[tx.toAccountId!] = balances[tx.toAccountId!]! + tx.amountCents;
        }
      }
    }
    return balances;
  }

  /// Computes analytics for a specific timeframe: '1M', '3M', '6M', 'YTD', '1Y'.
  AnalyticsSummary computeAnalytics(String period, {DateTime? nowOverride}) {
    final now = nowOverride ?? DateTime.now();
    final DateTime startDate;
    final int monthCount;

    switch (period) {
      case '1M':
        startDate = DateTime(now.year, now.month, 1);
        monthCount = 1;
        break;
      case '3M':
        startDate = DateTime(now.year, now.month - 2, 1);
        monthCount = 3;
        break;
      case '6M':
        startDate = DateTime(now.year, now.month - 5, 1);
        monthCount = 6;
        break;
      case 'YTD':
        startDate = DateTime(now.year, 1, 1);
        monthCount = now.month;
        break;
      case '1Y':
      default:
        startDate = DateTime(now.year, now.month - 11, 1);
        monthCount = 12;
        break;
    }

    final startMs = startDate.millisecondsSinceEpoch;
    final endMs = DateTime(now.year, now.month, now.day, 23, 59, 59, 999).millisecondsSinceEpoch;

    int totalExpenses = 0;
    int totalIncome = 0;
    int txCount = 0;
    final categoryTotals = <String, int>{};
    final categoryCounts = <String, int>{};
    final merchantTotals = <String, int>{};
    final merchantCounts = <String, int>{};
    final merchantCategory = <String, String>{};
    Transaction? largestExpense;

    // Prepare chronological month buckets
    const monthNames = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final monthKeys = <String>[];
    final monthLabels = <String, String>{};
    final monthIncome = <String, int>{};
    final monthExpense = <String, int>{};

    for (int i = monthCount - 1; i >= 0; i--) {
      final d = DateTime(now.year, now.month - i, 1);
      final key = '${d.year}-${d.month}';
      monthKeys.add(key);
      monthLabels[key] = monthNames[d.month - 1];
      monthIncome[key] = 0;
      monthExpense[key] = 0;
    }

    for (final tx in _transactions) {
      if (tx.timestampMs < startMs || tx.timestampMs > endMs) continue;
      txCount++;
      final txDate = DateTime.fromMillisecondsSinceEpoch(tx.timestampMs);
      final mKey = '${txDate.year}-${txDate.month}';

      if (tx.txType == 'EXPENSE') {
        totalExpenses += tx.amountCents;
        final cat = tx.category.isEmpty ? 'General' : tx.category;
        categoryTotals[cat] = (categoryTotals[cat] ?? 0) + tx.amountCents;
        categoryCounts[cat] = (categoryCounts[cat] ?? 0) + 1;
        if (monthExpense.containsKey(mKey)) {
          monthExpense[mKey] = monthExpense[mKey]! + tx.amountCents;
        }
        final merchant = tx.payee.trim().isNotEmpty
            ? tx.payee.trim()
            : stripLeadingEmoji(cat);
        merchantTotals[merchant] = (merchantTotals[merchant] ?? 0) + tx.amountCents;
        merchantCounts[merchant] = (merchantCounts[merchant] ?? 0) + 1;
        merchantCategory.putIfAbsent(merchant, () => cat);
        if (largestExpense == null || tx.amountCents > largestExpense.amountCents) {
          largestExpense = tx;
        }
      } else if (tx.txType == 'INCOME') {
        totalIncome += tx.amountCents;
        if (monthIncome.containsKey(mKey)) {
          monthIncome[mKey] = monthIncome[mKey]! + tx.amountCents;
        }
      }
    }

    final breakdown = <CategoryBreakdown>[];
    if (totalExpenses > 0) {
      categoryTotals.forEach((cat, total) {
        breakdown.add(CategoryBreakdown(
          category: cat,
          totalCents: total,
          percentage: (total / totalExpenses) * 100.0,
          txCount: categoryCounts[cat] ?? 0,
        ));
      });
      breakdown.sort((a, b) => b.totalCents.compareTo(a.totalCents));
    }

    final topMerchants = <MerchantSummary>[];
    if (totalExpenses > 0 && merchantTotals.isNotEmpty) {
      merchantTotals.forEach((name, total) {
        topMerchants.add(MerchantSummary(
          name: name,
          totalCents: total,
          txCount: merchantCounts[name] ?? 0,
          percentage: (total / totalExpenses) * 100.0,
          category: merchantCategory[name] ?? 'General',
        ));
      });
      topMerchants.sort((a, b) => b.totalCents.compareTo(a.totalCents));
      if (topMerchants.length > 5) {
        topMerchants.removeRange(5, topMerchants.length);
      }
    }

    final elapsedDays =
        ((endMs - startMs) / 86400000.0).ceil().clamp(1, 366);
    final avgDailySpend = (totalExpenses / elapsedDays).round();
    final avgMonthlyExpense = (totalExpenses / monthCount).round();
    final savingsRate = totalIncome > 0
        ? (((totalIncome - totalExpenses) / totalIncome) * 100)
            .round()
            .clamp(-100, 100)
        : 0;

    final cashflow = monthKeys.map((key) {
      return MonthlyCashflow(
        monthName: monthLabels[key]!,
        incomeCents: monthIncome[key] ?? 0,
        expenseCents: monthExpense[key] ?? 0,
      );
    }).toList();

    return AnalyticsSummary(
      totalExpensesCents: totalExpenses,
      totalIncomeCents: totalIncome,
      txCount: txCount,
      avgDailySpendCents: avgDailySpend,
      avgMonthlyExpenseCents: avgMonthlyExpense,
      savingsRatePct: savingsRate,
      categoryBreakdown: breakdown,
      monthlyCashflow: cashflow,
      topMerchants: topMerchants,
      largestExpense: largestExpense,
    );
  }

  Future<FinancialSummary?> fetchSummary({
    String analyticsPeriod = '6M',
    DateTime? nowOverride,
  }) async {
    if (!_initialized) await init();

    final now = nowOverride ?? DateTime.now();
    final currentDayKey = _dayKey(now);
    final useCache = nowOverride == null;

    if (useCache &&
        _cachedSummary != null &&
        _cachedSummaryRevision == _dataRevision &&
        _cachedSummaryPeriod == analyticsPeriod &&
        _cachedSummaryDayKey == currentDayKey) {
      return _cachedSummary;
    }

    // 1. Build accountsById (O(1) single source of truth), active list, and opening balances
    final accountsById = <String, Account>{};
    final balances = <String, int>{};
    final activeAccounts = <Account>[];
    for (final acc in _accounts) {
      accountsById[acc.id] = acc;
      balances[acc.id] = acc.openingBalanceCents;
      if (!acc.isArchived) {
        activeAccounts.add(acc);
      }
    }
    activeAccounts.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    // 2. Precompute period boundaries once as int timestamps (no DateTime allocations per row)
    final todayStartMs = DateTime(now.year, now.month, now.day).millisecondsSinceEpoch;
    final todayEndMs = todayStartMs + 86399999;
    final monthStartMs = DateTime(now.year, now.month, 1).millisecondsSinceEpoch;
    final nextMonthStartMs = DateTime(now.year, now.month + 1, 1).millisecondsSinceEpoch;
    final yearStartMs = DateTime(now.year, 1, 1).millisecondsSinceEpoch;
    final nextYearStartMs = DateTime(now.year + 1, 1, 1).millisecondsSinceEpoch;
    final weekStartMs = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1))
        .millisecondsSinceEpoch;
    final weekEndMs = weekStartMs + 7 * 86400000;

    // 3. Index budgets by normalized category once (O(1) lookup instead of O(B * N) nested loop)
    final budgetCount = _budgets.length;
    final budgetSpent = List<int>.filled(budgetCount, 0);
    final budgetIndicesByCat = <String, List<int>>{};
    final catNormCache = <String, String>{};
    String normCat(String raw) =>
        catNormCache.putIfAbsent(raw, () => stripLeadingEmoji(raw).toLowerCase());

    for (int i = 0; i < budgetCount; i++) {
      final key = normCat(_budgets[i].category);
      (budgetIndicesByCat[key] ??= <int>[]).add(i);
    }

    // 4. Single-pass over transactions: balances + cashflow totals + budget spent
    int monthlyIncome = 0;
    int monthlyExpenses = 0;
    int todayIncome = 0;
    int todayExpenses = 0;
    int allTimeIncome = 0;
    int allTimeExpenses = 0;
    final unbudgetedMonthlyTotals = <String, int>{};

    for (final tx in _transactions) {
      final ts = tx.timestampMs;
      final amt = tx.amountCents;
      final type = tx.txType;

      if (type == 'EXPENSE') {
        if (balances.containsKey(tx.accountId)) {
          balances[tx.accountId] = balances[tx.accountId]! - amt;
        }
        allTimeExpenses += amt;
        final isCurrMonth = ts >= monthStartMs && ts < nextMonthStartMs;
        if (isCurrMonth) {
          monthlyExpenses += amt;
        }
        if (ts >= todayStartMs && ts <= todayEndMs) {
          todayExpenses += amt;
        }
        final norm = normCat(tx.category);
        final indices = budgetIndicesByCat[norm];
        if (indices != null) {
          for (final bi in indices) {
            final period = _budgets[bi].period.toUpperCase();
            final inPeriod = period == 'WEEKLY'
                ? (ts >= weekStartMs && ts < weekEndMs)
                : (period == 'YEARLY'
                    ? (ts >= yearStartMs && ts < nextYearStartMs)
                    : isCurrMonth);
            if (inPeriod) {
              budgetSpent[bi] += amt;
            }
          }
        } else if (isCurrMonth && tx.category.trim().isNotEmpty) {
          final label = stripLeadingEmoji(tx.category);
          unbudgetedMonthlyTotals[label] =
              (unbudgetedMonthlyTotals[label] ?? 0) + amt;
        }
      } else if (type == 'INCOME') {
        if (balances.containsKey(tx.accountId)) {
          balances[tx.accountId] = balances[tx.accountId]! + amt;
        }
        allTimeIncome += amt;
        if (ts >= monthStartMs && ts < nextMonthStartMs) {
          monthlyIncome += amt;
        }
        if (ts >= todayStartMs && ts <= todayEndMs) {
          todayIncome += amt;
        }
      } else if (type == 'TRANSFER') {
        if (balances.containsKey(tx.accountId)) {
          balances[tx.accountId] = balances[tx.accountId]! - amt;
        }
        final toId = tx.toAccountId;
        if (toId != null && balances.containsKey(toId)) {
          balances[toId] = balances[toId]! + amt;
        }
      }
    }

    int totalNet = 0;
    int totalAssets = 0;
    int totalLiabilities = 0;
    for (final acc in activeAccounts) {
      final bal = balances[acc.id] ?? acc.openingBalanceCents;
      totalNet += bal;
      if (acc.accountType.toUpperCase() == 'CREDIT') {
        if (bal < 0) totalLiabilities += bal.abs();
      } else if (bal > 0) {
        totalAssets += bal;
      }
    }

    int savingsRate = 0;
    if (monthlyIncome > 0) {
      savingsRate = (((monthlyIncome - monthlyExpenses) / monthlyIncome) * 100)
          .round()
          .clamp(0, 100);
    }

    // Reuse sorted transaction list across analytics period switches at the same revision
    final List<Transaction> sortedTx;
    if (useCache &&
        _cachedSummary != null &&
        _cachedSummaryRevision == _dataRevision) {
      sortedTx = _cachedSummary!.recentTransactions;
    } else {
      sortedTx = List<Transaction>.from(_transactions)
        ..sort((a, b) => b.timestampMs.compareTo(a.timestampMs));
    }

    final updatedBudgets = List<Budget>.generate(
      budgetCount,
      (i) => _budgets[i].copyWith(spentCents: budgetSpent[i]),
      growable: false,
    );

    if (_analyticsCacheRevision != _dataRevision ||
        _analyticsCacheDayKey != currentDayKey) {
      _analyticsCache.clear();
      _analyticsCacheRevision = _dataRevision;
      _analyticsCacheDayKey = currentDayKey;
    }
    final analytics = useCache
        ? (_analyticsCache[analyticsPeriod] ??=
            computeAnalytics(analyticsPeriod, nowOverride: now))
        : computeAnalytics(analyticsPeriod, nowOverride: now);

    final unbudgetedSpends = unbudgetedMonthlyTotals.entries
        .map((e) => UnbudgetedCategorySpend(category: e.key, spentCents: e.value))
        .toList()
      ..sort((a, b) => b.spentCents.compareTo(a.spentCents));

    final summary = FinancialSummary(
      totalAssetsCents: totalAssets,
      totalLiabilitiesCents: totalLiabilities,
      totalNetBalanceCents: totalNet,
      monthlyIncomeCents: monthlyIncome,
      monthlyExpensesCents: monthlyExpenses,
      todayIncomeCents: todayIncome,
      todayExpensesCents: todayExpenses,
      allTimeIncomeCents: allTimeIncome,
      allTimeExpensesCents: allTimeExpenses,
      savingsRatePct: savingsRate,
      accounts: List<Account>.unmodifiable(activeAccounts),
      allAccounts: List<Account>.unmodifiable(_accounts),
      accountsById: Map<String, Account>.unmodifiable(accountsById),
      accountBalances: Map<String, int>.unmodifiable(balances),
      recentTransactions: List<Transaction>.unmodifiable(sortedTx),
      budgets: List<Budget>.unmodifiable(updatedBudgets),
      unbudgetedSpends: List<UnbudgetedCategorySpend>.unmodifiable(
        unbudgetedSpends.length > 4
            ? unbudgetedSpends.sublist(0, 4)
            : unbudgetedSpends,
      ),
      analytics: analytics,
    );

    if (useCache) {
      _cachedSummary = summary;
      _cachedSummaryRevision = _dataRevision;
      _cachedSummaryPeriod = analyticsPeriod;
      _cachedSummaryDayKey = currentDayKey;
    }

    return summary;
  }

  Future<bool> insertTransaction({
    required String accountId,
    String? toAccountId,
    required String txType,
    required int amountCents,
    required String category,
    required String payee,
    required String notes,
    int? timestampMs,
  }) async {
    if (txType == 'TRANSFER' && (toAccountId == null || toAccountId == accountId)) {
      return false;
    }
    final newTx = Transaction(
      id: 'tx_${DateTime.now().microsecondsSinceEpoch}',
      accountId: accountId,
      toAccountId: toAccountId,
      txType: txType,
      amountCents: amountCents,
      category: category,
      payee: payee,
      notes: notes,
      timestampMs: timestampMs ?? DateTime.now().millisecondsSinceEpoch,
    );
    _transactions.add(newTx);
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
    if (fromAccountId == toAccountId) return false;
    final newTx = Transaction(
      id: 'tx_${DateTime.now().microsecondsSinceEpoch}',
      accountId: fromAccountId,
      toAccountId: toAccountId,
      txType: 'TRANSFER',
      amountCents: amountCents,
      category: 'Transfer',
      payee: '',
      notes: notes,
      timestampMs: timestampMs ?? DateTime.now().millisecondsSinceEpoch,
    );
    _transactions.add(newTx);
    await _persist();
    return true;
  }

  Future<bool> updateTransaction({
    required String id,
    required String accountId,
    String? toAccountId,
    required String txType,
    required int amountCents,
    required String category,
    required String payee,
    required String notes,
    int? timestampMs,
  }) async {
    if (txType == 'TRANSFER' && (toAccountId == null || toAccountId == accountId)) {
      return false;
    }
    final idx = _transactions.indexWhere((t) => t.id == id);
    if (idx == -1) return false;

    final oldTx = _transactions[idx];
    _transactions[idx] = Transaction(
      id: id,
      accountId: accountId,
      toAccountId: toAccountId,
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

  Future<bool> removeTransaction(String id) async {
    final idx = _transactions.indexWhere((t) => t.id == id);
    if (idx == -1) return false;
    _transactions.removeAt(idx);
    await _persist();
    return true;
  }

  Future<int> restoreTransactions(List<Transaction> items) async {
    if (items.isEmpty) return 0;
    final existingIds = _transactions.map((t) => t.id).toSet();
    int restored = 0;
    for (final tx in items) {
      if (existingIds.add(tx.id)) {
        _transactions.add(tx);
        restored++;
      }
    }
    if (restored > 0) {
      await _persist();
    }
    return restored;
  }

  Future<int> removeTransactions(List<String> ids) async {
    if (ids.isEmpty) return 0;
    final idSet = ids.toSet();
    final before = _transactions.length;
    _transactions.removeWhere((t) => idSet.contains(t.id));
    final removed = before - _transactions.length;
    if (removed > 0) {
      await _persist();
    }
    return removed;
  }

  Future<bool> insertAccount({
    required String name,
    required String accountType,
    required int openingBalanceCents,
    required String currency,
    required int colorValue,
  }) async {
    final activeCount = _accounts.where((a) => !a.isArchived).length;
    if (activeCount >= 20) return false;
    final maxOrder = _accounts.fold<int>(-1, (m, a) => a.sortOrder > m ? a.sortOrder : m);
    final newAcc = Account(
      id: 'acc_${DateTime.now().microsecondsSinceEpoch}',
      name: name,
      accountType: accountType,
      openingBalanceCents: openingBalanceCents,
      currency: currency,
      colorValue: colorValue,
      sortOrder: maxOrder + 1,
    );
    _accounts.add(newAcc);
    await _persist();
    return true;
  }

  Future<bool> updateAccount({
    required String id,
    required String name,
    required String accountType,
    required int openingBalanceCents,
    required int colorValue,
  }) async {
    final idx = _accounts.indexWhere((a) => a.id == id);
    if (idx == -1) return false;
    final existing = _accounts[idx];
    _accounts[idx] = existing.copyWith(
      name: name,
      accountType: accountType,
      openingBalanceCents: openingBalanceCents,
      colorValue: colorValue,
    );
    await _persist();
    return true;
  }

  Future<void> reorderAccounts(int oldIndex, int newIndex) async {
    final active = _accounts.where((a) => !a.isArchived).toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    if (oldIndex < 0 || oldIndex >= active.length) return;
    if (newIndex > oldIndex) newIndex -= 1;
    if (newIndex < 0 || newIndex >= active.length) return;

    final moved = active.removeAt(oldIndex);
    active.insert(newIndex, moved);

    for (int i = 0; i < active.length; i++) {
      final idx = _accounts.indexWhere((a) => a.id == active[i].id);
      if (idx != -1) {
        _accounts[idx] = _accounts[idx].copyWith(sortOrder: i);
      }
    }
    await _persist();
  }

  int countTransactionsForAccount(String accountId) {
    int count = 0;
    for (final t in _transactions) {
      if (t.accountId == accountId || t.toAccountId == accountId) {
        count++;
      }
    }
    return count;
  }

  /// Archives the account instead of mutating historical transactions.
  Future<bool> removeAccount(String id) async {
    final idx = _accounts.indexWhere((a) => a.id == id);
    if (idx == -1) return false;
    _accounts[idx] = _accounts[idx].copyWith(
      isArchived: true,
      archivedAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    await _persist();
    return true;
  }

  Future<bool> saveBudget({
    String name = '',
    required String category,
    required int limitCents,
    String period = 'MONTHLY',
  }) async {
    final idx = _budgets.indexWhere(
      (b) => b.category.toLowerCase() == category.toLowerCase() && b.period == period,
    );
    if (idx != -1) {
      _budgets[idx] = _budgets[idx].copyWith(
        name: name.isNotEmpty ? name : _budgets[idx].name,
        limitCents: limitCents,
      );
    } else {
      _budgets.add(Budget(
        id: 'b_${DateTime.now().microsecondsSinceEpoch}',
        name: name,
        category: category,
        limitCents: limitCents,
        spentCents: 0,
        period: period,
      ));
    }
    await _persist();
    return true;
  }

  Future<void> updatePreferences({
    String? displayName,
    int? avatarIndex,
    bool? defaultHiddenMode,
    bool? showCents,
    bool? hapticsEnabled,
    bool? isLightMode,
    String? currencyCode,
  }) async {
    if (displayName != null && displayName.trim().isNotEmpty) {
      _displayName = displayName.trim();
    }
    if (avatarIndex != null) {
      _avatarIndex = avatarIndex.clamp(0, 9);
    }
    if (defaultHiddenMode != null) {
      _defaultHiddenMode = defaultHiddenMode;
    }
    if (showCents != null) {
      _showCents = showCents;
    }
    if (hapticsEnabled != null) {
      _hapticsEnabled = hapticsEnabled;
    }
    if (isLightMode != null) {
      _isLightMode = isLightMode;
    }
    if (currencyCode != null && currencyCode.isNotEmpty) {
      _currencyCode = currencyCode;
    }
    await _persist();
  }

  String exportJsonBackup() {
    return const JsonEncoder.withIndent('  ').convert({
      'coreV2': true,
      'exportedAt': DateTime.now().toIso8601String(),
      'preferences': {
        'displayName': _displayName,
        'avatarIndex': _avatarIndex,
        'defaultHiddenMode': _defaultHiddenMode,
        'showCents': _showCents,
        'hapticsEnabled': _hapticsEnabled,
        'isLightMode': _isLightMode,
        'currencyCode': _currencyCode,
      },
      'accounts': _accounts.map((a) => a.toJson()).toList(),
      'transactions': _transactions.map((t) => t.toJson()).toList(),
      'budgets': _budgets.map((b) => b.toJson()).toList(),
      'expenseCategories': _expenseCategories,
      'incomeCategories': _incomeCategories,
      'categoryColors': _categoryColors,
    });
  }

  String exportCsvTransactions() {
    String esc(String v) => '"${v.replaceAll('"', '""')}"';
    final accountNames = <String, String>{
      for (final a in _accounts) a.id: a.name,
    };
    final buf = StringBuffer();
    buf.writeln('Date,Type,Account,ToAccount,Category,Payee,Amount,Notes');
    final sorted = List<Transaction>.from(_transactions)
      ..sort((a, b) => b.timestampMs.compareTo(a.timestampMs));
    for (final tx in sorted) {
      final iso = DateTime.fromMillisecondsSinceEpoch(tx.timestampMs).toIso8601String();
      final acc = accountNames[tx.accountId] ?? 'Archived';
      final toAcc = tx.toAccountId == null ? '' : (accountNames[tx.toAccountId!] ?? 'Archived');
      final amount = (tx.amountCents / 100.0).toStringAsFixed(2);
      buf.writeln(
        '${esc(iso)},${esc(tx.txType)},${esc(acc)},${esc(toAcc)},${esc(tx.category)},${esc(tx.payee)},$amount,${esc(tx.notes)}',
      );
    }
    return buf.toString();
  }

  Future<int> getVaultFileSizeBytes() async {
    try {
      final file = _dataFile;
      if (file == null || !await file.exists()) return 0;
      return await file.length();
    } catch (_) {
      return 0;
    }
  }

  Future<void> resetDemoData() async {
    _accounts.clear();
    _transactions.clear();
    _budgets.clear();
    _expenseCategories.clear();
    _incomeCategories.clear();
    _categoryColors.clear();
    _seedStarterData();
    await _persist();
  }

  Future<bool> removeBudget(String id) async {
    final idx = _budgets.indexWhere((b) => b.id == id);
    if (idx == -1) return false;
    _budgets.removeAt(idx);
    await _persist();
    return true;
  }
}
