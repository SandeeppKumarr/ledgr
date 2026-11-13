# GEMINI.md - Expense Tracker (Ledgr) Project Guide

> **Notice for Future Agents:** This document is the single source of truth for the project context, technical stack, user preferences, and development workflows. Read this thoroughly to maintain seamless continuity.

---

## 1. Project Overview & Tech Stack

- **App Name:** Ledgr (Personal Finance & Offline Expense Tracker)
- **Framework:** Flutter (Channel stable, Dart 3.14+)
- **Target Platform:** Android (specifically OnePlus Nord 4, ARM64)
- **Rendering Engine:** Impeller with custom 3D fragment shaders (`liquid_glass_widgets`, `liquid_glass_bottom_nav`)
- **State Management:** `ChangeNotifier` (`VaultState`)
- **Data Persistence:** Pure offline vault (`VaultRepository`) reading/writing JSON at `getApplicationDocumentsDirectory()/ledgr_vault.json`
- **Design Aesthetic:** **Obsidian Liquid Glass** (dark mode, translucent smoked glass, 3D refraction, chromatic aberration, specular borders, cyan/white accents)

---

## 2. Workspace & Tooling Paths

Always use these exact binaries and paths (running on Windows):

- **Workspace Root:** `c:\MyStuff\expense_tracker`
- **Flutter App Directory:** `c:\MyStuff\expense_tracker\expense_app`
- **Flutter CLI:** `C:\MyStuff\expense_tracker\tools\flutter\bin\flutter.bat`
- **Dart SDK:** `C:\MyStuff\expense_tracker\tools\flutter\bin\cache\dart-sdk\bin\dart.exe`
- **Android ADB:** `C:\MyStuff\expense_tracker\tools\platform-tools\adb.exe`
- **Connected Device:** OnePlus Nord 4 connected wirelessly via ADB:
  ```powershell
  adb-44b2d816-wnCMFh._adb-tls-connect._tcp
  ```

---

## 3. Essential Commands

### Build & Deploy to Device
```powershell
# 1. Build debug APK
cd c:\MyStuff\expense_tracker\expense_app
C:\MyStuff\expense_tracker\tools\flutter\bin\flutter.bat build apk --debug --target-platform android-arm64

# 2. Install to wireless device
C:\MyStuff\expense_tracker\tools\platform-tools\adb.exe -s "adb-44b2d816-wnCMFh._adb-tls-connect._tcp" install -r build\app\outputs\flutter-apk\app-debug.apk

# 3. Launch App
C:\MyStuff\expense_tracker\tools\platform-tools\adb.exe -s "adb-44b2d816-wnCMFh._adb-tls-connect._tcp" shell am start -n com.example.expense_app/.MainActivity
```

### Static Analysis
```powershell
cd c:\MyStuff\expense_tracker\expense_app
C:\MyStuff\expense_tracker\tools\flutter\bin\flutter.bat analyze
```

---

## 4. Strict User Preferences & Golden Rules

1. **NO Independent / Modal Bottom Sheets or Random New Themes:**
   - **DO NOT** create `showModalBottomSheet(...)` or invent separate color themes for forms.
   - The user strictly requires **reusing the exact bottom navbar morph card** from [main.dart](file:///c:/MyStuff/expense_tracker/expense_app/lib/main.dart).
   - Everything (Add Account, Edit Account, Delete Dialog, Log Expense, Log Income, Log Transfer) is an embedded child inside the morphed navbar card (`MorphCardMode`).
2. **Never Cut Off Buttons:**
   - Always ensure action buttons inside cards have at least $14\text{--}16\text{px}$ bottom clearance from the card's $32\text{px}$ rounded corner radius.
   - Always wrap card bodies in `SingleChildScrollView(physics: const ClampingScrollPhysics())`.
3. **No Automated Screenshots:**
   - The user monitors the physical screen in real time using scrcpy. Do NOT execute automated screenshot commands unless explicitly instructed.
4. **Independent 20-Category & 20-Account Caps:**
   - Expense categories and Income categories are **strictly independent lists** in `VaultRepository`.
   - Expense categories are capped at 20 max.
   - Income categories are capped at 20 max.
   - Accounts are capped at 20 max.
5. **Calculator Keypad Integration:**
   - All financial input forms use [ObsidianCalculatorKeypad](file:///c:/MyStuff/expense_tracker/expense_app/lib/presentation/widgets/obsidian_calculator_keypad.dart) with real-time arithmetic evaluation (`+`, `-`, `×`, `÷`, `=`, `C`, `⌫`) respecting operator precedence.
6. **Consistent Icons & Styling:**
   - All icons follow the cohesive rounded obsidian style (`Icons.*_rounded`).
   - Action buttons are translucent glass with cyan accent border and subtle glow shadow.

---

## 5. Architecture Summary

### Morphing Card System ([main.dart](file:///c:/MyStuff/expense_tracker/expense_app/lib/main.dart))
The navigation shell controls a two-phase liquid droplet animation:
- **Phase 1 (0.0 to 0.52):** The right FAB droplet and the main navbar capsule coalesce into a single unified droplet.
- **Phase 2 (0.53 to 1.0):** The merged droplet smoothly expands upwards into the floating obsidian glass card.
- **Unmorphing / Dismissal:** 
  - Dragging down from the top $64\text{px}$ handle unmerges the card with spring physics back into the navbar tabs.
  - Tapping the full-screen translucent scrim also triggers the 800ms reverse animation.
- **Modes (`MorphCardMode`):**
  - `confirmDelete` ($194\text{px}$ target height)
  - `accountForm` ($342\text{px}$ target height)
  - `logExpense` ($588\text{px}$ target height)
  - `logIncome` ($588\text{px}$ target height)
  - `logTransfer` ($548\text{px}$ target height)

### Data Layer ([vault_repository.dart](file:///c:/MyStuff/expense_tracker/expense_app/lib/data/repositories/vault_repository.dart))
- Stores:
  - `accounts`: List of `Account`
  - `transactions`: List of `Transaction`
  - `budgets`: List of `Budget`
  - `expenseCategories`: List of `String` (max 20)
  - `incomeCategories`: List of `String` (max 20)
- Methods:
  - `createAccount`, `updateAccount`, `removeAccount` (past transactions retain `Archived` status)
  - `insertTransaction`, `updateTransaction`, `deleteTransaction`
  - `createTransfer` (debits source account, credits target account)
  - `addExpenseCategory`, `addIncomeCategory`

### Presentation Map
- `lib/main.dart` - Main shell, liquid navbar morphing orchestration, speed dial pills.
- `lib/presentation/screens/overview/` - Overview dashboard, account carousel, net worth card, recent activity swipe list.
- `lib/presentation/screens/transactions/` - Log Expense, Log Income, and Log Transfer sheets (all embedded in the morph card).
- `lib/presentation/screens/transactions/widgets/` - Reusable selectors (`CategorySelectorBar`, `AccountSelectorBar`, `DateTimeSelectorBar`).
- `lib/presentation/widgets/` - `ObsidianCalculatorKeypad`, `MorphingPrivacyAmount`, `AdaptiveGlass`.
