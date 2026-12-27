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

// ============================================================================
// Recurring Payments / Subscriptions
// ============================================================================

class RecurringRule {
  final String id;
  final String title;
  final int amountCents;
  final String txType; // "EXPENSE" | "INCOME"
  final String category;
  final String accountId;
  final String frequency; // "DAILY" | "WEEKLY" | "MONTHLY" | "YEARLY"
  final int nextDueMs;
  final bool isActive;
  final String note;
  final int? lastPaidMs;
  final String? lastPaidTxId;
  final int? previousDueMs;

  const RecurringRule({
    required this.id,
    required this.title,
    required this.amountCents,
    required this.txType,
    required this.category,
    required this.accountId,
    required this.frequency,
    required this.nextDueMs,
    this.isActive = true,
    this.note = '',
    this.lastPaidMs,
    this.lastPaidTxId,
    this.previousDueMs,
  });

  bool get canUnmarkPaid => lastPaidTxId != null && previousDueMs != null;

  bool get isIncome => txType.toUpperCase() == 'INCOME';

  int get monthlyEquivalentCents {
    switch (frequency.toUpperCase()) {
      case 'DAILY':
        return (amountCents * 30.4375).round();
      case 'WEEKLY':
        return (amountCents * 52 / 12).round();
      case 'YEARLY':
        return (amountCents / 12).round();
      case 'MONTHLY':
      default:
        return amountCents;
    }
  }

  int daysUntilDue([DateTime? now]) {
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final due = DateTime.fromMillisecondsSinceEpoch(nextDueMs);
    final dueDay = DateTime(due.year, due.month, due.day);
    return dueDay.difference(today).inDays;
  }

  String get frequencyLabel {
    switch (frequency.toUpperCase()) {
      case 'DAILY':
        return 'Daily';
      case 'WEEKLY':
        return 'Weekly';
      case 'YEARLY':
        return 'Yearly';
      case 'MONTHLY':
      default:
        return 'Monthly';
    }
  }

  /// Calendar-safe next-cycle calculation (clamps Jan 31 -> Feb 28/29).
  static int advanceDueMs(int currentMs, String frequency) {
    final dt = DateTime.fromMillisecondsSinceEpoch(currentMs);
    switch (frequency.toUpperCase()) {
      case 'DAILY':
        return DateTime(dt.year, dt.month, dt.day + 1, dt.hour, dt.minute)
            .millisecondsSinceEpoch;
      case 'WEEKLY':
        return DateTime(dt.year, dt.month, dt.day + 7, dt.hour, dt.minute)
            .millisecondsSinceEpoch;
      case 'YEARLY':
        final targetYear = dt.year + 1;
        final maxDay = DateTime(targetYear, dt.month + 1, 0).day;
        final clampedDay = dt.day > maxDay ? maxDay : dt.day;
        return DateTime(targetYear, dt.month, clampedDay, dt.hour, dt.minute)
            .millisecondsSinceEpoch;
      case 'MONTHLY':
      default:
        final nextMonth = dt.month + 1;
        final targetYear = dt.year + (nextMonth > 12 ? 1 : 0);
        final targetMonth = nextMonth > 12 ? nextMonth - 12 : nextMonth;
        final maxDay = DateTime(targetYear, targetMonth + 1, 0).day;
        final clampedDay = dt.day > maxDay ? maxDay : dt.day;
        return DateTime(targetYear, targetMonth, clampedDay, dt.hour, dt.minute)
            .millisecondsSinceEpoch;
    }
  }

  RecurringRule copyWith({
    String? id,
    String? title,
    int? amountCents,
    String? txType,
    String? category,
    String? accountId,
    String? frequency,
    int? nextDueMs,
    bool? isActive,
    String? note,
    int? lastPaidMs,
    String? lastPaidTxId,
    int? previousDueMs,
    bool clearLastPaid = false,
  }) {
    return RecurringRule(
      id: id ?? this.id,
      title: title ?? this.title,
      amountCents: amountCents ?? this.amountCents,
      txType: txType ?? this.txType,
      category: category ?? this.category,
      accountId: accountId ?? this.accountId,
      frequency: frequency ?? this.frequency,
      nextDueMs: nextDueMs ?? this.nextDueMs,
      isActive: isActive ?? this.isActive,
      note: note ?? this.note,
      lastPaidMs: clearLastPaid ? null : (lastPaidMs ?? this.lastPaidMs),
      lastPaidTxId: clearLastPaid ? null : (lastPaidTxId ?? this.lastPaidTxId),
      previousDueMs:
          clearLastPaid ? null : (previousDueMs ?? this.previousDueMs),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'amountCents': amountCents,
        'txType': txType,
        'category': category,
        'accountId': accountId,
        'frequency': frequency,
        'nextDueMs': nextDueMs,
        'isActive': isActive,
        'note': note,
        'lastPaidMs': lastPaidMs,
        'lastPaidTxId': lastPaidTxId,
        'previousDueMs': previousDueMs,
      };

  factory RecurringRule.fromJson(Map<String, dynamic> json) => RecurringRule(
        id: json['id'] as String,
        title: json['title'] as String? ?? 'Recurring Entry',
        amountCents: json['amountCents'] as int? ?? 0,
        txType: json['txType'] as String? ?? 'EXPENSE',
        category: json['category'] as String? ?? 'General',
        accountId: json['accountId'] as String? ?? '',
        frequency: json['frequency'] as String? ?? 'MONTHLY',
        nextDueMs: json['nextDueMs'] as int? ??
            DateTime.now().millisecondsSinceEpoch,
        isActive: json['isActive'] as bool? ?? true,
        note: json['note'] as String? ?? '',
        lastPaidMs: json['lastPaidMs'] as int?,
        lastPaidTxId: json['lastPaidTxId'] as String?,
        previousDueMs: json['previousDueMs'] as int?,
      );
}

// ============================================================================
// Bill Split & IOUs
// ============================================================================

class SplitShare {
  final String personName;
  final int amountCents;
  final bool isSettled;
  final int? settledAtMs;

  const SplitShare({
    required this.personName,
    required this.amountCents,
    this.isSettled = false,
    this.settledAtMs,
  });

  SplitShare copyWith({
    String? personName,
    int? amountCents,
    bool? isSettled,
    int? settledAtMs,
  }) {
    return SplitShare(
      personName: personName ?? this.personName,
      amountCents: amountCents ?? this.amountCents,
      isSettled: isSettled ?? this.isSettled,
      settledAtMs: settledAtMs ?? this.settledAtMs,
    );
  }

  Map<String, dynamic> toJson() => {
        'personName': personName,
        'amountCents': amountCents,
        'isSettled': isSettled,
        'settledAtMs': settledAtMs,
      };

  factory SplitShare.fromJson(Map<String, dynamic> json) => SplitShare(
        personName: json['personName'] as String? ?? 'Friend',
        amountCents: json['amountCents'] as int? ?? 0,
        isSettled: json['isSettled'] as bool? ?? false,
        settledAtMs: json['settledAtMs'] as int?,
      );
}

class SplitEntry {
  final String id;
  final String title;
  final int totalCents;
  final bool paidByMe;
  final String payerName; // Used when paidByMe == false
  final int dateMs;
  final String category;
  final String note;
  final String? accountId;
  final List<SplitShare> shares; // Only the counter-parties (who owes/is owed)

  const SplitEntry({
    required this.id,
    required this.title,
    required this.totalCents,
    required this.paidByMe,
    this.payerName = '',
    required this.dateMs,
    this.category = 'Dining',
    this.note = '',
    this.accountId,
    required this.shares,
  });

  bool get isFullySettled =>
      shares.isEmpty || shares.every((s) => s.isSettled);

  int get settledCount => shares.where((s) => s.isSettled).length;

  int get unsettledCents => shares
      .where((s) => !s.isSettled)
      .fold<int>(0, (sum, s) => sum + s.amountCents);

  /// Penny-perfect equal split across [participantCount] (including "You").
  /// Returns the share for each person, distributing remainder pennies cleanly.
  static List<int> distributeEqual(int totalCents, int participantCount) {
    if (participantCount <= 0) return const [];
    final base = totalCents ~/ participantCount;
    final remainder = totalCents % participantCount;
    return List<int>.generate(
      participantCount,
      (i) => i < remainder ? base + 1 : base,
    );
  }

  SplitEntry copyWith({
    String? id,
    String? title,
    int? totalCents,
    bool? paidByMe,
    String? payerName,
    int? dateMs,
    String? category,
    String? note,
    String? accountId,
    List<SplitShare>? shares,
  }) {
    return SplitEntry(
      id: id ?? this.id,
      title: title ?? this.title,
      totalCents: totalCents ?? this.totalCents,
      paidByMe: paidByMe ?? this.paidByMe,
      payerName: payerName ?? this.payerName,
      dateMs: dateMs ?? this.dateMs,
      category: category ?? this.category,
      note: note ?? this.note,
      accountId: accountId ?? this.accountId,
      shares: shares ?? this.shares,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'totalCents': totalCents,
        'paidByMe': paidByMe,
        'payerName': payerName,
        'dateMs': dateMs,
        'category': category,
        'note': note,
        'accountId': accountId,
        'shares': shares.map((s) => s.toJson()).toList(),
      };

  factory SplitEntry.fromJson(Map<String, dynamic> json) => SplitEntry(
        id: json['id'] as String,
        title: json['title'] as String? ?? 'Shared Expense',
        totalCents: json['totalCents'] as int? ?? 0,
        paidByMe: json['paidByMe'] as bool? ?? true,
        payerName: json['payerName'] as String? ?? '',
        dateMs: json['dateMs'] as int? ??
            DateTime.now().millisecondsSinceEpoch,
        category: json['category'] as String? ?? 'Dining',
        note: json['note'] as String? ?? '',
        accountId: json['accountId'] as String?,
        shares: (json['shares'] as List? ?? const [])
            .map((e) => SplitShare.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

// ============================================================================
// Savings Goals (integrated in Budgets tab)
// ============================================================================

class GoalContribution {
  final String id;
  final int amountCents;
  final int timestampMs;
  final String? accountId;
  final String note;
  final bool isWithdrawal;

  const GoalContribution({
    required this.id,
    required this.amountCents,
    required this.timestampMs,
    this.accountId,
    this.note = '',
    this.isWithdrawal = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'amountCents': amountCents,
        'timestampMs': timestampMs,
        'accountId': accountId,
        'note': note,
        'isWithdrawal': isWithdrawal,
      };

  factory GoalContribution.fromJson(Map<String, dynamic> json) =>
      GoalContribution(
        id: json['id'] as String,
        amountCents: json['amountCents'] as int? ?? 0,
        timestampMs: json['timestampMs'] as int? ??
            DateTime.now().millisecondsSinceEpoch,
        accountId: json['accountId'] as String?,
        note: json['note'] as String? ?? '',
        isWithdrawal: json['isWithdrawal'] as bool? ?? false,
      );
}

class SavingsGoal {
  final String id;
  final String name;
  final int targetCents;
  final int currentCents;
  final int? targetDateMs;
  final int colorValue;
  final String iconKey; // "shield", "flight", "laptop", "home", "car", "school", "star", "savings"
  final String? linkedAccountId;
  final String note;
  final int createdAtMs;
  final List<GoalContribution> contributions;

  const SavingsGoal({
    required this.id,
    required this.name,
    required this.targetCents,
    this.currentCents = 0,
    this.targetDateMs,
    this.colorValue = 0xFF10B981,
    this.iconKey = 'savings',
    this.linkedAccountId,
    this.note = '',
    required this.createdAtMs,
    this.contributions = const [],
  });

  double get progress => targetCents <= 0
      ? 0.0
      : (currentCents / targetCents).clamp(0.0, 1.0);

  int get remainingCents =>
      targetCents > currentCents ? targetCents - currentCents : 0;

  bool get isCompleted => targetCents > 0 && currentCents >= targetCents;

  int? daysRemaining([DateTime? now]) {
    if (targetDateMs == null) return null;
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final tgt = DateTime.fromMillisecondsSinceEpoch(targetDateMs!);
    final tgtDay = DateTime(tgt.year, tgt.month, tgt.day);
    return tgtDay.difference(today).inDays;
  }

  /// Monthly contribution required to reach [targetCents] by [targetDateMs].
  int? requiredMonthlyCents([DateTime? now]) {
    if (isCompleted || targetDateMs == null) return null;
    final days = daysRemaining(now);
    if (days == null || days <= 0) return remainingCents;
    final months = (days / 30.4375).clamp(1.0 / 30.0, 1200.0);
    return (remainingCents / (months < 1.0 ? 1.0 : months)).ceil();
  }

  SavingsGoal copyWith({
    String? id,
    String? name,
    int? targetCents,
    int? currentCents,
    int? targetDateMs,
    bool clearTargetDate = false,
    int? colorValue,
    String? iconKey,
    String? linkedAccountId,
    String? note,
    int? createdAtMs,
    List<GoalContribution>? contributions,
  }) {
    return SavingsGoal(
      id: id ?? this.id,
      name: name ?? this.name,
      targetCents: targetCents ?? this.targetCents,
      currentCents: currentCents ?? this.currentCents,
      targetDateMs: clearTargetDate ? null : (targetDateMs ?? this.targetDateMs),
      colorValue: colorValue ?? this.colorValue,
      iconKey: iconKey ?? this.iconKey,
      linkedAccountId: linkedAccountId ?? this.linkedAccountId,
      note: note ?? this.note,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      contributions: contributions ?? this.contributions,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'targetCents': targetCents,
        'currentCents': currentCents,
        'targetDateMs': targetDateMs,
        'colorValue': colorValue,
        'iconKey': iconKey,
        'linkedAccountId': linkedAccountId,
        'note': note,
        'createdAtMs': createdAtMs,
        'contributions': contributions.map((c) => c.toJson()).toList(),
      };

  factory SavingsGoal.fromJson(Map<String, dynamic> json) => SavingsGoal(
        id: json['id'] as String,
        name: json['name'] as String? ?? 'Savings Goal',
        targetCents: json['targetCents'] as int? ?? 0,
        currentCents: json['currentCents'] as int? ?? 0,
        targetDateMs: json['targetDateMs'] as int?,
        colorValue: json['colorValue'] as int? ?? 0xFF10B981,
        iconKey: json['iconKey'] as String? ?? 'savings',
        linkedAccountId: json['linkedAccountId'] as String?,
        note: json['note'] as String? ?? '',
        createdAtMs: json['createdAtMs'] as int? ??
            DateTime.now().millisecondsSinceEpoch,
        contributions: (json['contributions'] as List? ?? const [])
            .map((e) => GoalContribution.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
