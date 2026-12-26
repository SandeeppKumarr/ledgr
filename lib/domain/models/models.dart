class Account {
  final String id;
  final String name;
  final String accountType; // "BANK", "HIGH_YIELD", "CREDIT", "CASH", "INVESTMENT"
  final int openingBalanceCents;
  final String currency;
  final int colorValue;
  final int sortOrder;
  final bool isArchived;
  final int? archivedAtMs;

  const Account({
    required this.id,
    required this.name,
    required this.accountType,
    required this.openingBalanceCents,
    required this.currency,
    required this.colorValue,
    required this.sortOrder,
    this.isArchived = false,
    this.archivedAtMs,
  });

  Account copyWith({
    String? id,
    String? name,
    String? accountType,
    int? openingBalanceCents,
    String? currency,
    int? colorValue,
    int? sortOrder,
    bool? isArchived,
    int? archivedAtMs,
  }) {
    return Account(
      id: id ?? this.id,
      name: name ?? this.name,
      accountType: accountType ?? this.accountType,
      openingBalanceCents: openingBalanceCents ?? this.openingBalanceCents,
      currency: currency ?? this.currency,
      colorValue: colorValue ?? this.colorValue,
      sortOrder: sortOrder ?? this.sortOrder,
      isArchived: isArchived ?? this.isArchived,
      archivedAtMs: archivedAtMs ?? this.archivedAtMs,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'accountType': accountType,
        'openingBalanceCents': openingBalanceCents,
        'currency': currency,
        'colorValue': colorValue,
        'sortOrder': sortOrder,
        'isArchived': isArchived,
        'archivedAtMs': archivedAtMs,
      };

  factory Account.fromJson(Map<String, dynamic> json) => Account(
        id: json['id'] as String,
        name: json['name'] as String,
        accountType: json['accountType'] as String,
        openingBalanceCents: json['openingBalanceCents'] as int,
        currency: json['currency'] as String? ?? 'USD',
        colorValue: json['colorValue'] as int,
        sortOrder: json['sortOrder'] as int? ?? 0,
        isArchived: json['isArchived'] as bool? ?? false,
        archivedAtMs: json['archivedAtMs'] as int?,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Account &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          accountType == other.accountType &&
          openingBalanceCents == other.openingBalanceCents &&
          currency == other.currency &&
          colorValue == other.colorValue &&
          sortOrder == other.sortOrder &&
          isArchived == other.isArchived &&
          archivedAtMs == other.archivedAtMs;

  @override
  int get hashCode => Object.hash(
        id,
        name,
        accountType,
        openingBalanceCents,
        currency,
        colorValue,
        sortOrder,
        isArchived,
        archivedAtMs,
      );
}

class Transaction {
  final String id;
  final String accountId;
  final String? toAccountId; // Required when txType == "TRANSFER"
  final String txType; // "EXPENSE", "INCOME", "TRANSFER"
  final int amountCents;
  final String category;
  final String payee;
  final String notes;
  final int timestampMs;

  const Transaction({
    required this.id,
    required this.accountId,
    this.toAccountId,
    required this.txType,
    required this.amountCents,
    required this.category,
    required this.payee,
    required this.notes,
    required this.timestampMs,
  });

  Transaction copyWith({
    String? id,
    String? accountId,
    String? toAccountId,
    String? txType,
    int? amountCents,
    String? category,
    String? payee,
    String? notes,
    int? timestampMs,
  }) {
    return Transaction(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      toAccountId: toAccountId ?? this.toAccountId,
      txType: txType ?? this.txType,
      amountCents: amountCents ?? this.amountCents,
      category: category ?? this.category,
      payee: payee ?? this.payee,
      notes: notes ?? this.notes,
      timestampMs: timestampMs ?? this.timestampMs,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'accountId': accountId,
        'toAccountId': toAccountId,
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
        toAccountId: json['toAccountId'] as String?,
        txType: json['txType'] as String,
        amountCents: json['amountCents'] as int,
        category: json['category'] as String,
        payee: json['payee'] as String,
        notes: json['notes'] as String? ?? '',
        timestampMs: json['timestampMs'] as int,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Transaction &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          accountId == other.accountId &&
          toAccountId == other.toAccountId &&
          txType == other.txType &&
          amountCents == other.amountCents &&
          category == other.category &&
          payee == other.payee &&
          notes == other.notes &&
          timestampMs == other.timestampMs;

  @override
  int get hashCode => Object.hash(
        id,
        accountId,
        toAccountId,
        txType,
        amountCents,
        category,
        payee,
        notes,
        timestampMs,
      );
}

class Budget {
  final String id;
  final String name;
  final String category;
  final int limitCents;
  final int spentCents;
  final String period;

  const Budget({
    required this.id,
    this.name = '',
    required this.category,
    required this.limitCents,
    required this.spentCents,
    required this.period,
  });

  Budget copyWith({
    String? id,
    String? name,
    String? category,
    int? limitCents,
    int? spentCents,
    String? period,
  }) {
    return Budget(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      limitCents: limitCents ?? this.limitCents,
      spentCents: spentCents ?? this.spentCents,
      period: period ?? this.period,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category,
        'limitCents': limitCents,
        'spentCents': spentCents,
        'period': period,
      };

  factory Budget.fromJson(Map<String, dynamic> json) => Budget(
        id: json['id'] as String,
        name: json['name'] as String? ?? '',
        category: json['category'] as String,
        limitCents: json['limitCents'] as int,
        spentCents: json['spentCents'] as int? ?? 0,
        period: json['period'] as String? ?? 'MONTHLY',
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Budget &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          category == other.category &&
          limitCents == other.limitCents &&
          spentCents == other.spentCents &&
          period == other.period;

  @override
  int get hashCode =>
      Object.hash(id, name, category, limitCents, spentCents, period);
}

class CategoryBreakdown {
  final String category;
  final int totalCents;
  final double percentage;
  final int txCount;

  const CategoryBreakdown({
    required this.category,
    required this.totalCents,
    required this.percentage,
    this.txCount = 0,
  });
}

class MerchantSummary {
  final String name;
  final int totalCents;
  final int txCount;
  final double percentage;
  final String category;

  const MerchantSummary({
    required this.name,
    required this.totalCents,
    required this.txCount,
    required this.percentage,
    required this.category,
  });
}

class UnbudgetedCategorySpend {
  final String category;
  final int spentCents;

  const UnbudgetedCategorySpend({
    required this.category,
    required this.spentCents,
  });
}

class MonthlyCashflow {
  final String monthName;
  final int incomeCents;
  final int expenseCents;

  int get netCents => incomeCents - expenseCents;

  const MonthlyCashflow({
    required this.monthName,
    required this.incomeCents,
    required this.expenseCents,
  });
}

class AnalyticsSummary {
  final int totalExpensesCents;
  final int totalIncomeCents;
  final int txCount;
  final int avgDailySpendCents;
  final int avgMonthlyExpenseCents;
  final int savingsRatePct;
  final List<CategoryBreakdown> categoryBreakdown;
  final List<MonthlyCashflow> monthlyCashflow;
  final List<MerchantSummary> topMerchants;
  final Transaction? largestExpense;

  int get netCashflowCents => totalIncomeCents - totalExpensesCents;

  const AnalyticsSummary({
    required this.totalExpensesCents,
    required this.totalIncomeCents,
    this.txCount = 0,
    this.avgDailySpendCents = 0,
    this.avgMonthlyExpenseCents = 0,
    this.savingsRatePct = 0,
    required this.categoryBreakdown,
    required this.monthlyCashflow,
    this.topMerchants = const [],
    this.largestExpense,
  });
}

class FinancialSummary {
  final int totalAssetsCents;
  final int totalLiabilitiesCents;
  final int totalNetBalanceCents;
  final int monthlyIncomeCents;
  final int monthlyExpensesCents;
  final int todayIncomeCents;
  final int todayExpensesCents;
  final int allTimeIncomeCents;
  final int allTimeExpensesCents;
  final int savingsRatePct;
  final List<Account> accounts; // Active (non-archived) accounts in sortOrder
  final List<Account> allAccounts; // Including archived for historical lookups
  final Map<String, Account> accountsById; // O(1) account lookup source of truth
  final Map<String, int> accountBalances; // accountId -> derived balanceCents
  final List<Transaction> recentTransactions;
  final List<Budget> budgets;
  final List<UnbudgetedCategorySpend> unbudgetedSpends;
  final AnalyticsSummary analytics;

  const FinancialSummary({
    required this.totalAssetsCents,
    required this.totalLiabilitiesCents,
    required this.totalNetBalanceCents,
    required this.monthlyIncomeCents,
    required this.monthlyExpensesCents,
    required this.todayIncomeCents,
    required this.todayExpensesCents,
    required this.allTimeIncomeCents,
    required this.allTimeExpensesCents,
    required this.savingsRatePct,
    required this.accounts,
    required this.allAccounts,
    required this.accountsById,
    required this.accountBalances,
    required this.recentTransactions,
    required this.budgets,
    this.unbudgetedSpends = const [],
    required this.analytics,
  });

  FinancialSummary copyWith({
    int? totalAssetsCents,
    int? totalLiabilitiesCents,
    int? totalNetBalanceCents,
    int? monthlyIncomeCents,
    int? monthlyExpensesCents,
    int? todayIncomeCents,
    int? todayExpensesCents,
    int? allTimeIncomeCents,
    int? allTimeExpensesCents,
    int? savingsRatePct,
    List<Account>? accounts,
    List<Account>? allAccounts,
    Map<String, Account>? accountsById,
    Map<String, int>? accountBalances,
    List<Transaction>? recentTransactions,
    List<Budget>? budgets,
    List<UnbudgetedCategorySpend>? unbudgetedSpends,
    AnalyticsSummary? analytics,
  }) {
    return FinancialSummary(
      totalAssetsCents: totalAssetsCents ?? this.totalAssetsCents,
      totalLiabilitiesCents: totalLiabilitiesCents ?? this.totalLiabilitiesCents,
      totalNetBalanceCents: totalNetBalanceCents ?? this.totalNetBalanceCents,
      monthlyIncomeCents: monthlyIncomeCents ?? this.monthlyIncomeCents,
      monthlyExpensesCents: monthlyExpensesCents ?? this.monthlyExpensesCents,
      todayIncomeCents: todayIncomeCents ?? this.todayIncomeCents,
      todayExpensesCents: todayExpensesCents ?? this.todayExpensesCents,
      allTimeIncomeCents: allTimeIncomeCents ?? this.allTimeIncomeCents,
      allTimeExpensesCents: allTimeExpensesCents ?? this.allTimeExpensesCents,
      savingsRatePct: savingsRatePct ?? this.savingsRatePct,
      accounts: accounts ?? this.accounts,
      allAccounts: allAccounts ?? this.allAccounts,
      accountsById: accountsById ?? this.accountsById,
      accountBalances: accountBalances ?? this.accountBalances,
      recentTransactions: recentTransactions ?? this.recentTransactions,
      budgets: budgets ?? this.budgets,
      unbudgetedSpends: unbudgetedSpends ?? this.unbudgetedSpends,
      analytics: analytics ?? this.analytics,
    );
  }
}
