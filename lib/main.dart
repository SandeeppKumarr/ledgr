import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'presentation/screens/analytics/analytics_screen.dart';
import 'presentation/screens/budgets/budgets_screen.dart';
import 'presentation/screens/budgets/widgets/add_budget_sheet.dart';
import 'presentation/screens/ledger/ledger_screen.dart';
import 'presentation/screens/log_transaction/log_transaction_sheet.dart';
import 'presentation/screens/overview/overview_screen.dart';
import 'presentation/screens/overview/widgets/add_account_sheet.dart';
import 'state/vault_state.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppColors.background,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  // Pre-warms liquid glass fragment shaders in parallel without monitor auto-degrading
  await LiquidGlassWidgets.initialize(enablePerformanceMonitor: false);

  final vaultState = VaultState();
  await vaultState.initialize();

  runApp(
    LiquidGlassWidgets.wrap(
      adaptiveQuality: false, // Prevents degrading to minimal on drag/hold
      brightnessResolver: Theme.maybeBrightnessOf,
      theme: const GlassThemeData(),
      child: LedgrApp(vaultState: vaultState),
    ),
  );
}

class LedgrApp extends StatelessWidget {
  final VaultState vaultState;

  const LedgrApp({super.key, required this.vaultState});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ledgr',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: MainShell(vaultState: vaultState),
    );
  }
}

class MainShell extends StatefulWidget {
  final VaultState vaultState;

  const MainShell({super.key, required this.vaultState});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell>
    with TickerProviderStateMixin {
  late AnimationController _dialController;
  late AnimationController _morphController;
  late Animation<double> _rotationAnimation;
  late Animation<double> _transferAnim;
  late Animation<double> _incomeAnim;
  late Animation<double> _expenseAnim;
  late Animation<double> _scrimAnim;
  late Animation<double> _morphAnimation;
  bool _isDialOpen = false;
  bool _isNavbarMorphed = false;
  bool _isDragging = false;
  double _dragHeight = 330.0;
  double _dragTouchOffsetFromTop = 0.0;
  double _dragStartY = 0.0;

  @override
  void initState() {
    super.initState();

    _dialController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
      reverseDuration: const Duration(milliseconds: 320),
    );

    _morphController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
      reverseDuration: const Duration(milliseconds: 800),
    );

    _morphAnimation = CurvedAnimation(
      parent: _morphController,
      curve: Curves.easeInOutCubic,
      reverseCurve: Curves.easeInOutCubic,
    );

    // Rotates '+' into '×' (45 degrees = 0.125 turns)
    _rotationAnimation = Tween<double>(begin: 0.0, end: 0.125).animate(
      CurvedAnimation(
        parent: _dialController,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeInOutCubic,
      ),
    );

    _transferAnim = CurvedAnimation(
      parent: _dialController,
      curve: const Interval(0.0, 0.70, curve: Curves.easeOutBack),
      reverseCurve: const Interval(0.0, 0.60, curve: Curves.easeInCubic),
    );

    _incomeAnim = CurvedAnimation(
      parent: _dialController,
      curve: const Interval(0.15, 0.85, curve: Curves.easeOutBack),
      reverseCurve: const Interval(0.15, 0.75, curve: Curves.easeInCubic),
    );

    _expenseAnim = CurvedAnimation(
      parent: _dialController,
      curve: const Interval(0.30, 1.0, curve: Curves.easeOutBack),
      reverseCurve: const Interval(0.30, 1.0, curve: Curves.easeInCubic),
    );

    _scrimAnim = CurvedAnimation(
      parent: _dialController,
      curve: Curves.easeOut,
      reverseCurve: Curves.easeIn,
    );
  }

  @override
  void dispose() {
    _dialController.dispose();
    _morphController.dispose();
    super.dispose();
  }

  void _openAddAccountSheet() {
    HapticFeedback.lightImpact();
    if (_isDialOpen) {
      _closeDial();
    }
    _isDragging = false;
    _dragHeight = 330.0;
    _dragStartY = 0.0;
    setState(() => _isNavbarMorphed = true);
    _morphController.forward();
  }

  void _closeNavbarMorph() {
    HapticFeedback.lightImpact();
    FocusScope.of(context).unfocus();
    _isDragging = false;
    _morphController.reverse().then((_) {
      if (mounted) {
        setState(() {
          _isNavbarMorphed = false;
          _isDragging = false;
        });
      }
    });
  }

  void _onPointerDown(PointerDownEvent event) {
    if (_morphController.isAnimating) {
      _morphController.stop();
    }
    final screenH = MediaQuery.of(context).size.height;
    final cardBottomY = screenH - 20.0;
    const targetHeight = 330.0;

    final currentH = _isDragging
        ? _dragHeight
        : lerpDouble(
            64.0,
            targetHeight,
            const Interval(0.28, 1.0, curve: Curves.easeInOutCubic)
                .transform(_morphAnimation.value),
          )!;
    final currentTopY = cardBottomY - currentH;

    _dragTouchOffsetFromTop = event.position.dy - currentTopY;
    _dragStartY = event.position.dy;
    _dragHeight = currentH;
    setState(() => _isDragging = true);
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (!_isDragging) return;

    final screenH = MediaQuery.of(context).size.height;
    final cardBottomY = screenH - 20.0;
    const targetHeight = 330.0;

    final desiredTopY = event.position.dy - _dragTouchOffsetFromTop;
    final newHeight = (cardBottomY - desiredTopY).clamp(64.0, targetHeight);

    // AUTO-FINISH: If dragged sufficiently down (below 150px / ~32% remaining height):
    // Smoothly finish the close animation at the same luxurious speed as background tap
    if (newHeight <= 150.0) {
      _isDragging = false;
      final progress = ((newHeight - 64.0) / (targetHeight - 64.0)).clamp(0.0, 1.0);
      _morphController.value = progress;
      HapticFeedback.lightImpact();
      FocusScope.of(context).unfocus();
      final remainingMs = (progress * 750).clamp(480.0, 750.0).toInt();
      _morphController.animateTo(
        0.0,
        duration: Duration(milliseconds: remainingMs),
        curve: Curves.easeInOutCubic,
      ).then((_) {
        if (mounted) {
          setState(() {
            _isNavbarMorphed = false;
            _isDragging = false;
          });
        }
      });
      return;
    }

    setState(() {
      _dragHeight = newHeight;
    });
  }

  void _onPointerUp(PointerUpEvent event) {
    if (!_isDragging) return;
    _finishDrag(event.position.dy);
  }

  void _onPointerCancel(PointerCancelEvent event) {
    if (!_isDragging) return;
    _finishDrag(event.position.dy);
  }

  void _finishDrag(double currentY) {
    const targetHeight = 330.0;
    final progress =
        ((_dragHeight - 64.0) / (targetHeight - 64.0)).clamp(0.0, 1.0);

    setState(() => _isDragging = false);

    // If dragged downward by more than 40px or progress is below 70%:
    // Finish slowly and smoothly at the same pace as tapping the background
    if (progress < 0.70 || (currentY - _dragStartY) > 40.0) {
      HapticFeedback.lightImpact();
      FocusScope.of(context).unfocus();
      _morphController.value = progress;
      final remainingMs = (progress * 800).clamp(520.0, 800.0).toInt();
      _morphController.animateTo(
        0.0,
        duration: Duration(milliseconds: remainingMs),
        curve: Curves.easeInOutCubic,
      ).then((_) {
        if (mounted) {
          setState(() {
            _isNavbarMorphed = false;
            _isDragging = false;
          });
        }
      });
    } else {
      _morphController.value = progress;
      final remainingMs =
          ((1.0 - progress) * 350).clamp(180.0, 350.0).toInt();
      _morphController.animateTo(
        1.0,
        duration: Duration(milliseconds: remainingMs),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Widget _buildMorphNavbarTabs(int selectedIndex, double opacity) {
    if (opacity <= 0.001) return const SizedBox.shrink();

    // Exact tab alignment mapping for 4 items (-1.0, -1/3, 1/3, 1.0)
    final alignX = switch (selectedIndex) {
      0 => -1.0,
      1 => -1.0 / 3.0,
      2 => 1.0 / 3.0,
      _ => 1.0,
    };

    return Opacity(
      opacity: opacity,
      child: SizedBox(
        height: 64.0,
        child: Stack(
          children: [
            // Exact AnimatedGlassIndicator matching GlassTabBar.bottom
            AnimatedGlassIndicator(
              velocity: 0.0,
              itemCount: 4,
              alignment: Alignment(alignX, 0),
              thickness: 0.0,
              quality: GlassQuality.premium,
              indicatorColor: const Color(0x38FFFFFF),
              isBackgroundIndicator: false,
              paintBackground: true,
              paintGlass: false,
              innerBlur: 0.0,
              padding: const EdgeInsets.all(4),
              borderRadius: 28.0,
            ),

            // Tab items with exact 4px padding and FittedBox centering
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                children: [
                  Expanded(child: _buildMorphTabItem(0, Icons.grid_view_rounded, 'Overview', selectedIndex == 0)),
                  Expanded(child: _buildMorphTabItem(1, Icons.folder_outlined, 'Ledger', selectedIndex == 1)),
                  Expanded(child: _buildMorphTabItem(2, Icons.donut_large_rounded, 'Analytics', selectedIndex == 2)),
                  Expanded(child: _buildMorphTabItem(3, Icons.tune_rounded, 'Budgets', selectedIndex == 3)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMorphTabItem(int index, IconData icon, String label, bool isSelected) {
    return SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 21.0,
              color: isSelected ? Colors.white : const Color(0xFF8E93A2),
            ),
            const SizedBox(height: 3.0),
            Text(
              label,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? Colors.white : const Color(0xFF8E93A2),
                fontFamily: 'PlusJakartaSans',
                letterSpacing: -0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _toggleDial() {
    HapticFeedback.lightImpact();
    if (_isDialOpen) {
      _closeDial();
    } else {
      _openDial();
    }
  }

  void _onExtraButtonPressed() {
    HapticFeedback.lightImpact();
    if (widget.vaultState.currentTabIndex == 3) {
      _openAddBudgetSheet();
    } else {
      _toggleDial();
    }
  }

  void _openAddBudgetSheet() {
    if (_isDialOpen) {
      _closeDial();
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddBudgetSheet(
        onSave: (cat, limit) => widget.vaultState.updateBudget(category: cat, limitCents: limit),
      ),
    );
  }

  void _openDial() {
    setState(() => _isDialOpen = true);
    _dialController.forward();
  }

  void _closeDial() {
    _dialController.reverse().then((_) {
      if (mounted) {
        setState(() => _isDialOpen = false);
      }
    });
  }

  void _onPillTap(String action) {
    HapticFeedback.mediumImpact();
    _closeDial();
    _openLogSheet(action);
  }

  void _openLogSheet([String initialType = 'EXPENSE']) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => LogTransactionSheet(
        vaultState: widget.vaultState,
        initialType: initialType,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.vaultState,
      builder: (context, _) {
        if (widget.vaultState.isLoading) {
          return const Scaffold(
            backgroundColor: AppColors.background,
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(AppColors.cyan),
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Loading your finances...',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                      fontFamily: 'PlusJakartaSans',
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        final currentTab = widget.vaultState.currentTabIndex;
        final bottomInset = MediaQuery.of(context).padding.bottom;
        const barHeight = 64.0;
        const verticalPadding = 20.0;
        final pillsBottomOffset = bottomInset + verticalPadding + barHeight + 22.0;

        return Scaffold(
          backgroundColor: AppColors.background,
          body: Stack(
            children: [
              // 1. Screens IndexedStack
              IndexedStack(
                index: currentTab,
                children: [
                  OverviewScreen(
                    vaultState: widget.vaultState,
                    onLogEntryPressed: () => _openLogSheet('EXPENSE'),
                    onAddAccountPressed: _openAddAccountSheet,
                    onNavigateTab: (index) => widget.vaultState.switchTab(index),
                  ),
                  LedgerScreen(
                    vaultState: widget.vaultState,
                    onLogEntryPressed: () => _openLogSheet('EXPENSE'),
                  ),
                  AnalyticsScreen(
                    vaultState: widget.vaultState,
                  ),
                  BudgetsScreen(
                    vaultState: widget.vaultState,
                  ),
                ],
              ),

              // 2. Full-Screen Tap-to-Dismiss Scrim (Crystal clear, NO blur)
              if (_isDialOpen)
                Positioned.fill(
                  child: GestureDetector(
                    onTap: _closeDial,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      color: Colors.transparent,
                    ),
                  ),
                ),

              // 3. Staggered Speed Dial Liquid Glass Pills (Right-aligned, strictly above bar)
              if (_isDialOpen)
                Positioned(
                  right: 16.0,
                  bottom: pillsBottomOffset,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildSpeedDialPill(
                        label: 'Expense',
                        animation: _expenseAnim,
                        onTap: () => _onPillTap('EXPENSE'),
                      ),
                      const SizedBox(height: 12),
                      _buildSpeedDialPill(
                        label: 'Income',
                        animation: _incomeAnim,
                        onTap: () => _onPillTap('INCOME'),
                      ),
                      const SizedBox(height: 12),
                      _buildSpeedDialPill(
                        label: 'Transfer',
                        animation: _transferAnim,
                        onTap: () => _onPillTap('TRANSFER'),
                      ),
                    ],
                  ),
                ),

              // 4. Resting Official Liquid Glass Tab Bar (Shown when NOT morphing)
              AnimatedBuilder(
                animation: _morphAnimation,
                builder: (context, child) {
                  final morph = _morphAnimation.value;
                  if (morph >= 0.001) return const SizedBox.shrink();
                  return Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: GlassTabBar.bottom(
                      selectedIndex: currentTab,
                      onTabSelected: (index) {
                        if (_isDialOpen) _closeDial();
                        widget.vaultState.switchTab(index);
                      },
                      horizontalPadding: 16,
                      verticalPadding: verticalPadding,
                      barHeight: barHeight,
                      spacing: 10,
                      // Obsidian liquid smoke glass settings (deep translucent, NOT white-washed)
                      settings: const LiquidGlassSettings(
                        glassColor: Color(0x0AFFFFFF),
                        thickness: 24,
                        blur: 1.5,
                        chromaticAberration: 0.015,
                        saturation: 1.6,
                        lightIntensity: 0.15,
                        ambientStrength: 0.2,
                      ),
                      // Active indicator pill: elevated, a little whiter frosted glass highlight
                      indicatorColor: const Color(0x38FFFFFF),
                      indicatorSettings: const LiquidGlassSettings(
                        glassColor: Color(0x40FFFFFF),
                        thickness: 24,
                        blur: 2.0,
                        chromaticAberration: 0.01,
                        lightIntensity: 0.40,
                        ambientStrength: 0.35,
                      ),
                      // Lock quality to premium so it never degrades to minimal during drag/hold
                      quality: GlassQuality.premium,
                      backgroundQuality: GlassQuality.premium,
                      // Slower, smoother, more luxurious spring transition
                      springDescription: GlassSpring.snappy(
                        duration: const Duration(milliseconds: 550),
                      ),
                      selectedIconColor: Colors.white,
                      unselectedIconColor: const Color(0xFF8E93A2),
                      selectedLabelColor: Colors.white,
                      unselectedLabelColor: const Color(0xFF8E93A2),
                      labelFontSize: 9.5,
                      iconSize: 21.0,
                      iconLabelSpacing: 3.0,
                      selectedLabelStyle: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'PlusJakartaSans',
                        letterSpacing: -0.2,
                      ),
                      unselectedLabelStyle: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w500,
                        fontFamily: 'PlusJakartaSans',
                        letterSpacing: -0.2,
                      ),
                      // Detached circular liquid glass FAB with rotating '+' to '×' (or Budget action on Budgets tab)
                      extraButton: GlassTabBarExtraButton(
                        icon: AnimatedBuilder(
                          animation: _rotationAnimation,
                          builder: (context, _) {
                            final angle = currentTab == 3 ? 0.0 : (_rotationAnimation.value * 2 * math.pi);
                            return Transform.rotate(
                              angle: angle,
                              child: const Icon(
                                Icons.add_rounded,
                                color: Colors.white,
                                size: 28,
                              ),
                            );
                          },
                        ),
                        label: 'Add',
                        size: 64,
                        placement: GlassExtraButtonPlacement.right,
                        onTap: _onExtraButtonPressed,
                      ),
                      tabs: const [
                        GlassTab(
                          icon: Icon(Icons.grid_view_rounded),
                          label: 'Overview',
                        ),
                        GlassTab(
                          icon: Icon(Icons.folder_outlined),
                          label: 'Ledger',
                        ),
                        GlassTab(
                          icon: Icon(Icons.donut_large_rounded),
                          label: 'Analytics',
                        ),
                        GlassTab(
                          icon: Icon(Icons.tune_rounded),
                          label: 'Budgets',
                        ),
                      ],
                    ),
                  );
                },
              ),

              // 5. Morphing Navbar & Plus Button (Liquid Droplet Merging & Upward Expansion)
              if (_isNavbarMorphed || _morphAnimation.value > 0.001 || _isDragging) ...[
                // Translucent full-screen dim scrim (Uniform, deep ambient dimming behind entire card)
                Positioned.fill(
                  child: GestureDetector(
                    onTap: _closeNavbarMorph,
                    behavior: HitTestBehavior.opaque,
                    child: AnimatedBuilder(
                      animation: _morphAnimation,
                      builder: (context, _) {
                        final progress = _isDragging
                            ? ((_dragHeight - 64.0) / (330.0 - 64.0)).clamp(0.0, 1.0)
                            : _morphAnimation.value;
                        final alpha = (progress * 0.50).clamp(0.0, 0.50);
                        return Container(color: Colors.black.withOpacity(alpha));
                      },
                    ),
                  ),
                ),

                // Animated Choreography: Droplet Coalescence & Expansion
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _morphAnimation,
                    builder: (context, _) {
                      const currentBottom = 20.0; // Strictly matches GlassTabBar.bottom resting position
                      const targetHeight = 330.0; // Fits full card with zero wasted space

                      final double currentRight;
                      final double fabRight;
                      final double fabScaleX;
                      final double fabScaleY;
                      final double plusAngle;
                      final double plusOpacity;
                      final double fabOpacity;
                      final double navIconsOpacity;
                      final double currentHeight;
                      final double currentRadius;
                      final double contentProgress;
                      final double phase2;
                      final double dynamicBlend;

                      if (_isDragging) {
                        final dragProgress = ((_dragHeight - 64.0) / (targetHeight - 64.0)).clamp(0.0, 1.0);
                        currentHeight = _dragHeight;
                        currentRadius = lerpDouble(32.0, 24.0, dragProgress)!;
                        phase2 = dragProgress;

                        if (dragProgress < 0.38) {
                          final p1 = (dragProgress / 0.38).clamp(0.0, 1.0);
                          currentRight = lerpDouble(90.0, 16.0, p1)!;
                          final attraction = math.sin(p1 * math.pi);
                          fabRight = 16.0 + (attraction * 8.0);
                          fabScaleX = 1.0 + (attraction * 0.16);
                          fabScaleY = 1.0 - (attraction * 0.10);
                          fabOpacity = (1.0 - (p1 - 0.70) / 0.30).clamp(0.0, 1.0);
                          plusOpacity = (1.0 - p1 * 2.8).clamp(0.0, 1.0);
                          plusAngle = p1 * 0.35;
                          dynamicBlend = const Interval(0.08, 0.50, curve: Curves.easeInOutCubic).transform(p1) * 28.0;
                        } else {
                          currentRight = 16.0;
                          fabOpacity = 0.0;
                          fabRight = 16.0;
                          fabScaleX = 1.0;
                          fabScaleY = 1.0;
                          plusOpacity = 0.0;
                          plusAngle = 0.0;
                          dynamicBlend = 28.0;
                        }

                        navIconsOpacity = (1.0 - (dragProgress / 0.20)).clamp(0.0, 1.0);
                        contentProgress = ((dragProgress - 0.22) / 0.78).clamp(0.0, 1.0);
                      } else {
                        final morph = _morphAnimation.value;
                        if (morph <= 0.001) return const SizedBox.shrink();

                        // Phase 1: 0.0 to 0.38 -> Droplets attract, stretch, bridge, and merge
                        final phase1 = const Interval(0.0, 0.38, curve: Curves.easeInOutCubic).transform(morph);
                        currentRight = lerpDouble(90.0, 16.0, phase1)!;
                        final attraction = math.sin(phase1 * math.pi);
                        fabRight = 16.0 + (attraction * 8.0);
                        fabScaleX = 1.0 + (attraction * 0.16);
                        fabScaleY = 1.0 - (attraction * 0.10);
                        plusAngle = phase1 * 0.35;
                        plusOpacity = (1.0 - phase1 * 2.8).clamp(0.0, 1.0);
                        fabOpacity = (1.0 - (phase1 - 0.70) / 0.30).clamp(0.0, 1.0);
                        navIconsOpacity = (1.0 - (morph / 0.28)).clamp(0.0, 1.0);
                        dynamicBlend = const Interval(0.08, 0.50, curve: Curves.easeInOutCubic).transform(phase1) * 28.0;

                        // Phase 2: 0.28 to 1.0 -> Top border expanding upwards (BOTTOM BORDER NEVER MOVES!)
                        phase2 = const Interval(0.28, 1.0, curve: Curves.easeInOutCubic).transform(morph);
                        currentHeight = lerpDouble(64.0, targetHeight, phase2)!;
                        currentRadius = lerpDouble(32.0, 24.0, phase2)!;
                        // Fade in only once card is tall enough (> 220px) to prevent button overflow
                        contentProgress = const Interval(0.52, 1.0, curve: Curves.easeOutCubic).transform(morph);
                      }

                      return AdaptiveLiquidGlassLayer(
                        settings: LiquidGlassSettings(
                          glassColor: Color.lerp(const Color(0x0AFFFFFF), const Color(0x22FFFFFF), phase2)!,
                          thickness: 24,
                          blur: 1.5,
                          chromaticAberration: 0.015,
                          saturation: 1.6,
                          lightIntensity: lerpDouble(0.15, 0.45, phase2)!,
                          ambientStrength: lerpDouble(0.20, 0.40, phase2)!,
                        ),
                        quality: GlassQuality.premium,
                        blendAmount: dynamicBlend, // Smooth dynamic blend from 0 to 28 (zero resting snap!)
                        clipExpansion: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            // 1. The '+' Circular FAB Droplet (Stretches, bridges, and merges)
                            if (fabOpacity > 0.001)
                              Positioned(
                                right: fabRight,
                                bottom: currentBottom,
                                width: 64,
                                height: 64,
                                child: Opacity(
                                  opacity: fabOpacity,
                                  child: Transform.scale(
                                    scaleX: fabScaleX,
                                    scaleY: fabScaleY,
                                    alignment: Alignment.center,
                                    child: AdaptiveGlass.grouped(
                                      shape: const LiquidOval(),
                                      quality: GlassQuality.premium,
                                      child: Center(
                                        child: Opacity(
                                          opacity: plusOpacity,
                                          child: Transform.rotate(
                                            angle: plusAngle,
                                            child: const Icon(
                                              Icons.add_rounded,
                                              color: Colors.white,
                                              size: 28,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                            // 2. The Main Navbar Droplet (Expands rightward, merges with FAB, then expands upward into sheet)
                            Positioned(
                              left: 16.0,
                              right: currentRight,
                              bottom: currentBottom,
                              height: currentHeight,
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(currentRadius),
                                  color: Color.lerp(Colors.transparent, const Color(0x38192236), phase2)!,
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.18 * phase2),
                                    width: 1.0,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.50 * phase2),
                                      blurRadius: 30 * phase2,
                                      offset: Offset(0, 8 * phase2),
                                    ),
                                  ],
                                ),
                                child: AdaptiveGlass.grouped(
                                  shape: LiquidRoundedRectangle(borderRadius: currentRadius),
                                  quality: GlassQuality.premium,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(currentRadius),
                                    child: Stack(
                                      children: [
                                        // Resting navbar tabs with active indicator and labels (fades out during Phase 1)
                                        if (navIconsOpacity > 0.001)
                                          Positioned(
                                            left: 0,
                                            right: 0,
                                            top: 0,
                                            height: 64.0,
                                            child: _buildMorphNavbarTabs(currentTab, navIconsOpacity),
                                          ),

                                        // Card Content (strictly clipped and faded in once height permits)
                                        if (contentProgress > 0.001 || _isDragging)
                                          Positioned.fill(
                                            child: Opacity(
                                              opacity: contentProgress,
                                              child: AddAccountSheet(
                                                vaultState: widget.vaultState,
                                                onClose: _closeNavbarMorph,
                                                isEmbedded: true,
                                              ),
                                            ),
                                          ),

                                        // Dedicated top handle drag overlay (raw pointer capture: never lost, never cancelled)
                                        Positioned(
                                          left: 0,
                                          right: 0,
                                          top: 0,
                                          height: 64.0,
                                          child: Listener(
                                            behavior: HitTestBehavior.translucent,
                                            onPointerDown: _onPointerDown,
                                            onPointerMove: _onPointerMove,
                                            onPointerUp: _onPointerUp,
                                            onPointerCancel: _onPointerCancel,
                                            child: const SizedBox.expand(),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  // Speed Dial Liquid Glass Pill (Matching navbar fluid glass design)
  Widget _buildSpeedDialPill({
    required String label,
    required Animation<double> animation,
    required VoidCallback onTap,
  }) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final val = animation.value;
        if (val <= 0.001) return const SizedBox.shrink();

        return Opacity(
          opacity: val.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, 24 * (1.0 - val)),
            child: Transform.scale(
              scale: 0.85 + (val * 0.15),
              alignment: Alignment.centerRight,
              child: GlassButton.custom(
                onTap: onTap,
                width: 118,
                height: 44,
                shape: const LiquidRoundedRectangle(borderRadius: 22.0),
                settings: const LiquidGlassSettings(
                  glassColor: Color(0x28FFFFFF),
                  thickness: 24,
                  blur: 2.0,
                  chromaticAberration: 0.012,
                  saturation: 1.6,
                  lightIntensity: 0.35,
                  ambientStrength: 0.30,
                  shadowElevation: 10.0,
                ),
                quality: GlassQuality.premium,
                useOwnLayer: true,
                child: Center(
                  child: Text(
                    label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'PlusJakartaSans',
                      letterSpacing: 0.1,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
