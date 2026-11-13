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
- **Label:** "Create {Type} Account" (or "Save Changes" when editing) — `14.5 px`, `FontWeight.w700`, `PlusJakartaSans`, letter spacing `-0.2`.
- **Icon:** `Icons.add_rounded` (or `Icons.check_rounded` when editing), `18.0 px`, `#FFFFFF`.
- **Haptic Feedback:** `HapticFeedback.heavyImpact()` on submit.

---

## 5. Accounts Carousel & Account Cards

The horizontal accounts overview section built with multi-layered obsidian liquid glass, authentic specular rim gradients, and compact iOS fluid glass morphing menus.

### Section Header
- **Label:** "ACCOUNTS" — `12.0 px`, `FontWeight.w700`, `letterSpacing: 1.2`, `AppColors.textSecondary`.
- **Count Capsule:** `Colors.white.withOpacity(0.06)`, `BorderRadius.circular(10)`, border `0.8 px` `Colors.white.withOpacity(0.10)`.

### Account Card Architecture
- **Dimensions:** Width `222.0 px`, Margin `6.0 px` horizontal, `4.0 px` vertical.
- **Glass Engine:** `GlassCard` with `borderRadius: 20.0 px`, `padding: 16.0 px`.
- **Surface Material:** `AppColors.glassCard` (`const Color(0xFF171B26).withOpacity(0.55)`).
- **Specular Border Gradient:** `AppGradients.specularBorder`
  - Colors: `[Color(0x50FFFFFF), Color(0x0CFFFFFF), Color(0x3500F2FE)]`, stops: `[0.0, 0.5, 1.0]`.
- **Elevation Shadow:** `BoxShadow(color: Colors.black.withOpacity(0.40), blurRadius: 24, offset: Offset(0, 10))`.
- **Backdrop Optics:** `BackdropFilter(filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16))`.

### Card Top Row Elements
- **Squircle Icon Badge:**
  - Padding: `8.0 px`, `BorderRadius.circular(12)`.
  - Fill: `color.withOpacity(0.16)`, border `0.8 px` `color.withOpacity(0.24)`.
  - Icon Size: `18.0 px` in account accent color.
- **Type Badge Capsule:**
  - Padding: `8.0 px` horizontal, `4.0 px` vertical, `BorderRadius.circular(8)`.
  - Fill: `color.withOpacity(0.12)`, border `0.8 px` `color.withOpacity(0.24)`.
  - Typography: `10.0 px`, `FontWeight.w700`, `letterSpacing: 0.6`.
- **iOS 3-Dot Action Trigger & Fluid Glass Menu (`GlassMenu`):**
  - Trigger: `28.0 × 28.0 px` circular frosted glass button (`Colors.white.withOpacity(0.08)`, border `0.8 px` `Colors.white.withOpacity(0.14)`).
  - Icon: `CupertinoIcons.ellipsis`, `15.0 px`, `#FFFFFF` (85% alpha).
  - Menu Engine: `GlassMenu` from `liquid_glass_widgets` with liquid spring morphing.
  - Optics: Navbar Obsidian Liquid Glass settings:
    ```dart
    LiquidGlassSettings(
      glassColor: Color(0x0AFFFFFF),
      thickness: 24,
      blur: 1.5,
      chromaticAberration: 0.015,
      saturation: 1.6,
      lightIntensity: 0.15,
      ambientStrength: 0.2,
    )
    ```
  - Menu Dimensions: Width `145.0 px` (calibrated so "Delete" is 100% visible with zero truncation), `menuBorderRadius: 16.0 px`, `itemBorderRadius: 10.0 px`.
  - Menu Items:
    1. **Edit:** `CupertinoIcons.pencil` (`16.0 px`), height `38.0 px`. Tapping triggers the exact navbar morph card animation (`_openAddAccountSheet(account: account)`), morphing up from the navbar pre-filled with the account's existing type, name, and balance, with "Edit Account" title and "Save Changes" action.
    2. `GlassMenuDivider(height: 4.0)`.
    3. **Delete:** `CupertinoIcons.trash` (`16.0 px`, `#FF453A`), height `38.0 px`, prompts `GlassDialog.show(...)` with native iOS glass platter confirmation.

### Typography
- **Account Name:** `13.0 px`, `FontWeight.w600`, `AppColors.textPrimary`.
- **Balance Display:** `19.5 px`, `FontWeight.w800`, `letterSpacing: -0.5`, `AppColors.textPrimary`.

### "Add Account" Carousel End Card
- **Dimensions:** Width `130.0 px`, `BorderRadius.circular(20)`.
- **Glass Engine:** `GlassCard` with `AppGradients.specularBorder` and `AppColors.glassCard`.
- **Add Droplet:** `38.0 × 38.0 px` circular droplet with cyan border (`AppColors.cyan.withOpacity(0.30)`) and `Icons.add_rounded` (`22.0 px`).
- **Label:** "Add Account" — `12.0 px`, `FontWeight.w600`, `letterSpacing: -0.1`.



---

## 6. Overview Utility Bar (Circular Droplets Morphing to Long Pills on Scroll)

A pinned floating utility row of 4 circular liquid glass droplets positioned between the Net Worth card and Accounts Carousel with strictly unified 20px horizontal margin alignment, fluid continuous non-linear coordinate morphing, and default monochrome privacy mode.

### Alignment & Layout Grid
- **Edge Margin Alignment:** `EdgeInsets.symmetric(horizontal: 20)` strictly unifying the outer edges of the first and fourth droplets with the Net Worth Card (`horizontal: 20`), Accounts Carousel (`horizontal: 20`), and Recent Activity Section (`horizontal: 20`).
- **Harmonic Vertical Spacing System (Unified 16.0 px Rhythm):** Every single vertical gap marked by the user is calibrated to an exact **16.0 px** standard:
  - Net Worth Card bottom $\rightarrow$ Quick Actions Buttons top: **`16.0 px`**
  - Arrow 1 (Quick Actions Buttons bottom $\rightarrow$ ACCOUNTS header text): **`16.0 px`** (`84 px` scroll top clearance $- 68\text{ px}$ button height)
  - Arrow 2 (ACCOUNTS header text $\rightarrow$ Account Card top): **`16.0 px`** (`12 px` spacer $+ 4\text{ px}$ card top margin)
  - Arrow 3 (Account Cards bottom $\rightarrow$ RECENT ACTIVITY header text): **`16.0 px`** (`12 px` spacer $+ 4\text{ px}$ card bottom margin)
  - Arrow 4 (RECENT ACTIVITY header text $\rightarrow$ Transaction Card top): **`16.0 px`** (`16 px` spacer)
  - RECENT ACTIVITY card bottom $\rightarrow$ Floating Navbar top: **`16.0 px`** (`100 px` scroll bottom spacer $- 84\text{ px}$ navbar footprint)
- **Resting Spacing:** With `68.0 px` circles across a `352.7 px` inner viewport, the 3 inter-button gaps measure an airy `~26.9 px`.

### The 4 Utility Droplets
- **Order:**
  1. **Scanner:** `CupertinoIcons.camera_viewfinder` — label "Scanner". Haptic tap (reserved for future camera integration).
  2. **Search:** `CupertinoIcons.search` — label "Search". Navigates to transaction search.
  3. **Privacy Eye ("Ghost Mode"):** `CupertinoIcons.eye_slash_fill` / `CupertinoIcons.eye_fill` — label "Hidden" / "Privacy". Toggles global balance masking (`$••••••`) across Net Worth, Account Cards, and Recent Activity. **Enabled by default on app launch.** 100% monochrome obsidian glass (no color):
     - **Active (ON):** Luminous illuminated white frosted glass platter (`0x32FFFFFF`), a crisp 1.2px bright white specular border ring (`Border.all(color: Colors.white.withOpacity(0.55), width: 1.2)`), soft 10px white photonic halo, bold white `#FFFFFF` slashed eye, and bold "Hidden" text.
     - **Inactive (OFF):** Reverts to dark translucent obsidian glass, zero border, zero halo, and muted slate `#8E93A2` (`0.55` opacity) icon and text.
  4. **Export:** `CupertinoIcons.square_arrow_up` — label "Export". Triggers encrypted vault ledger export.

### Circle-to-Long-Pill Morphing Geometry & Continuous Coordinate Trajectory
- **Non-Linear Scroll Response:**
  - Range: Extended to `75.0 px` of scroll travel.
  - Easing: `Curves.easeInOutCubic.transform(progress)` for graceful acceleration and deceleration (eliminating linear robotic motion).
- **Resting Circle (`scroll == 0`):**
  - Dimensions: Width `68.0 px`, Height `68.0 px` (enlarged for prominent tactile presence).
  - Shape: `LiquidOval()` (mathematical ellipse/circle via `sdfEllipse`). Crucially prevents squircle flattening on tap-and-hold—even under 1.5x press scale and viscous drag deformation, it stays a **100% true circle**!
  - Icon: Top-centered at `Y = 24.0`, size `24.0 px`.
  - Label: Bottom-centered at `Y = 47.5`, size `10.5 px`.
- **Scrolled Long Pill (`scroll >= 75 px`):**
  - Dimensions: Width `76.0 px`, Height `36.0 px` (true elongated stadium capsule).
  - Geometry: Smooth continuous morphing from `68.0 × 68.0 px` true circle at rest to `76.0 × 36.0 px` long pill when scrolled.
  - Shape: `LiquidRoundedRectangle(borderRadius: 100.0)`. Clamped dynamically to `min(w,h)/2 = 18.0` in the shader for smooth semicircular ends.
  - **Tri-Center Vertical Lock ($y = 18.0\text{ px}$):**
    - Center of pill capsule: `currentH / 2.0 = 18.0 px`
    - Center of icon: `iconCenterY = currentH / 2.0 = 18.0 px` (top: `18.0 - iconSize / 2`)
    - Center of text container: `labelCenterY = currentH / 2.0 = 18.0 px` (top: `18.0 - 7.0`)
    - Eliminates all manual baseline guesswork by mathematically locking the vertical center of the icon, the vertical center of the text, and the vertical center of the pill to the exact same midline.
  - Horizontal Layout: Icon left-aligned at `left: 8.5 px`, label right-aligned at `left: 26.5 px`, `right: 6.0 px`.
- **Fluid Continuous Interpolation (Zero Jumps):**
  - Both Icon and Label positions are continuously interpolated at every sub-pixel using `lerpDouble`.
  - Eliminates the previous discrete threshold jump, producing a continuous arc where the icon glides from top-center to left-middle while the label glides from bottom-center to right-middle.
- **Zero White Press Tint (Across All Buttons & Navbar '+' Droplet):**
  - Explicit `GlassButton.custom(pressLightColor: Colors.transparent, glowRadius: 0.0, ambientBaseLight: 0.0)` and global `GlassThemeData` eliminate the white specular highlight flash on tap-and-hold. Fluid spatial inflation and stretch are the pure, tactile touch feedback.

### Scroll-Under Optics & Zero-Clip Overhead Stretch
- **Zero-Clip Overhead Overlap:** Placed in unconstrained foreground layer with `Stack(clipBehavior: Clip.none)`. Tapping and dragging droplets upward stretches and morphs them freely over the bottom boundary of the Net Worth Card without any horizontal slicing or clipping.
- **Scroll Under:** Accounts Carousel and Recent Activity glide under the floating pills with real-time backdrop refraction and optical blurring.

### Surface Tension Metaball Bridging & Press-Gated Merging (No Z-Order Stacking)
- **Problem Solved:** When buttons had `useOwnLayer: true`, Flutter drew each button on an independent compositing layer, causing Z-index order stacking (Search rendered above Scanner and under Privacy, clipping when overlapped).
- **Grouped Liquid Pass & Zero-Glow Dynamic Isolation:**
  - **Identical Material Optics:** All buttons and the ancestor `AdaptiveLiquidGlassLayer` share identical `LiquidGlassSettings` (`glassColor: Color(0x0AFFFFFF)`, `lightIntensity: 0.15`, `ambientStrength: 0.2`). Even when layer isolation is active, there is zero material discrepancy or brightness flare.
  - **Circle Mode Stability (`scrollProgress == 0.0`):** `useOwnLayer` is strictly `false` for all 4 circular buttons at rest. The generous `33.3 px` gap prevents accidental bridging ($18.0 < 33.3$), while holding Scanner never switches Hidden's layer or triggers highlight popping.
  - **Pill Mode Isolation (`scrollProgress > 0.0`):** Because the 76px pills sit closer together (~16px gap), any button distant from active touches ($|j - i| > 1$) is isolated with `useOwnLayer: true`. Holding Export allows Export and Privacy to merge with fluid surface tension (`blendAmount: 18.0`), while Scanner and Search remain completely separate.
  - **Failsafe Release Choreography:** When the pointer is released, the isolation set is held until the 220ms `_blendController` reverse animation finishes at `0.0`, ensuring distant buttons never bridge during the fade-out.
