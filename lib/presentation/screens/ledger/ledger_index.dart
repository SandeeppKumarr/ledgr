import 'package:flutter/material.dart' show DateTimeRange;

import '../../../data/repositories/vault_repository.dart';
import '../../../domain/models/models.dart';

/// One index per immutable vault snapshot. Searchable text is built only
/// when a query needs it, then reused as the user types.
class LedgerIndex {
  LedgerIndex(this.transactions, this.accounts);

  final List<Transaction> transactions;
  final Map<String, Account> accounts;
  final _searchText = <String, String>{};
  final _categories = <String, String>{};
  (String, String, DateTimeRange?)? _lastFilter;
  LedgerResults? _lastResults;

  String _text(Transaction tx) => _searchText[tx.id] ??= [
    tx.payee,
    tx.category,
    tx.notes,
    accounts[tx.accountId]?.name ?? '',
    accounts[tx.toAccountId]?.name ?? '',
  ].join(' ').toLowerCase();

  String _category(String value) => _categories[value] ??= value.isEmpty
      ? 'general'
      : VaultRepository.stripLeadingEmoji(value).toLowerCase();

  LedgerResults filter(String type, String query, DateTimeRange? range) {
    final key = (type, query.trim().toLowerCase(), range);
    if (_lastFilter == key) return _lastResults!;

    final expectedType = switch (type) {
      'Expenses' => 'EXPENSE',
      'Income' => 'INCOME',
      'Transfers' => 'TRANSFER',
      _ => null,
    };
    final start = range?.start;
    final end = range?.end;
    final from = start == null
        ? null
        : DateTime(start.year, start.month, start.day).millisecondsSinceEpoch;
    // Next local midnight handles DST and includes the entire end date.
    final until = end == null
        ? null
        : DateTime(end.year, end.month, end.day + 1).millisecondsSinceEpoch;
    // Drill-downs match a whole field so a similarly named payee or note
    // cannot inflate a budget or analytics total.
    const categoryPrefix = 'category:';
    const payeePrefix = 'payee:';
    final category = key.$2.startsWith(categoryPrefix)
        ? VaultRepository.stripLeadingEmoji(
            key.$2.substring(categoryPrefix.length),
          )
        : null;
    final payee = key.$2.startsWith(payeePrefix)
        ? key.$2.substring(payeePrefix.length).trim()
        : null;
    final terms = key.$2.isEmpty || category != null || payee != null
        ? const <String>[]
        : key.$2.split(RegExp(r'\s+'));
    final all = expectedType == null && range == null && key.$2.isEmpty;
    final matches = all ? transactions : <Transaction>[];
    var total = 0;
    for (final tx in transactions) {
      if (expectedType != null && tx.txType != expectedType) continue;
      if (from != null && tx.timestampMs < from) continue;
      if (until != null && tx.timestampMs >= until) continue;
      if (category != null && _category(tx.category) != category) continue;
      if (payee != null) {
        final name = tx.payee.trim();
        final merchant = name.isEmpty
            ? _category(tx.category)
            : name.toLowerCase();
        if (merchant != payee) continue;
      }
      if (terms.isNotEmpty && !terms.every(_text(tx).contains)) continue;
      if (!all) matches.add(tx);
      // Transfers move money between accounts without changing net worth.
      total += switch (tx.txType) {
        'INCOME' => tx.amountCents,
        'EXPENSE' => -tx.amountCents,
        'TRANSFER' when expectedType == 'TRANSFER' => tx.amountCents,
        _ => 0,
      };
    }
    _lastFilter = key;
    return _lastResults = LedgerResults(matches, total);
  }
}

class LedgerResults {
  const LedgerResults(this.transactions, this.totalCents);
  final List<Transaction> transactions;
  final int totalCents;
}
