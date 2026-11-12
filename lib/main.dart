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
    with SingleTickerProviderStateMixin {
  late AnimationController _dialController;
  late Animation<double> _rotationAnimation;
  late Animation<double> _transferAnim;
  late Animation<double> _incomeAnim;
  late Animation<double> _expenseAnim;
  late Animation<double> _scrimAnim;
  bool _isDialOpen = false;

  @override
  void initState() {
    super.initState();

    _dialController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
      reverseDuration: const Duration(milliseconds: 220),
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
    super.dispose();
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

  void _openAddAccountSheet() {
    HapticFeedback.lightImpact();
    if (_isDialOpen) {
      _closeDial();
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddAccountSheet(
        vaultState: widget.vaultState,
      ),
    );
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

              // 4. Official Liquid Glass Tab Bar (With obsidian smoke tint & fluid spring physics)
              Positioned(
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
              ),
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
