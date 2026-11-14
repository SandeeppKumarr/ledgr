class Account {
  final String id;
  final String name;
  final String accountType; // "BANK", "HIGH_YIELD", "CREDIT", "HARDWARE", "CASH"
  final int balanceCents;
  final String currency;
  final String subtitle;
  final int colorValue;

  const Account({
    required this.id,
    required this.name,
    required this.accountType,
    required this.balanceCents,
    required this.currency,
    required this.subtitle,
    required this.colorValue,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'accountType': accountType,
        'balanceCents': balanceCents,
        'currency': currency,
        'subtitle': subtitle,
        'colorValue': colorValue,
      };

  factory Account.fromJson(Map<String, dynamic> json) => Account(
        id: json['id'] as String,
        name: json['name'] as String,
        accountType: json['accountType'] as String,
        balanceCents: json['balanceCents'] as int,
        currency: json['currency'] as String? ?? 'USD',
        subtitle: json['subtitle'] as String? ?? '',
        colorValue: json['colorValue'] as int,
      );
}

class Transaction {
  final String id;
  final String accountId;
  final String txType; // "EXPENSE", "INCOME", "TRANSFER"
  final int amountCents;
  final String category;
  final String payee;
  final String notes;
  final int timestampMs;

  const Transaction({
    required this.id,
    required this.accountId,
    required this.txType,
    required this.amountCents,
    required this.category,
    required this.payee,
    required this.notes,
    required this.timestampMs,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'accountId': accountId,
        'txType': txType,
        'amountCents': amountCents,
        'category': category,
        'payee': payee,
        'notes': notes,
        'timestampMs': timestampMs,
      };

  factory Transaction.fromJson(Map<String, dynamic> json) => Transaction(
        id: json['id'] as String,
        accountId: json['accountId'] as String,
        txType: json['txType'] as String,
        amountCents: json['amountCents'] as int,
        category: json['category'] as String,
        payee: json['payee'] as String,
        notes: json['notes'] as String? ?? '',
        timestampMs: json['timestampMs'] as int,
      );
}

class Budget {
  final String id;
  final String category;
  final int limitCents;
  final int spentCents;
  final String period;

  const Budget({
    required this.id,
    required this.category,
    required this.limitCents,
    required this.spentCents,
    required this.period,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category,
        'limitCents': limitCents,
        'spentCents': spentCents,
        'period': period,
      };

  factory Budget.fromJson(Map<String, dynamic> json) => Budget(
        id: json['id'] as String,
        category: json['category'] as String,
        limitCents: json['limitCents'] as int,
        spentCents: json['spentCents'] as int? ?? 0,
        period: json['period'] as String? ?? 'MONTHLY',
      );
}

class CategoryBreakdown {
  final String category;
  final int totalCents;
  final double percentage;

  const CategoryBreakdown({
    required this.category,
    required this.totalCents,
    required this.percentage,
  });
}

class MonthlyCashflow {
  final String monthName;
  final int incomeCents;
  final int expenseCents;

  const MonthlyCashflow({
    required this.monthName,
    required this.incomeCents,
    required this.expenseCents,
  });
}

class AnalyticsSummary {
  final int totalExpensesCents;
  final int totalIncomeCents;
  final List<CategoryBreakdown> categoryBreakdown;
  final List<MonthlyCashflow> monthlyCashflow;

  const AnalyticsSummary({
    required this.totalExpensesCents,
    required this.totalIncomeCents,
    required this.categoryBreakdown,
    required this.monthlyCashflow,
  });
}

class FinancialSummary {
  final int totalNetBalanceCents;
  final int monthlyIncomeCents;
  final int monthlyExpensesCents;
  final int savingsRatePct;
  final List<Account> accounts;
  final List<Transaction> recentTransactions;
  final List<Budget> budgets;
  final AnalyticsSummary analytics;

  const FinancialSummary({
    required this.totalNetBalanceCents,
    required this.monthlyIncomeCents,
    required this.monthlyExpensesCents,
    required this.savingsRatePct,
    required this.accounts,
    required this.recentTransactions,
    required this.budgets,
    required this.analytics,
  });
}
