# Design Specification: Core Experience

> [!NOTE]
> **Scope & Authorship Notice:**  
> This document specifies **ONLY** the components, surfaces, physics, and animations that have been designed, refined, and approved by the user. All other application screens (e.g., Overview dashboard body, Ledger, Analytics, Budgets) are currently unstyled placeholders and do **not** reflect this design system.

---

## 1. Design Philosophy & Materiality

The interface is built around **Obsidian Liquid Glass**—a dark, high-refraction, 3D optical material designed specifically for Flutter's Impeller rendering engine. Unlike standard 2D blurred overlays or milky frosted glass, Obsidian Liquid Glass produces deep translucent smoke, vibrant color transmission, and sharp specular bevels.

### Material Token Definition

```dart
LiquidGlassSettings(
  glassColor: Color(0x0AFFFFFF),     // ~4% white alpha: deep translucent obsidian smoke
  thickness: 24.0,                   // 3D optical lens depth; controls edge refraction
  blur: 1.5,                         // Micro-blur preserving background clarity without haze
  chromaticAberration: 0.015,        // Subtle spectral edge dispersion
  saturation: 1.6,                   // Saturates colors passing through the lens
  lightIntensity: 0.15,              // Soft directional rim specular highlight
  ambientStrength: 0.2,              // Environmental glass sheen
)
```

- **Renderer Quality:** `GlassQuality.premium` (3D Impeller fragment shader pipeline).
- **Elevation Philosophy:** Elevation is communicated through edge highlights, dynamic shadows, and optical refraction rather than flat surface opacity increases.

---

## 2. Navigation Bar

A floating capsule bottom navigation bar with integrated spring physics and an active draggable glass pill indicator.

### Dimensions & Placement
- **Bar Height:** `64.0 px`
- **Bottom Margin:** `20.0 px`
- **Horizontal Margins:** `16.0 px`
- **Corner Radius:** `32.0 px` (true stadium capsule)

### Indicator Pill
- **Resting Color:** `const Color(0x38FFFFFF)`
- **Active Shader Settings:**
  ```dart
  LiquidGlassSettings(
    glassColor: Color(0x40FFFFFF),
    thickness: 24.0,
    blur: 2.0,
    chromaticAberration: 0.01,
    lightIntensity: 0.40,
    ambientStrength: 0.35,
  )
  ```
- **Physics Engine:** `GlassSpring.snappy(duration: Duration(milliseconds: 550))`
- **Interaction:** Free horizontal drag with jelly squash-and-stretch deformation, velocity-based overshoot, and haptic snap feedback upon tab capture.

### Tab Item Layout (Vertical Column)
- **Structure:** `Column(mainAxisSize: MainAxisSize.min)` within a centered `FittedBox`.
- **Icon Size:** `21.0 px`
- **Icon–Label Spacing:** `3.0 px`
- **Label Typography:** `9.5 px`, `FontWeight.w600` (selected) / `FontWeight.w500` (unselected), `PlusJakartaSans`, letter spacing `-0.2`.
- **Colors:**
  - Selected: `#FFFFFF` (pure white)
  - Unselected: `#8E93A2` (slate grey)

---

## 3. The '+' Circular Droplet (FAB)

A detached, circular liquid glass droplet sitting alongside the navigation bar.

### Dimensions & Placement
- **Size:** `64.0 × 64.0 px` (`LiquidOval`)
- **Right Margin:** `16.0 px`
- **Bottom Margin:** `20.0 px` (vertically aligned with the navbar)
- **Material:** `AdaptiveGlass.grouped` sharing the root `AdaptiveLiquidGlassLayer`.
- **Icon:** `Icons.add_rounded`, size `28.0 px`, `#FFFFFF`.
- **Rotation Interaction:** Smoothly rotates by 45° ($0.125$ turns) via `Curves.easeOutBack` when toggling the speed dial.

---

## 4. The Morph Animation (Droplet Coalescence & Sheet Expansion)

When triggering "New Account", the detached FAB droplet and the navigation bar fuse together via fluid metaball bridging, before vertically expanding into the New Account Card.

```
[ Navbar Capsule ]    [ + Droplet ]
         │                  │
         ▼ (Phase 1)        ▼ (Phase 1)
   [ Magnetic Attraction & Stretch ]
         │
         ▼
[ Unified Bridged Capsule (blend: 28px) ]
         │
         ▼ (Phase 2)
[ Upward Fluid Card Expansion (easeOutCubic) ]
         │
         ▼
  [ New Account Card (Height: 346px) ]
```

### Animation Orchestration & Timing
- **Total Duration:** Forward `1100 ms` / Reverse `1050 ms`.

### Phase 1: Droplet Attraction & Liquid Merging ($morph: 0.0 \to 0.48$)
- **Curve:** `Curves.easeInOutCubic`
- **Right Inset Interpolation:** Navbar right edge lerps from `90.0 px` to `16.0 px`.
- **Magnetic Physics:**
  - FAB droplet is pulled leftward: `fabRight = 16.0 + sin(phase1 * π) * 8.0`
  - Horizontal liquid stretch: `scaleX = 1.0 + sin(phase1 * π) * 0.16`
  - Vertical liquid compression: `scaleY = 1.0 - sin(phase1 * π) * 0.10`
- **Metaball Fusion (`dynamicBlend`):**
  - Ramps up smoothly from `0.0` to `28.0 px` using an SDF metaball union filter.
  - As the droplets touch, a molten glass bridge forms between them.
- **Content Dissolve:**
  - Nav icons fade out: `(1.0 - morph / 0.38)`
  - Plus icon rotates $0.35$ rad and dissolves: `(1.0 - phase1 * 2.5)`
  - FAB body fades completely into the navbar: `(1.0 - (phase1 - 0.65) / 0.35)`

### Phase 2: Fluid Upward Expansion ($morph: 0.40 \to 1.0$)
- **Curve:** `Curves.easeOutCubic` (`((morph - 0.40) / 0.60).clamp(0.0, 1.0)`)
- **Height Interpolation:** Expands from `64.0 px` to `346.0 px` (`targetHeight`).
- **Corner Radius:** Pinned at `24.0 px` (avoids per-frame SDF geometry tessellation).
- **GPU Optimization (`dynamicBlend` Rampdown):**
  - As the card expands upward, `dynamicBlend` ramps down to `0.0`:
    $$\text{dynamicBlend} = \text{phase1} \times (1.0 - \text{phase2Raw}) \times 28.0$$
  - Eliminates the 28px iterative distance-field calculation once droplets are merged.
- **Shadow Generation:**
  - Uses fixed Gaussian radius `24.0 px` with modulating alpha (`0.40 * phase2`) and dynamic vertical offset (`6.0 * phase2`).
- **Content Clipping:**
  - Content sits as a sibling inside `ClipRRect(borderRadius: 24.0)` on top of the card's glass background.
  - Zero offscreen opacity layers are used, keeping Impeller backdrop passes unconstrained.

---

## 5. The New Account Page / Card

An embedded obsidian glass card revealing the account setup form.

### Container Specs
- **Target Height:** `346.0 px`
- **Border Radius:** `24.0 px`
- **Surface Material:** `AdaptiveGlass.grouped` obsidian glass.
- **Top Drag Handle:**
  - Width: `40.0 px`, Height: `4.5 px`, Radius: `10.0 px`.
  - Color: `Colors.white.withOpacity(0.60)`.
  - Padding: `4.0 px` top, `6.0 px` bottom.
- **Dismissal Gesture:**
  - Raw pointer tracker on top 64px header region.
  - Interactive drag-to-dismiss tracking finger height.
  - Fling velocity threshold: $<-600 \text{ px/s}$ triggers close.
  - Position threshold: Drag below $50\%$ height triggers close; snaps back up otherwise.

### Header Row
- **Title:** "New Account" — `18.5 px`, `FontWeight.w800`, letter spacing `-0.4`, `#FFFFFF`.
- **Subtitle:** "Add a balance to your offline vault" — `11.5 px`, `FontWeight.w500`, `#FFFFFF` (alpha `0.92`).
- **Close Button:**
  - `28.0 × 28.0 px` circle.
  - Background: `white.withOpacity(0.20)`, Border: `0.8 px` `white.withOpacity(0.35)`.
  - Icon: `Icons.close_rounded`, `16.0 px`, `#FFFFFF`.

### Section Title
- "ACCOUNT TYPE" — `10.0 px`, `FontWeight.w700`, letter spacing `0.8`, uppercase, `#FFFFFF` (alpha `0.90`).

### Account Type Selector
An exact horizontal port of the navbar design, embedded inside the card.
- **Height:** `52.0 px`
- **Border Radius:** `16.0 px`
- **Track Backing:** `BoxDecoration(color: const Color(0x0DFFFFFF), borderRadius: BorderRadius.circular(16))`
- **Glass Engine:** `GlassTabBar.bottom`
  - Spring: `GlassSpring.snappy(duration: Duration(milliseconds: 550))`
  - Quality: `GlassQuality.premium`
  - Horizontal/Vertical padding: `0`
- **Account Types & Color Accents:**
  1. **Checking:** `Icons.account_balance_rounded` (`#00D2FF` Cyan)
  2. **Savings:** `Icons.savings_rounded` (`#00F5A0` Emerald)
  3. **Credit:** `Icons.credit_card_rounded` (`#FF6B6B` Coral)
  4. **Cash:** `Icons.account_balance_wallet_rounded` (`#FFB800` Amber)
  5. **Invest:** `Icons.trending_up_rounded` (`#A78BFA` Purple)
- **Tab Layout:**
  - Vertical icon + label stacked (`FittedBox`).
  - Icon size: `19.0 px`.
  - Label: `9.5 px`, `FontWeight.w600` (selected) / `FontWeight.w500` (unselected).

### Starting Balance Input Well
- **Container:**
  - Padding: `14.0 px` horizontal, `6.0 px` vertical.
  - Background: `Colors.white.withOpacity(0.12)`.
  - Border: `1.0 px` `Colors.white.withOpacity(0.22)`, Radius: `14.0 px`.
- **Label:** "STARTING BALANCE" — `9.5 px`, `FontWeight.w700`, letter spacing `0.8`.
- **Input Typography:**
  - Prefix `$`: Selected accent color (e.g., Cyan `#00D2FF`), `FontWeight.w800`, `28.0 px`.
  - Amount Text: `28.0 px`, `FontWeight.w800`, letter spacing `-0.5`, `#FFFFFF`.

### Submit Action Button
- **Height:** `44.0 px`, Width: full width, Radius: `14.0 px`.
- **Background:** `accentColor.withOpacity(0.22)`.
- **Border:** `1.4 px` `accentColor.withOpacity(0.85)`.
- **Glow Shadow:** `BoxShadow(color: accentColor.withOpacity(0.30), blurRadius: 12, offset: Offset(0, 3))`.
- **Label:** "Create {Type} Account" — `14.5 px`, `FontWeight.w700`, `PlusJakartaSans`, letter spacing `-0.2`.
- **Icon:** `Icons.add_rounded`, `18.0 px`, `#FFFFFF`.
- **Haptic Feedback:** `HapticFeedback.heavyImpact()` on submit.
