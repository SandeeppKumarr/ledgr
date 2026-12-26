# Ledgr

**Ledgr** is a 100% offline-first personal finance vault built with Flutter — designed around a tactile **Anodized Titanium & Smoked Obsidian Liquid Glass** aesthetic.

All data stays strictly on your device in an atomic local JSON vault with zero accounts, zero tracking, and zero cloud requirements.

---

## Features

- **Overview Dashboard**
  - Net worth hero card with live **Today / Month** cash flow split and animated fluid gauge
  - **Overview-only Privacy Mode** with smooth shape-morphing privacy dots (`Protected` vault badge)
  - Fixed circular Liquid Glass quick actions (**Scanner** placeholder, **Search**, **Privacy**, **Export**)
  - Horizontal **Accounts** carousel with compact context menus (`Edit` / `Delete`) and swipeable **Recent Activity**
  - Hardware-accelerated curved-top `ScrollViewportBoundary` clipping so cards retain their rounded top rims while scrolling

- **Transactions & Built-In Calculator**
  - Dedicated navbar-morphing sheets for **Expense**, **Income**, and **Transfer**
  - Built-in calculator keypad with real-time operator precedence (`+ − × ÷ = C ⌫`)
  - **In-card morphing `Repeat Recent`** inside Expense & Income sheets
  - **1-tap `Swap`** between accounts on Transfers
  - Independent **Expense** and **Income** category lists (up to 20 each) + up to 20 active accounts (archiving preserves transaction history labeled `Archived`)

- **Ledger**
  - Indexed multi-field search (`LedgerIndex`) with instant `×` clear button
  - Type filter pills (`All` / `Expenses` / `Income` / `Transfers`), filtered totals, multi-select bulk delete with **Undo**, and tap-to-view receipt sheet

- **Analytics**
  - Timeframe selector (`1M`, `3M`, `6M`, `YTD`, `1Y`) backed by cached single-pass O(N) calculations
  - **Net Cash Flow** KPI hero card & **Spending Insights** (daily burn rate, top category concentration, largest expense, savings momentum)
  - Interactive **`Bars | Net`** cash flow trend chart with touch tooltips (`fl_chart`)
  - Interactive **tap-to-focus spending donut** & **Top Merchants** with direct drill-down into Ledger

- **Budgets**
  - **Safe-to-Spend** hero card with dynamic daily allowance, live **`TODAY` pace marker tick**, and end-of-month projection
  - Status filters (`All` / `On Track` / `At Risk` / `Over`), **Needs Attention** alerts, and one-tap **Unbudgeted** category pills
  - Navbar-morphing **Set / Edit Budget** card (`Monthly` / `Weekly` / `Yearly`) and swipe-to-delete with **Undo**

- **Drawer, Profile & Settings**
  - Slide-in frosted glass navigation drawer with live **Vault Pulse** strip
  - Offline profile editor with **10 selectable geometric avatars** synced live across all headers
  - Preferences for **Start in Hidden Mode**, **Show Decimals (Cents)**, **Haptic Feedback**, and **Currency** (`USD`, `INR`, `EUR`, `GBP`, `JPY`)
  - Real **Android file-picker backups** (`.json` & `.csv` via Storage Access Framework, with clipboard fallback)
  - Safe vault I/O (failed reads never silently overwrite data with demo records; failed saves display a retry banner)

---

## Performance Engineering

- Single-pass O(N) `VaultRepository.fetchSummary()` with revision-keyed summary & per-period analytics caches
- Shared ref-counted `_PrivacyMorphClock` (drops to **0Hz** off the Overview tab or when Privacy Mode is off)
- Lazy on-demand tab loading inside `IndexedStack` + `TickerMode` + `RepaintBoundary`
- Cached static gradients, micro-grain texture shader, and `DateFormat` instances
- Zero `BackdropFilter` passes inside scrolling `GlassCard` lists

---

## Getting Started

### Prerequisites
- Flutter SDK (`3.14+` Dart SDK)
- Android SDK / JDK 21 (for Android builds)

### Run Locally
```bash
flutter pub get
flutter run
```

### Build Release APK (Android ARM64)
```bash
flutter build apk --release --target-platform android-arm64
```

### Run Tests
```bash
flutter test
```

---

## Project Structure

```text
lib/
├── core/
│   ├── theme/          # Anodized Titanium & obsidian palette, gradients, theme
│   └── utils/          # CurrencyFormatter, VaultHaptics, VaultFiles (SAF backup)
├── data/
│   └── repositories/   # VaultRepository (atomic JSON persistence, single-pass analytics)
├── domain/
│   └── models/         # Account, Transaction, Budget, FinancialSummary, AnalyticsSummary
├── state/
│   └── vault_state.dart
└── presentation/
    ├── screens/        # overview, ledger, analytics, budgets, settings, transactions
    └── widgets/        # GlassCard, AmbientGlowOrbs, LedgrDrawer, LedgrAvatar, keypad, privacy dots
```

---

## License

Licensed under the [MIT License](LICENSE).
