# Design Specification: Obsidian Liquid Glass

> **Design System Authority:** This document specifies the complete visual language, component hierarchy, shader parameters, physics models, and motion choreography for the Ledgr application. Every screen and interaction MUST strictly conform to these rules.

---

## 1. Materiality & Shader Tokens

The application visual system is built on **Obsidian Liquid Glass**—a high-refraction, 3D optical surface rendered via Flutter's Impeller fragment shader engine (`liquid_glass_widgets` and `AdaptiveGlass`). It creates the illusion of depth, smoked crystal, and refractive liquid droplets floating above obsidian darkness.

### Impeller Glass Shader Token
```dart
LiquidGlassSettings(
  glassColor: Color(0x0AFFFFFF),     // ~4% white alpha: deep smoked obsidian translucency
  thickness: 24.0,                   // 3D optical lens curvature & edge refraction
  blur: 1.5,                         // Micro-blur preserving underlying content clarity
  chromaticAberration: 0.015,        // Spectral edge dispersion (subtle prism effect)
  saturation: 1.6,                   // Vivid color boost of background elements
  lightIntensity: 0.15,              // Soft directional specular rim highlight
  ambientStrength: 0.2,              // Environmental glass sheen
)
```

### Specular Gradient Border
All floating glass surfaces feature an ultra-fine specular bevel ($0.8\text{px}$ to $1.2\text{px}$):
```dart
LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [
    Colors.white.withOpacity(0.35),  // Top-left light source reflection
    Colors.white.withOpacity(0.08),  // Mid-body specular bleed
    Colors.white.withOpacity(0.02),  // Shadow drop-off
    Colors.white.withOpacity(0.18),  // Bottom-right rim reflection
  ],
)
```

---

## 2. Liquid Droplet Navbar & Morph Architecture

The bottom navigation bar and transaction sheets do **NOT** use separate bottom sheets or dialogs. They share a single, unified **droplet coalescence and morph card system**.

### Resting Dimensions
- **Bar Height:** `64.0 px`
- **Bottom Margin:** `20.0 px` (above safe area)
- **Horizontal Margin:** `16.0 px`
- **Corner Radius:** `32.0 px` (true stadium capsule)
- **Detached '+' FAB Droplet:** Circular droplet ($64 \times 64\text{px}$) sitting $16\text{px}$ to the right of the bar.

### Two-Phase Droplet Morph Choreography
When opening any modal surface (Account Form, Delete Confirmation, Log Expense, Log Income, Log Transfer):
1. **Phase 1 (0.0 to 0.52 — 434ms):**
   - The main navbar capsule expands rightward toward the FAB droplet.
   - The detached '+' FAB scales horizontally and squashes into an oval.
   - The '+' glyph rotates by $45^\circ$ into a '×' and fades out.
   - Navbar tab icons fade out smoothly.
   - At $morph = 0.52$, the two liquid droplets merge seamlessly into one unified liquid glass base.
2. **Phase 2 (0.53 to 1.0 — 416ms):**
   - The merged droplet expands upwards into the full floating obsidian card.
   - The embedded card content fades in and scales smoothly into resting position.
   - An ambient full-screen dark scrim fades in with tap-to-dismiss support.

### Interactive Drag-Down Unmerge & Dismissal
- **Top 64px Drag Handle:** Dedicated raw pointer listener captures vertical drag gestures with zero gesture conflict.
- **50% Height Threshold:**
  - If dragged down past 50% of the target height: smoothly finishes unmorphing back into resting navbar tabs with light haptic feedback over a matching timeline.
  - If released above 50%: springs smoothly back to resting top position.
- **Droplet Separation (Phase 1 Reverse):** When collapsing, the card smoothly shrinks down to $64\text{px}$, and the liquid droplet cleanly unmerges back into the detached FAB droplet and navbar tabs.

### Standardized Target Heights
| Card Mode | Target Height | Contents |
|---|---|---|
| `confirmDelete` | `194.0 px` | Title, 3-line description, Cancel & Delete glass buttons |
| `accountForm` | `342.0 px` | Account type tabs, starting balance hero, nickname, action button |
| `logTransfer` | `548.0 px` | Transfer amount, calculator keypad, from/to accounts, date/time, notes, button |
| `logExpense` | `588.0 px` | Payee well, amount hero, calculator keypad, categories, paid from, date/time, notes, button |
| `logIncome` | `588.0 px` | Payer well, amount hero, calculator keypad, categories, deposit to, date/time, notes, button |

> [!IMPORTANT]
> **Action Button Clearance Rule:** The bottom action button must NEVER be cut off by the card's $32\text{px}$ bottom rounded corners. Cards must maintain at least $14\text{--}16\text{px}$ of clear bottom padding inside a `SingleChildScrollView(physics: const ClampingScrollPhysics())`.

---

## 3. Card Anatomy & Glass Components

Every card embedded in the morph system reuses the exact same visual structure:

### 1. Top Drag Indicator
```dart
Container(
  width: 40.0,
  height: 4.5,
  decoration: BoxDecoration(
    color: Colors.white.withOpacity(0.60),
    borderRadius: BorderRadius.circular(10.0),
  ),
)
```

### 2. Clean Typography & Headers
- **Title:** `18.5 px`, `FontWeight.w800`, `letterSpacing: -0.4`, `fontFamily: 'PlusJakartaSans'`, pure white.
- **Section Labels:** `9.5 px`, `FontWeight.w700`, `letterSpacing: 0.8`, `Colors.white.withOpacity(0.90)`, all caps.

### 3. Glass Input Wells
Used for Nickname, Payee, Payer, and Notes fields:
- **Background:** `Colors.white.withOpacity(0.12)`
- **Border:** `Border.all(color: Colors.white.withOpacity(0.22), width: 1.0)`
- **Border Radius:** `14.0 px`
- **Text Style:** `13.5 px`, `FontWeight.w600`, pure white. Hint text at 55% opacity.

### 4. Amount Hero Display
- Large bold glyph: `$` (or `+$`, `⇄ $`) in cyan accent (`AppColors.cyan`).
- Large numeric text: `26.0 px`, `FontWeight.w800`, `letterSpacing: -0.8`.
- Live Formula Preview: Subtitle showing the active arithmetic expression (e.g. `15.50 + 4.25`).

### 5. Frosted Glass Action Button
- **Height:** `44.0 px` (or `46.0 px` on transaction sheets)
- **Background:** `accentColor.withOpacity(0.22)`
- **Border:** `Border.all(color: accentColor.withOpacity(0.85), width: 1.4)`
- **Shadow:** `BoxShadow(color: accentColor.withOpacity(0.30), blurRadius: 12.0, offset: Offset(0, 3))`
- **Border Radius:** `14.0 px`
- **Typography:** `14.5 px`, `FontWeight.w700`, pure white.

---

## 4. Dedicated Functional Widgets

### 1. Obsidian Calculator Keypad ([obsidian_calculator_keypad.dart](file:///c:/MyStuff/expense_tracker/expense_app/lib/presentation/widgets/obsidian_calculator_keypad.dart))
- **Grid Layout:** 5 compact rows of keys ($38\text{px}$ key height).
- **Row 1:** `7`, `8`, `9`, `÷`
- **Row 2:** `4`, `5`, `6`, `×`
- **Row 3:** `1`, `2`, `3`, `-`
- **Row 4:** `C`, `0`, `.`, `+`
- **Row 5:** `⌫` (flex 2), `=` (flex 2)
- **Features:** 
  - Real-time arithmetic evaluation following operator precedence ($\times, \div$ before $+,-$).
  - Prevents double decimals in the active operand.
  - Haptic feedback on every tap.

### 2. Category Selector Bar ([category_selector_bar.dart](file:///c:/MyStuff/expense_tracker/expense_app/lib/presentation/screens/transactions/widgets/category_selector_bar.dart))
- **Horizontal Scroll:** Smooth horizontal scrolling chips with contextual icons (Dining, Groceries, Housing, Salary, Freelance, etc.).
- **Independent Lists:** Expense categories and Income categories are **strictly independent**, each with its own $20$-item cap.
- **Inline Creation:** Features a `+ New (x/20)` chip that switches into an inline glass text field to add a persistent custom category without opening a sub-dialog.

### 3. Account Selector Bar ([account_selector_bar.dart](file:///c:/MyStuff/expense_tracker/expense_app/lib/presentation/screens/transactions/widgets/account_selector_bar.dart))
- Displays accounts horizontally with account type iconography (`Checking`, `Savings`, `Credit`, `Cash`, `Investment`).
- Shows account name and live formatted balance (`$2,500.00`).
- Glowing cyan border on selection.

### 4. Date & Time Selector Bar ([date_time_selector.dart](file:///c:/MyStuff/expense_tracker/expense_app/lib/presentation/screens/transactions/widgets/date_time_selector.dart))
- Quick chips: `Today`, `Yesterday`, `Custom` (with calendar picker).
- Dedicated Time Badge on the right showing `h:mm a` (e.g. `3:45 PM`), tapping opens the time picker.

---

## 5. Privacy & Hidden Mode

- **Vault Shield Badge:** In Hidden Mode, the top status pill transforms into `🛡 Protected` in frosted obsidian glass, completely preventing financial leaks (no red/green colors or percentage leakage).
- **Morphing Obfuscation:** Toggling Hidden Mode smoothly animates amounts using [MorphingPrivacyAmount](file:///c:/MyStuff/expense_tracker/expense_app/lib/presentation/widgets/morphing_privacy_amount.dart) into geometric asterisk glyphs (`$ ✦ ✦ ✦ ✦ ✦`).

---

## 6. Recent Activity & Swipe Actions

- **Swipe Interaction:** Sliding a transaction tile reveals frosted glass action buttons:
  - **Edit Button:** Obsidian droplet with pencil icon (`Icons.edit_rounded`) — opens the navbar morph card pre-filled with transaction data.
  - **Delete Button:** Translucent crimson droplet with trash icon (`Icons.delete_rounded`) — opens the delete confirmation card.
- **Account Archival:** When an account is deleted, past transactions are preserved with the account labeled as `Archived`.
