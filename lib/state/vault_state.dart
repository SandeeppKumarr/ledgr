import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/currency_formatter.dart';
import '../core/utils/vault_haptics.dart';
import '../data/repositories/vault_repository.dart';
import '../domain/models/models.dart';
import '../presentation/screens/overview/widgets/app_header.dart';

class VaultState extends ChangeNotifier {
  final VaultRepository _repository;

  VaultState({VaultRepository? repository})
      : _repository = repository ?? VaultRepository.instance;

  bool _isLoading = true;
  bool loadFailed = false;
  ValueNotifier<bool> get saveFailed => _repository.saveFailed;
  Future<void> retrySave() => _repository.retrySave();
  FinancialSummary? _summary;
  int _currentTabIndex = 0;
  String _searchQuery = '';
  String _selectedFilter = 'All';
  String _analyticsPeriod = '6M';
  bool _isPrivacyMode = true;

  bool get isPrivacyMode => _isPrivacyMode;
  String get analyticsPeriod => _analyticsPeriod;

  // Offline profile & preferences
  String get displayName => _repository.displayName;
  int get avatarIndex => _repository.avatarIndex;
  bool get defaultHiddenMode => _repository.defaultHiddenMode;
  bool get showCents => _repository.showCents;
  bool get hapticsEnabled => _repository.hapticsEnabled;
  bool get isLightMode => _repository.isLightMode;
  String get currencyCode => _repository.currencyCode;

  void _syncGlobalsFromRepository() {
    CurrencyFormatter.showCents = _repository.showCents;
    CurrencyFormatter.currencyCode = _repository.currencyCode;
    VaultHaptics.enabled = _repository.hapticsEnabled;
    AppHeader.globalAvatarIndex.value = _repository.avatarIndex;
    AppColors.isLight = _repository.isLightMode;
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness:
            _repository.isLightMode ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: AppColors.background,
        systemNavigationBarIconBrightness:
            _repository.isLightMode ? Brightness.dark : Brightness.light,
      ),
    );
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
    await _repository.updatePreferences(
      displayName: displayName,
      avatarIndex: avatarIndex,
      defaultHiddenMode: defaultHiddenMode,
      showCents: showCents,
      hapticsEnabled: hapticsEnabled,
      isLightMode: isLightMode,
      currencyCode: currencyCode,
    );
    _syncGlobalsFromRepository();
    notifyListeners();
  }

  Future<void> toggleLightMode() =>
      updatePreferences(isLightMode: !isLightMode);

  String exportJsonBackup() => _repository.exportJsonBackup();
  String exportCsvTransactions() => _repository.exportCsvTransactions();
  Future<int> getVaultFileSizeBytes() => _repository.getVaultFileSizeBytes();

  Future<void> resetDemoData() async {
    await _repository.resetDemoData();
    await refresh();
  }

  void openLedgerWithSearch(String query) {
    _searchQuery = query;
    _selectedFilter = 'Expenses';
    _currentTabIndex = 1;
    notifyListeners();
  }

  void togglePrivacyMode() {
    _isPrivacyMode = !_isPrivacyMode;
    CurrencyFormatter.overviewPrivacyMode = _isPrivacyMode;
    notifyListeners();
  }

  bool get isLoading => _isLoading;
  FinancialSummary? get summary => _summary;
  int get currentTabIndex => _currentTabIndex;
  String get searchQuery => _searchQuery;
  String get selectedFilter => _selectedFilter;

  Future<void> initialize() async {
    loadFailed = false;
    _isLoading = true;
    notifyListeners();

    try {
      await _repository.init();
    } catch (_) {
      loadFailed = true;
      _isLoading = false;
      notifyListeners();
      return;
    }
    _isPrivacyMode = _repository.defaultHiddenMode;
    CurrencyFormatter.overviewPrivacyMode = _isPrivacyMode;
    _syncGlobalsFromRepository();
    await refresh();

    _isLoading = false;
    notifyListeners();
  }

  Future<void> refresh() async {
    _summary = await _repository.fetchSummary(analyticsPeriod: _analyticsPeriod);
    notifyListeners();
  }

  Future<void> setAnalyticsPeriod(String period) async {
    if (_analyticsPeriod != period) {
      _analyticsPeriod = period;
      await refresh();
    }
  }

  void switchTab(int index) {
    if (_currentTabIndex != index) {
      _currentTabIndex = index;
      notifyListeners();
    }
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void setFilter(String filter) {
    if (_selectedFilter == filter) return;
    _selectedFilter = filter;
    notifyListeners();
  }

  List<Account> get accounts => _summary?.accounts ?? [];
  List<Account> get allAccounts => _summary?.allAccounts ?? [];
  List<String> get categories => _repository.categories;
  List<String> get expenseCategories => _repository.expenseCategories;
  List<String> get incomeCategories => _repository.incomeCategories;

  int getAccountBalanceCents(String accountId) {
    return _summary?.accountBalances[accountId] ?? 0;
  }

  Account? findAccountById(String? accountId) {
    if (accountId == null || accountId.isEmpty) return null;
    return _summary?.accountsById[accountId];
  }

  int countTransactionsForAccount(String accountId) {
    return _repository.countTransactionsForAccount(accountId);
  }

  int getCategoryColorValue(String category) =>
      _repository.getCategoryColorValue(category);

  Color getCategoryColor(String category) =>
      Color(_repository.getCategoryColorValue(category));

  Future<bool> addCategory(String name) async {
    final success = await _repository.addCategory(name);
    if (success) await refresh();
    return success;
  }

  Future<bool> addExpenseCategory(String name, {int? colorValue}) async {
    final success = await _repository.addExpenseCategory(name, colorValue: colorValue);
    if (success) await refresh();
    return success;
  }

  Future<bool> addIncomeCategory(String name, {int? colorValue}) async {
    final success = await _repository.addIncomeCategory(name, colorValue: colorValue);
    if (success) await refresh();
    return success;
  }

  Future<bool> editExpenseCategory(int index, String newName, {int? colorValue}) async {
    final success = await _repository.editExpenseCategory(index, newName, colorValue: colorValue);
    if (success) await refresh();
    return success;
  }

  Future<bool> deleteExpenseCategory(int index) async {
    final success = await _repository.deleteExpenseCategory(index);
    if (success) await refresh();
    return success;
  }

  Future<void> reorderExpenseCategories(int oldIndex, int newIndex) async {
    final future = _repository.reorderExpenseCategories(oldIndex, newIndex);
    notifyListeners();
    await future;
  }

  Future<bool> editIncomeCategory(int index, String newName, {int? colorValue}) async {
    final success = await _repository.editIncomeCategory(index, newName, colorValue: colorValue);
    if (success) await refresh();
    return success;
  }

  Future<bool> deleteIncomeCategory(int index) async {
    final success = await _repository.deleteIncomeCategory(index);
    if (success) await refresh();
    return success;
  }

  Future<void> reorderIncomeCategories(int oldIndex, int newIndex) async {
    final future = _repository.reorderIncomeCategories(oldIndex, newIndex);
    notifyListeners();
    await future;
  }

  Future<bool> createTransfer({
    required String fromAccountId,
    required String toAccountId,
    required int amountCents,
    required String notes,
    int? timestampMs,
  }) async {
    final success = await _repository.createTransfer(
      fromAccountId: fromAccountId,
      toAccountId: toAccountId,
      amountCents: amountCents,
      notes: notes,
      timestampMs: timestampMs,
    );
    if (success) await refresh();
    return success;
  }

  Future<bool> createTransaction({
    required String accountId,
    String? toAccountId,
    required String txType,
    required int amountCents,
    required String category,
    required String payee,
    required String notes,
    int? timestampMs,
  }) async {
    final success = await _repository.insertTransaction(
      accountId: accountId,
      toAccountId: toAccountId,
      txType: txType,
      amountCents: amountCents,
      category: category,
      payee: payee,
      notes: notes,
      timestampMs: timestampMs,
    );
    if (success) await refresh();
    return success;
  }

  Future<bool> editTransaction({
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
    final success = await _repository.updateTransaction(
      id: id,
      accountId: accountId,
      toAccountId: toAccountId,
      txType: txType,
      amountCents: amountCents,
      category: category,
      payee: payee,
      notes: notes,
      timestampMs: timestampMs,
    );
    if (success) await refresh();
    return success;
  }

  Future<bool> deleteTx(String id) async {
    final success = await _repository.removeTransaction(id);
    if (success) await refresh();
    return success;
  }

  Future<int> restoreTransactions(List<Transaction> items) async {
    final count = await _repository.restoreTransactions(items);
    if (count > 0) await refresh();
    return count;
  }

  Future<int> deleteTransactions(List<String> ids) async {
    final removed = await _repository.removeTransactions(ids);
    if (removed > 0) await refresh();
    return removed;
  }

  Future<bool> createAccount({
    required String name,
    required String accountType,
    required int openingBalanceCents,
    required String currency,
    required int colorValue,
  }) async {
    final success = await _repository.insertAccount(
      name: name,
      accountType: accountType,
      openingBalanceCents: openingBalanceCents,
      currency: currency,
      colorValue: colorValue,
    );
    if (success) await refresh();
    return success;
  }

  Future<bool> updateAccount({
    required String id,
    required String name,
    required String accountType,
    required int openingBalanceCents,
    required int colorValue,
  }) async {
    final success = await _repository.updateAccount(
      id: id,
      name: name,
      accountType: accountType,
      openingBalanceCents: openingBalanceCents,
      colorValue: colorValue,
    );
    if (success) await refresh();
    return success;
  }

  Future<void> reorderAccounts(int oldIndex, int newIndex) async {
    final future = _repository.reorderAccounts(oldIndex, newIndex);
    if (_summary != null) {
      final list = List<Account>.from(_summary!.accounts);
      if (oldIndex >= 0 && oldIndex < list.length) {
        var targetIndex = newIndex;
        if (targetIndex > oldIndex) targetIndex -= 1;
        if (targetIndex >= 0 && targetIndex < list.length) {
          final item = list.removeAt(oldIndex);
          list.insert(targetIndex, item);
          _summary = _summary!.copyWith(
            accounts: List<Account>.unmodifiable(list),
          );
        }
      }
    }
    notifyListeners();
    await future;
    await refresh();
  }

  Future<bool> removeAccount(String id) async {
    final success = await _repository.removeAccount(id);
    if (success) await refresh();
    return success;
  }

  Future<bool> updateBudget({
    String name = '',
    required String category,
    required int limitCents,
    String period = 'MONTHLY',
  }) async {
    final success = await _repository.saveBudget(
      name: name,
      category: category,
      limitCents: limitCents,
      period: period,
    );
    if (success) await refresh();
    return success;
  }

  Future<bool> removeBudget(String id) async {
    final success = await _repository.removeBudget(id);
    if (success) await refresh();
    return success;
  }

  // ==========================================================================
  // Recurring Rules
  // ==========================================================================

  List<RecurringRule> get recurringRules => _repository.recurringRules;

  Future<void> addRecurringRule(RecurringRule rule) async {
    await _repository.insertRecurringRule(rule);
    notifyListeners();
  }

  Future<bool> updateRecurringRule(RecurringRule rule) async {
    final ok = await _repository.updateRecurringRule(rule);
    if (ok) notifyListeners();
    return ok;
  }

  Future<bool> deleteRecurringRule(String id) async {
    final ok = await _repository.removeRecurringRule(id);
    if (ok) notifyListeners();
    return ok;
  }

  Future<bool> toggleRecurringActive(String id) async {
    final ok = await _repository.toggleRecurringActive(id);
    if (ok) notifyListeners();
    return ok;
  }

  Future<Transaction?> markRecurringPaid(String id, {DateTime? paidAt}) async {
    final tx = await _repository.markRecurringPaid(id, paidAt: paidAt);
    if (tx != null) await refresh();
    return tx;
  }

  Future<bool> unmarkRecurringPaid(String id) async {
    final ok = await _repository.unmarkRecurringPaid(id);
    if (ok) await refresh();
    return ok;
  }

  Future<bool> skipRecurringCycle(String id) async {
    final ok = await _repository.skipRecurringCycle(id);
    if (ok) notifyListeners();
    return ok;
  }

  // ==========================================================================
  // Bill Splits & IOUs
  // ==========================================================================

  List<SplitEntry> get splitEntries => _repository.splitEntries;

  Future<void> addSplitEntry(SplitEntry entry) async {
    await _repository.insertSplitEntry(entry);
    notifyListeners();
  }

  Future<bool> updateSplitEntry(SplitEntry entry) async {
    final ok = await _repository.updateSplitEntry(entry);
    if (ok) notifyListeners();
    return ok;
  }

  Future<bool> deleteSplitEntry(String id) async {
    final ok = await _repository.removeSplitEntry(id);
    if (ok) notifyListeners();
    return ok;
  }

  Future<bool> settleSplitShare({
    required String splitId,
    required String personName,
    bool recordTransaction = false,
    String? accountId,
  }) async {
    final ok = await _repository.settleSplitShare(
      splitId: splitId,
      personName: personName,
      recordTransaction: recordTransaction,
      accountId: accountId,
    );
    if (ok) {
      if (recordTransaction) {
        await refresh();
      } else {
        notifyListeners();
      }
    }
    return ok;
  }

  Future<bool> settleAllSplitShares({
    required String splitId,
    bool recordTransaction = false,
    String? accountId,
  }) async {
    final ok = await _repository.settleAllSplitShares(
      splitId: splitId,
      recordTransaction: recordTransaction,
      accountId: accountId,
    );
    if (ok) {
      if (recordTransaction) {
        await refresh();
      } else {
        notifyListeners();
      }
    }
    return ok;
  }

  // ==========================================================================
  // Savings Goals
  // ==========================================================================

  List<SavingsGoal> get savingsGoals => _repository.savingsGoals;

  Future<void> addSavingsGoal(SavingsGoal goal) async {
    await _repository.insertSavingsGoal(goal);
    notifyListeners();
  }

  Future<bool> updateSavingsGoal(SavingsGoal goal) async {
    final ok = await _repository.updateSavingsGoal(goal);
    if (ok) notifyListeners();
    return ok;
  }

  Future<bool> deleteSavingsGoal(String id) async {
    final ok = await _repository.removeSavingsGoal(id);
    if (ok) notifyListeners();
    return ok;
  }

  Future<bool> addGoalContribution({
    required String goalId,
    required int amountCents,
    bool isWithdrawal = false,
    String? accountId,
    bool recordTransaction = false,
    String note = '',
  }) async {
    final ok = await _repository.addGoalContribution(
      goalId: goalId,
      amountCents: amountCents,
      isWithdrawal: isWithdrawal,
      accountId: accountId,
      recordTransaction: recordTransaction,
      note: note,
    );
    if (ok) {
      if (recordTransaction) {
        await refresh();
      } else {
        notifyListeners();
      }
    }
    return ok;
  }
}
