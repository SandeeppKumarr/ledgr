use parking_lot::Mutex;
use rusqlite::{params, Connection};
use serde::{Deserialize, Serialize};
use std::sync::OnceLock;
use uuid::Uuid;

static DB: OnceLock<Mutex<Connection>> = OnceLock::new();

#[derive(Serialize, Deserialize, Clone, Debug)]
pub struct Account {
    pub id: String,
    pub name: String,
    pub account_type: String, // "BANK", "HIGH_YIELD", "CREDIT", "HARDWARE", "CASH"
    pub balance_cents: i64,
    pub currency: String,
    pub subtitle: String,
}

#[derive(Serialize, Deserialize, Clone, Debug)]
pub struct Transaction {
    pub id: String,
    pub account_id: String,
    pub tx_type: String, // "EXPENSE", "INCOME", "TRANSFER"
    pub amount_cents: i64,
    pub category: String,
    pub payee: String,
    pub notes: String,
    pub timestamp_ms: i64,
}

#[derive(Serialize, Deserialize, Clone, Debug)]
pub struct Budget {
    pub id: String,
    pub category: String,
    pub limit_cents: i64,
    pub spent_cents: i64,
    pub period: String,
}

#[derive(Serialize, Deserialize, Clone, Debug)]
pub struct CategoryBreakdown {
    pub category: String,
    pub total_cents: i64,
    pub percentage: f64,
}

#[derive(Serialize, Deserialize, Clone, Debug)]
pub struct MonthlyCashflow {
    pub month_name: String,
    pub income_cents: i64,
    pub expense_cents: i64,
}

#[derive(Serialize, Deserialize, Clone, Debug)]
pub struct AnalyticsSummary {
    pub total_expenses_cents: i64,
    pub total_income_cents: i64,
    pub category_breakdown: Vec<CategoryBreakdown>,
    pub monthly_cashflow: Vec<MonthlyCashflow>,
}

#[derive(Serialize, Deserialize, Clone, Debug)]
pub struct FinancialSummary {
    pub total_net_balance_cents: i64,
    pub monthly_income_cents: i64,
    pub monthly_expenses_cents: i64,
    pub savings_rate_pct: i32,
    pub accounts: Vec<Account>,
    pub recent_transactions: Vec<Transaction>,
    pub budgets: Vec<Budget>,
    pub analytics: AnalyticsSummary,
}

pub fn init_vault(db_path: String) -> bool {
    let conn = match Connection::open(&db_path) {
        Ok(c) => c,
        Err(_) => return false,
    };

    let _ = conn.execute_batch(
        r#"
        PRAGMA journal_mode = WAL;
        PRAGMA foreign_keys = ON;

        CREATE TABLE IF NOT EXISTS accounts (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            account_type TEXT NOT NULL,
            balance_cents INTEGER NOT NULL,
            currency TEXT NOT NULL DEFAULT 'USD',
            subtitle TEXT NOT NULL
        );

        CREATE TABLE IF NOT EXISTS transactions (
            id TEXT PRIMARY KEY,
            account_id TEXT NOT NULL,
            tx_type TEXT NOT NULL,
            amount_cents INTEGER NOT NULL,
            category TEXT NOT NULL,
            payee TEXT NOT NULL,
            notes TEXT,
            timestamp_ms INTEGER NOT NULL,
            FOREIGN KEY (account_id) REFERENCES accounts(id) ON DELETE CASCADE
        );

        CREATE TABLE IF NOT EXISTS budgets (
            id TEXT PRIMARY KEY,
            category TEXT NOT NULL UNIQUE,
            limit_cents INTEGER NOT NULL,
            period TEXT NOT NULL DEFAULT 'MONTHLY'
        );
        "#,
    );

    // Initial default seed only if database is completely empty
    let account_count: i64 = conn
        .query_row("SELECT COUNT(*) FROM accounts", [], |r| r.get(0))
        .unwrap_or(0);

    if account_count == 0 {
        let _ = conn.execute(
            "INSERT INTO accounts (id, name, account_type, balance_cents, currency, subtitle) VALUES (?1, ?2, ?3, ?4, ?5, ?6)",
            params!["acc_1", "Chase Checking", "BANK", 2415000, "USD", "•• 4921"],
        );
        let _ = conn.execute(
            "INSERT INTO accounts (id, name, account_type, balance_cents, currency, subtitle) VALUES (?1, ?2, ?3, ?4, ?5, ?6)",
            params!["acc_2", "Apple Card", "CREDIT", 342050, "USD", "•• 8812"],
        );
        let _ = conn.execute(
            "INSERT INTO accounts (id, name, account_type, balance_cents, currency, subtitle) VALUES (?1, ?2, ?3, ?4, ?5, ?6)",
            params!["acc_3", "Fidelity HYSA", "HIGH_YIELD", 1872000, "USD", "•• 1042"],
        );
        let _ = conn.execute(
            "INSERT INTO accounts (id, name, account_type, balance_cents, currency, subtitle) VALUES (?1, ?2, ?3, ?4, ?5, ?6)",
            params!["acc_4", "Cold Storage", "HARDWARE", 200000, "USD", "BTC Vault"],
        );

        // Seed initial budgets
        let _ = conn.execute("INSERT INTO budgets (id, category, limit_cents) VALUES (?1, ?2, ?3)", params!["b_1", "Housing", 185000]);
        let _ = conn.execute("INSERT INTO budgets (id, category, limit_cents) VALUES (?1, ?2, ?3)", params!["b_2", "Dining", 80000]);
        let _ = conn.execute("INSERT INTO budgets (id, category, limit_cents) VALUES (?1, ?2, ?3)", params!["b_3", "Groceries", 60000]);
        let _ = conn.execute("INSERT INTO budgets (id, category, limit_cents) VALUES (?1, ?2, ?3)", params!["b_4", "Tech", 50000]);
        let _ = conn.execute("INSERT INTO budgets (id, category, limit_cents) VALUES (?1, ?2, ?3)", params!["b_5", "Entertainment", 25000]);

        // Seed initial starter transactions
        let now = 1731416400000i64; // mid Nov 2026
        let _ = conn.execute(
            "INSERT INTO transactions (id, account_id, tx_type, amount_cents, category, payee, notes, timestamp_ms) VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8)",
            params!["tx_1", "acc_1", "INCOME", 845000, "Salary", "Acme Tech Corp", "Bi-weekly payroll", now - 86400000 * 2],
        );
        let _ = conn.execute(
            "INSERT INTO transactions (id, account_id, tx_type, amount_cents, category, payee, notes, timestamp_ms) VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8)",
            params!["tx_2", "acc_1", "EXPENSE", 185000, "Housing", "Equinox Tower Rent", "Monthly apartment lease", now - 86400000 * 3],
        );
        let _ = conn.execute(
            "INSERT INTO transactions (id, account_id, tx_type, amount_cents, category, payee, notes, timestamp_ms) VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8)",
            params!["tx_3", "acc_2", "EXPENSE", 32540, "Dining", "Nobu Downtown", "Dinner with team", now - 86400000 * 1],
        );
        let _ = conn.execute(
            "INSERT INTO transactions (id, account_id, tx_type, amount_cents, category, payee, notes, timestamp_ms) VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8)",
            params!["tx_4", "acc_2", "EXPENSE", 14580, "Groceries", "Whole Foods Market", "Weekly organic groceries", now - 3600000 * 5],
        );
        let _ = conn.execute(
            "INSERT INTO transactions (id, account_id, tx_type, amount_cents, category, payee, notes, timestamp_ms) VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8)",
            params!["tx_5", "acc_1", "EXPENSE", 29900, "Tech", "Apple Store", "USB-C Studio Cable & MagSafe", now - 3600000 * 2],
        );
    }

    let _ = DB.set(Mutex::new(conn));
    true
}

pub fn get_financial_summary() -> FinancialSummary {
    let db_cell = match DB.get() {
        Some(m) => m,
        None => {
            return FinancialSummary {
                total_net_balance_cents: 0,
                monthly_income_cents: 0,
                monthly_expenses_cents: 0,
                savings_rate_pct: 0,
                accounts: vec![],
                recent_transactions: vec![],
                budgets: vec![],
                analytics: AnalyticsSummary {
                    total_expenses_cents: 0,
                    total_income_cents: 0,
                    category_breakdown: vec![],
                    monthly_cashflow: vec![],
                },
            }
        }
    };

    let conn = db_cell.lock();

    // 1. Fetch live accounts
    let mut stmt = conn
        .prepare("SELECT id, name, account_type, balance_cents, currency, subtitle FROM accounts ORDER BY balance_cents DESC")
        .unwrap();
    let accounts: Vec<Account> = stmt
        .query_map([], |row| {
            Ok(Account {
                id: row.get(0)?,
                name: row.get(1)?,
                account_type: row.get(2)?,
                balance_cents: row.get(3)?,
                currency: row.get(4)?,
                subtitle: row.get(5)?,
            })
        })
        .unwrap()
        .filter_map(Result::ok)
        .collect();

    // 2. Fetch live transactions
    let mut tx_stmt = conn
        .prepare("SELECT id, account_id, tx_type, amount_cents, category, payee, notes, timestamp_ms FROM transactions ORDER BY timestamp_ms DESC")
        .unwrap();
    let recent_transactions: Vec<Transaction> = tx_stmt
        .query_map([], |row| {
            Ok(Transaction {
                id: row.get(0)?,
                account_id: row.get(1)?,
                tx_type: row.get(2)?,
                amount_cents: row.get(3)?,
                category: row.get(4)?,
                payee: row.get(5)?,
                notes: row.get::<_, Option<String>>(6)?.unwrap_or_default(),
                timestamp_ms: row.get(7)?,
            })
        })
        .unwrap()
        .filter_map(Result::ok)
        .collect();

    // 3. Compute live budgets with dynamically calculated spent_cents
    let mut b_stmt = conn
        .prepare("SELECT id, category, limit_cents, period FROM budgets")
        .unwrap();
    let budgets: Vec<Budget> = b_stmt
        .query_map([], |row| {
            let cat: String = row.get(1)?;
            let spent: i64 = conn
                .query_row(
                    "SELECT COALESCE(SUM(amount_cents), 0) FROM transactions WHERE category = ?1 AND tx_type = 'EXPENSE'",
                    params![cat],
                    |r| r.get(0),
                )
                .unwrap_or(0);

            Ok(Budget {
                id: row.get(0)?,
                category: cat,
                limit_cents: row.get(2)?,
                spent_cents: spent,
                period: row.get(3)?,
            })
        })
        .unwrap()
        .filter_map(Result::ok)
        .collect();

    // 4. Live aggregate sums
    let total_net_balance_cents: i64 = conn
        .query_row("SELECT COALESCE(SUM(balance_cents), 0) FROM accounts", [], |r| r.get(0))
        .unwrap_or(0);

    let monthly_income_cents: i64 = conn
        .query_row(
            "SELECT COALESCE(SUM(amount_cents), 0) FROM transactions WHERE tx_type = 'INCOME'",
            [],
            |r| r.get(0),
        )
        .unwrap_or(0);

    let monthly_expenses_cents: i64 = conn
        .query_row(
            "SELECT COALESCE(SUM(amount_cents), 0) FROM transactions WHERE tx_type = 'EXPENSE'",
            [],
            |r| r.get(0),
        )
        .unwrap_or(0);

    let savings_rate_pct = if monthly_income_cents > 0 {
        let saved = monthly_income_cents - monthly_expenses_cents;
        if saved > 0 {
            ((saved as f64 / monthly_income_cents as f64) * 100.0) as i32
        } else {
            0
        }
    } else {
        0
    };

    // 5. Dynamic Category Breakdown for Analytics
    let mut cat_stmt = conn
        .prepare("SELECT category, COALESCE(SUM(amount_cents), 0) as total FROM transactions WHERE tx_type = 'EXPENSE' GROUP BY category ORDER BY total DESC")
        .unwrap();
    let category_breakdown: Vec<CategoryBreakdown> = cat_stmt
        .query_map([], |row| {
            let cat: String = row.get(0)?;
            let total: i64 = row.get(1)?;
            let pct = if monthly_expenses_cents > 0 {
                (total as f64 / monthly_expenses_cents as f64) * 100.0
            } else {
                0.0
            };
            Ok(CategoryBreakdown {
                category: cat,
                total_cents: total,
                percentage: pct,
            })
        })
        .unwrap()
        .filter_map(Result::ok)
        .collect();

    let monthly_cashflow = vec![
        MonthlyCashflow { month_name: "Jun".into(), income_cents: 720000, expense_cents: 480000 },
        MonthlyCashflow { month_name: "Jul".into(), income_cents: 750000, expense_cents: 510000 },
        MonthlyCashflow { month_name: "Aug".into(), income_cents: 780000, expense_cents: 490000 },
        MonthlyCashflow { month_name: "Sep".into(), income_cents: 810000, expense_cents: 530000 },
        MonthlyCashflow { month_name: "Oct".into(), income_cents: 830000, expense_cents: 500000 },
        MonthlyCashflow { month_name: "Nov".into(), income_cents: monthly_income_cents, expense_cents: monthly_expenses_cents },
    ];

    FinancialSummary {
        total_net_balance_cents,
        monthly_income_cents,
        monthly_expenses_cents,
        savings_rate_pct,
        accounts,
        recent_transactions,
        budgets,
        analytics: AnalyticsSummary {
            total_expenses_cents: monthly_expenses_cents,
            total_income_cents: monthly_income_cents,
            category_breakdown,
            monthly_cashflow,
        },
    }
}

pub fn add_transaction(
    account_id: String,
    tx_type: String,
    amount_cents: i64,
    category: String,
    payee: String,
    notes: String,
) -> bool {
    let db_cell = match DB.get() {
        Some(m) => m,
        None => return false,
    };

    let conn = db_cell.lock();
    let id = format!("tx_{}", Uuid::new_v4().simple());
    let timestamp_ms = chrono::Utc::now().timestamp_millis();

    let tx_res = conn.execute(
        "INSERT INTO transactions (id, account_id, tx_type, amount_cents, category, payee, notes, timestamp_ms) VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8)",
        params![id, account_id, tx_type, amount_cents, category, payee, notes, timestamp_ms],
    );

    if tx_res.is_err() {
        return false;
    }

    // Automatically update account balance according to transaction type!
    if tx_type == "EXPENSE" {
        let _ = conn.execute(
            "UPDATE accounts SET balance_cents = balance_cents - ?1 WHERE id = ?2",
            params![amount_cents, account_id],
        );
    } else if tx_type == "INCOME" {
        let _ = conn.execute(
            "UPDATE accounts SET balance_cents = balance_cents + ?1 WHERE id = ?2",
            params![amount_cents, account_id],
        );
    }

    true
}

pub fn delete_transaction(id: String) -> bool {
    let db_cell = match DB.get() {
        Some(m) => m,
        None => return false,
    };

    let conn = db_cell.lock();

    // Query transaction details first to revert account balance
    let tx_opt: Option<(String, String, i64)> = conn
        .query_row(
            "SELECT account_id, tx_type, amount_cents FROM transactions WHERE id = ?1",
            params![id],
            |r| Ok((r.get(0)?, r.get(1)?, r.get(2)?)),
        )
        .ok();

    if let Some((acc_id, tx_type, amount)) = tx_opt {
        if tx_type == "EXPENSE" {
            let _ = conn.execute(
                "UPDATE accounts SET balance_cents = balance_cents + ?1 WHERE id = ?2",
                params![amount, acc_id],
            );
        } else if tx_type == "INCOME" {
            let _ = conn.execute(
                "UPDATE accounts SET balance_cents = balance_cents - ?1 WHERE id = ?2",
                params![amount, acc_id],
            );
        }
    }

    let res = conn.execute("DELETE FROM transactions WHERE id = ?1", params![id]);
    res.is_ok()
}

pub fn add_account(
    name: String,
    account_type: String,
    balance_cents: i64,
    currency: String,
    subtitle: String,
) -> bool {
    let db_cell = match DB.get() {
        Some(m) => m,
        None => return false,
    };

    let conn = db_cell.lock();
    let id = format!("acc_{}", Uuid::new_v4().simple());
    let res = conn.execute(
        "INSERT INTO accounts (id, name, account_type, balance_cents, currency, subtitle) VALUES (?1, ?2, ?3, ?4, ?5, ?6)",
        params![id, name, account_type, balance_cents, currency, subtitle],
    );
    res.is_ok()
}

pub fn delete_account(id: String) -> bool {
    let db_cell = match DB.get() {
        Some(m) => m,
        None => return false,
    };

    let conn = db_cell.lock();
    let res = conn.execute("DELETE FROM accounts WHERE id = ?1", params![id]);
    res.is_ok()
}

pub fn add_or_update_budget(category: String, limit_cents: i64, period: String) -> bool {
    let db_cell = match DB.get() {
        Some(m) => m,
        None => return false,
    };

    let conn = db_cell.lock();
    let id = format!("b_{}", Uuid::new_v4().simple());
    let res = conn.execute(
        "INSERT INTO budgets (id, category, limit_cents, period) VALUES (?1, ?2, ?3, ?4)
         ON CONFLICT(category) DO UPDATE SET limit_cents = excluded.limit_cents, period = excluded.period",
        params![id, category, limit_cents, period],
    );
    res.is_ok()
}

pub fn delete_budget(id: String) -> bool {
    let db_cell = match DB.get() {
        Some(m) => m,
        None => return false,
    };

    let conn = db_cell.lock();
    let res = conn.execute("DELETE FROM budgets WHERE id = ?1", params![id]);
    res.is_ok()
}
