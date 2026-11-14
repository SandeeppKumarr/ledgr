import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:expense_app/core/utils/currency_formatter.dart';
import 'package:expense_app/data/repositories/vault_repository.dart';

void main() {
  late Directory tempDir;
  late VaultRepository repo;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('ledgr_core_test_');
    repo = VaultRepository.forTesting(tempDir);
    await repo.init();
  });

  tearDown(() {
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  test('Derived balances and net worth include negative credit card', () async {
    final summary = await repo.fetchSummary();
    expect(summary, isNotNull);

    // Seed has 5 active accounts + 1 archived account
    expect(summary!.accounts.length, 5);
    expect(summary.allAccounts.length, 6);

    // Every active account has a derived balance; credit card should be negative
    final credit = summary.accounts.firstWhere((a) => a.accountType == 'CREDIT');
    final creditBal = summary.accountBalances[credit.id] ?? 0;
    expect(creditBal, lessThan(0));

    // Net worth = assets - liabilities (since credit balance is negative)
    expect(summary.totalAssetsCents, greaterThan(0));
    expect(summary.totalLiabilitiesCents, equals(creditBal.abs()));
    expect(
      summary.totalNetBalanceCents,
      equals(summary.totalAssetsCents - summary.totalLiabilitiesCents),
    );
  });

  test('CurrencyFormatter renders negative cents with leading minus sign', () {
    expect(CurrencyFormatter.formatCents(-342050), '-\$3,420.50');
    expect(CurrencyFormatter.formatCents(0), '\$0.00');
    expect(CurrencyFormatter.formatCents(12500, showSign: true), '+\$125.00');
  });

  test('Transfer create, edit, delete and self-transfer rejection', () async {
    final before = await repo.fetchSummary();
    final checking = before!.accounts.firstWhere((a) => a.accountType == 'BANK');
    final savings = before.accounts.firstWhere((a) => a.accountType == 'HIGH_YIELD');
    final initialChecking = before.accountBalances[checking.id]!;
    final initialSavings = before.accountBalances[savings.id]!;

    // Self-transfer must fail
    final badTransfer = await repo.createTransfer(
      fromAccountId: checking.id,
      toAccountId: checking.id,
      amountCents: 10000,
      notes: 'Invalid',
    );
    expect(badTransfer, isFalse);

    // Valid transfer of $500.00
    final ok = await repo.createTransfer(
      fromAccountId: checking.id,
      toAccountId: savings.id,
      amountCents: 50000,
      notes: 'Test transfer',
    );
    expect(ok, isTrue);

    final afterCreate = await repo.fetchSummary();
    expect(afterCreate!.accountBalances[checking.id], initialChecking - 50000);
    expect(afterCreate.accountBalances[savings.id], initialSavings + 50000);
    // Net worth unchanged by internal transfer
    expect(afterCreate.totalNetBalanceCents, before.totalNetBalanceCents);

    final tx = afterCreate.recentTransactions.firstWhere((t) => t.notes == 'Test transfer');
    expect(tx.txType, 'TRANSFER');
    expect(tx.toAccountId, savings.id);

    // Edit transfer to $250.00
    final edited = await repo.updateTransaction(
      id: tx.id,
      accountId: checking.id,
      toAccountId: savings.id,
      txType: 'TRANSFER',
      amountCents: 25000,
      category: 'Transfer',
      payee: '',
      notes: 'Test transfer edited',
    );
    expect(edited, isTrue);

    final afterEdit = await repo.fetchSummary();
    expect(afterEdit!.accountBalances[checking.id], initialChecking - 25000);
    expect(afterEdit.accountBalances[savings.id], initialSavings + 25000);

    // Delete transfer reverts both balances
    final deleted = await repo.removeTransaction(tx.id);
    expect(deleted, isTrue);

    final afterDelete = await repo.fetchSummary();
    expect(afterDelete!.accountBalances[checking.id], initialChecking);
    expect(afterDelete.accountBalances[savings.id], initialSavings);
  });

  test('Archiving account excludes it from totals while keeping history', () async {
    final before = await repo.fetchSummary();
    final cash = before!.accounts.firstWhere((a) => a.accountType == 'CASH');
    final cashBal = before.accountBalances[cash.id]!;

    // Add an expense on cash so we verify transaction count & preservation
    await repo.insertTransaction(
      accountId: cash.id,
      txType: 'EXPENSE',
      amountCents: 1500,
      category: 'Food',
      payee: 'Coffee Shop',
      notes: '',
    );

    final txCount = repo.countTransactionsForAccount(cash.id);
    expect(txCount, greaterThanOrEqualTo(1));

    final archived = await repo.removeAccount(cash.id);
    expect(archived, isTrue);

    final after = await repo.fetchSummary();
    expect(after!.accounts.any((a) => a.id == cash.id), isFalse);
    expect(after.allAccounts.any((a) => a.id == cash.id && a.isArchived), isTrue);
    expect(after.recentTransactions.any((t) => t.accountId == cash.id), isTrue);
    // Net worth drops by remaining cash balance (cashBal - 1500)
    expect(after.totalNetBalanceCents, before.totalNetBalanceCents - cashBal);
  });

  test('Account sortOrder persists across reload', () async {
    final before = await repo.fetchSummary();
    final firstId = before!.accounts[0].id;
    final secondId = before.accounts[1].id;

    await repo.reorderAccounts(0, 2);

    // Reload from same temp directory
    final reloaded = VaultRepository.forTesting(tempDir);
    await reloaded.init();
    final after = await reloaded.fetchSummary();

    expect(after!.accounts[0].id, secondId);
    expect(after.accounts[1].id, firstId);
  });

  test('Analytics timeframe selector filters 1M vs 6M', () async {
    final oneMonth = await repo.fetchSummary(analyticsPeriod: '1M');
    final sixMonths = await repo.fetchSummary(analyticsPeriod: '6M');

    expect(oneMonth!.analytics.monthlyCashflow.length, 1);
    expect(sixMonths!.analytics.monthlyCashflow.length, 6);
    expect(
      sixMonths.analytics.totalExpensesCents,
      greaterThanOrEqualTo(oneMonth.analytics.totalExpensesCents),
    );
  });

  test('20-item active account cap is enforced and archiving frees a slot', () async {
    final summary = await repo.fetchSummary();
    var count = summary!.accounts.length;
    while (count < 20) {
      final ok = await repo.insertAccount(
        name: 'Extra $count',
        accountType: 'CASH',
        openingBalanceCents: 1000,
        currency: 'USD',
        subtitle: 'Cash',
        colorValue: 0xFF00D2FF,
      );
      expect(ok, isTrue);
      count++;
    }

    // 21st active account must be rejected
    final rejected = await repo.insertAccount(
      name: 'Over Cap',
      accountType: 'CASH',
      openingBalanceCents: 1000,
      currency: 'USD',
      subtitle: 'Cash',
      colorValue: 0xFF00D2FF,
    );
    expect(rejected, isFalse);

    // Archive one -> now 19 active -> 1 more succeeds
    final after = await repo.fetchSummary();
    await repo.removeAccount(after!.accounts.last.id);
    final allowed = await repo.insertAccount(
      name: 'Replacement',
      accountType: 'CASH',
      openingBalanceCents: 1000,
      currency: 'USD',
      subtitle: 'Cash',
      colorValue: 0xFF00D2FF,
    );
    expect(allowed, isTrue);
  });
}
