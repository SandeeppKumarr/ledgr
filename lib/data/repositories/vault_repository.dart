import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import '../../src/rust/api/expense.dart';
import '../../src/rust/frb_generated.dart';

class VaultRepository {
  static final VaultRepository instance = VaultRepository._();
  VaultRepository._();

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    try {
      await RustLib.init();
      final docsDir = await getApplicationDocumentsDirectory();
      final dbPath = '${docsDir.path}${Platform.pathSeparator}ledgr_vault.db';
      await initVault(dbPath: dbPath);
      _initialized = true;
    } catch (e) {
      debugPrint('VaultRepository init error: $e');
    }
  }

  Future<FinancialSummary?> fetchSummary() async {
    try {
      return await getFinancialSummary();
    } catch (e) {
      debugPrint('VaultRepository fetchSummary error: $e');
      return null;
    }
  }

  Future<bool> insertTransaction({
    required String accountId,
    required String txType,
    required int amountCents,
    required String category,
    required String payee,
    required String notes,
  }) async {
    try {
      return await addTransaction(
        accountId: accountId,
        txType: txType,
        amountCents: amountCents,
        category: category,
        payee: payee,
        notes: notes,
      );
    } catch (e) {
      debugPrint('VaultRepository insertTransaction error: $e');
      return false;
    }
  }

  Future<bool> removeTransaction(String id) async {
    try {
      return await deleteTransaction(id: id);
    } catch (e) {
      debugPrint('VaultRepository removeTransaction error: $e');
      return false;
    }
  }

  Future<bool> insertAccount({
    required String name,
    required String accountType,
    required int balanceCents,
    required String currency,
    required String subtitle,
  }) async {
    try {
      return await addAccount(
        name: name,
        accountType: accountType,
        balanceCents: balanceCents,
        currency: currency,
        subtitle: subtitle,
      );
    } catch (e) {
      debugPrint('VaultRepository insertAccount error: $e');
      return false;
    }
  }

  Future<bool> removeAccount(String id) async {
    try {
      return await deleteAccount(id: id);
    } catch (e) {
      debugPrint('VaultRepository removeAccount error: $e');
      return false;
    }
  }

  Future<bool> saveBudget({
    required String category,
    required int limitCents,
    String period = 'MONTHLY',
  }) async {
    try {
      return await addOrUpdateBudget(
        category: category,
        limitCents: limitCents,
        period: period,
      );
    } catch (e) {
      debugPrint('VaultRepository saveBudget error: $e');
      return false;
    }
  }

  Future<bool> removeBudget(String id) async {
    try {
      return await deleteBudget(id: id);
    } catch (e) {
      debugPrint('VaultRepository removeBudget error: $e');
      return false;
    }
  }
}
