import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class LiquidBottomBar extends StatefulWidget {
  final int currentIndex;
  final Function(int) onTabSelected;
  final Function(String type) onActionSelected;

  const LiquidBottomBar({
    super.key,
    required this.currentIndex,
    required this.onTabSelected,
    required this.onActionSelected,
  });

  @override
  State<LiquidBottomBar> createState() => _LiquidBottomBarState();
}

class _LiquidBottomBarState extends State<LiquidBottomBar>
    with TickerProviderStateMixin {
  // Speed Dial Controller
  late AnimationController _dialController;
  late Animation<double> _rotationAnimation;
  late Animation<double> _transferAnimation;
  late Animation<double> _incomeAnimation;
  late Animation<double> _expenseAnimation;
  late Animation<double> _scrimAnimation;

  // Spring Tab Lens Controller & Interactive Drag State
  late AnimationController _tabAnimController;
  late Animation<double> _tabAnimation;
  double _pillPosition = 0.0;
  bool _isDraggingPill = false;
  int _lastHapticTabIndex = 0;
  double _dragVelocityX = 0.0;

  bool _isDialOpen = false;

  @override
  void initState() {
    super.initState();
    _pillPosition = widget.currentIndex.toDouble();
    _lastHapticTabIndex = widget.currentIndex;

    // Tab spring controller with snappy organic iOS spring physics
    _tabAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _tabAnimation = Tween<double>(
      begin: _pillPosition,
      end: _pillPosition,
    ).animate(
      CurvedAnimation(
        parent: _tabAnimController,
        curve: Curves.easeOutBack,
      ),
    )..addListener(() {
        if (!_isDraggingPill) {
          setState(() {
            _pillPosition = _tabAnimation.value;
          });
        }
      });

    // Speed dial controller
    _dialController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
      reverseDuration: const Duration(milliseconds: 220),
    );

    // FAB rotation from + to × (45 degrees = 0.125 turns)
    _rotationAnimation = Tween<double>(begin: 0.0, end: 0.125).animate(
      CurvedAnimation(
        parent: _dialController,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeInOutCubic,
      ),
    );

    // Staggered launch physics for 3 speed-dial pills
    _transferAnimation = CurvedAnimation(
      parent: _dialController,
      curve: const Interval(0.0, 0.70, curve: Curves.easeOutBack),
      reverseCurve: const Interval(0.0, 0.60, curve: Curves.easeInOut),
    );

    _incomeAnimation = CurvedAnimation(
      parent: _dialController,
      curve: const Interval(0.15, 0.85, curve: Curves.easeOutBack),
      reverseCurve: const Interval(0.15, 0.75, curve: Curves.easeInOut),
    );

    _expenseAnimation = CurvedAnimation(
      parent: _dialController,
      curve: const Interval(0.30, 1.0, curve: Curves.easeOutBack),
      reverseCurve: const Interval(0.30, 1.0, curve: Curves.easeInOut),
    );

    _scrimAnimation = CurvedAnimation(
      parent: _dialController,
      curve: Curves.easeOut,
      reverseCurve: Curves.easeIn,
    );
  }

  @override
  void didUpdateWidget(covariant LiquidBottomBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentIndex != oldWidget.currentIndex && !_isDraggingPill) {
      _animatePillTo(widget.currentIndex.toDouble());
    }
  }

  void _animatePillTo(double targetIndex) {
    _tabAnimController.stop();
    _tabAnimation = Tween<double>(begin: _pillPosition, end: targetIndex).animate(
      CurvedAnimation(
        parent: _tabAnimController,
        curve: Curves.easeOutBack,
      ),
    );
    _tabAnimController.forward(from: 0.0);
  }

  @override
  void dispose() {
    _dialController.dispose();
    _tabAnimController.dispose();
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

  void _onPillTap(String type) {
    HapticFeedback.mediumImpact();
    _closeDial();
    widget.onActionSelected(type);
  }

  void _onTabTapped(int index) {
    if (widget.currentIndex != index) {
      HapticFeedback.selectionClick();
      _animatePillTo(index.toDouble());
      widget.onTabSelected(index);
    }
  }

  // --- Horizontal Drag Handlers for Dragging the Liquid Glass Lens ---
  void _onPillDragStart(DragStartDetails details, double tabWidth) {
    _tabAnimController.stop();
    setState(() {
      _isDraggingPill = true;
      _dragVelocityX = 0.0;
    });
    HapticFeedback.lightImpact();
  }

  void _onPillDragUpdate(DragUpdateDetails details, double tabWidth) {
    if (tabWidth <= 0) return;
    setState(() {
      _dragVelocityX = details.delta.dx;
      _pillPosition = (_pillPosition + details.delta.dx / tabWidth).clamp(0.0, 3.0);
    });

    final currentSnapIndex = _pillPosition.round().clamp(0, 3);
    if (currentSnapIndex != _lastHapticTabIndex) {
      _lastHapticTabIndex = currentSnapIndex;
      HapticFeedback.selectionClick();
    }
  }

  void _onPillDragEnd(DragEndDetails details, double tabWidth) {
    final velocity = details.primaryVelocity ?? 0.0;
    int targetIndex = _pillPosition.round().clamp(0, 3);

    // Velocity-based fling snap
    if (velocity.abs() > 400) {
      if (velocity > 0 && targetIndex < 3) {
        targetIndex = (_pillPosition.floor() + 1).clamp(0, 3);
      } else if (velocity < 0 && targetIndex > 0) {
        targetIndex = (_pillPosition.ceil() - 1).clamp(0, 3);
      }
    }

    setState(() {
      _isDraggingPill = false;
      _lastHapticTabIndex = targetIndex;
    });

    _animatePillTo(targetIndex.toDouble());
    widget.onTabSelected(targetIndex);
    HapticFeedback.selectionClick();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.bottomCenter,
      clipBehavior: Clip.none,
      children: [
        // 1. Full Screen Blurred Scrim (active when speed dial is open)
        if (_isDialOpen)
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _scrimAnimation,
              builder: (context, _) {
                final progress = _scrimAnimation.value;
                if (progress <= 0.01) return const SizedBox.shrink();
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _closeDial,
                  child: BackdropFilter(
                    filter: ImageFilter.blur(
                      sigmaX: 18 * progress,
                      sigmaY: 18 * progress,
                    ),
                    child: Container(
                      color: Colors.black.withValues(alpha: 0.65 * progress),
                    ),
                  ),
                );
              },
            ),
          ),

        // 2. The 3 Speed Dial Floating Pills (Right-Aligned, Smoke Glass, No Icons)
        if (_isDialOpen)
          Positioned(
            right: 16,
            bottom: 24 + 58 + 14, // Directly stacked above the circular FAB
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _buildSpeedDialPill(
                  label: 'Expense',
                  type: 'EXPENSE',
                  animation: _expenseAnimation,
                ),
                const SizedBox(height: 10),
                _buildSpeedDialPill(
                  label: 'Income',
                  type: 'INCOME',
                  animation: _incomeAnimation,
                ),
                const SizedBox(height: 10),
                _buildSpeedDialPill(
                  label: 'Transfer',
                  type: 'TRANSFER',
                  animation: _transferAnimation,
                ),
              ],
            ),
          ),

        // 3. Bottom Bar Capsule & Circular FAB Row
        Positioned(
          left: 16,
          right: 16,
          bottom: 24,
          child: Row(
            children: [
              // Left Translucent Liquid Glass Capsule (Overview, Ledger, Analytics, Budgets)
              Expanded(
                child: _buildLiquidGlassCapsule(),
              ),

              const SizedBox(width: 10),

              // Right Circular Translucent Liquid Glass FAB (+)
              _buildLiquidGlassFAB(),
            ],
          ),
        ),
      ],
    );
  }

  // --- Speed Dial Pill (Refined Frosted Smoke Glass, Pure Typography) ---
  Widget _buildSpeedDialPill({
    required String label,
    required String type,
    required Animation<double> animation,
  }) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final val = animation.value;
        if (val <= 0.01) return const SizedBox.shrink();

        final translateY = (1.0 - val) * 36.0;
        final scale = 0.55 + (0.45 * val);
        final opacity = val.clamp(0.0, 1.0);

        return Transform.translate(
          offset: Offset(0, translateY),
          child: Transform.scale(
            scale: scale,
            alignment: Alignment.bottomRight,
            child: Opacity(
              opacity: opacity,
              child: child,
            ),
          ),
        );
      },
      child: _FluidPillButton(
        label: label,
        onTap: () => _onPillTap(type),
      ),
    );
  }

  // --- Translucent Liquid Glass Capsule (Exact Match to User Inspo) ---
  Widget _buildLiquidGlassCapsule() {
    return Container(
      height: 64,
      decoration: BoxDecoration(
        // Truly translucent white-frosted glass (NOT dark opaque paint!)
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.22),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
          child: Container(
            decoration: BoxDecoration(
              // Specular light sheen across top edge
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.white.withValues(alpha: 0.18),
                  Colors.white.withValues(alpha: 0.02),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.4, 1.0],
              ),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final totalWidth = constraints.maxWidth;
                final tabWidth = totalWidth / 4;
                final basePillWidth = tabWidth * 0.90;
                // Fluid stretch physics while dragging
                final dynamicStretch = _isDraggingPill
                    ? (_dragVelocityX.abs() * 1.5).clamp(0.0, 14.0)
                    : 0.0;
                final pillWidth = basePillWidth + dynamicStretch;
                const pillHeight = 48.0;
                // EXACT HEIGHT CENTERED: (64 - 48) / 2 = 8.0
                const topOffset = (64.0 - pillHeight) / 2;

                final leftOffset =
                    _pillPosition * tabWidth + (tabWidth - pillWidth) / 2;

                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragStart: (details) =>
                      _onPillDragStart(details, tabWidth),
                  onHorizontalDragUpdate: (details) =>
                      _onPillDragUpdate(details, tabWidth),
                  onHorizontalDragEnd: (details) =>
                      _onPillDragEnd(details, tabWidth),
                  onTapUp: (details) {
                    final tabIndex =
                        (details.localPosition.dx / tabWidth).floor().clamp(0, 3);
                    _onTabTapped(tabIndex);
                  },
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // 1. Elevated 3D Liquid Glass Selection Pill (Matches Inspo!)
                      Positioned(
                        left: leftOffset,
                        top: topOffset,
                        width: pillWidth,
                        height: pillHeight,
                        child: AnimatedScale(
                          scale: _isDraggingPill ? 1.04 : 1.0,
                          duration: const Duration(milliseconds: 140),
                          curve: Curves.easeOutCubic,
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(24),
                              // Elevated frosted smoke-white glass body
                              color: Colors.white.withValues(alpha: 0.20),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.28),
                                width: 1.0,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.35),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(24),
                              child: BackdropFilter(
                                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                                child: Container(
                                  decoration: BoxDecoration(
                                    // Specular light bevel sheen on upper half
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.white.withValues(alpha: 0.28),
                                        Colors.white.withValues(alpha: 0.06),
                                        Colors.transparent,
                                      ],
                                      stops: const [0.0, 0.45, 1.0],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      // 2. The 4 Interactive Tab Items (Height Centered Column)
                      Row(
                        children: [
                          _buildTabItem(
                            index: 0,
                            icon: Icons.grid_view_rounded,
                            label: 'Overview',
                            width: tabWidth,
                          ),
                          _buildTabItem(
                            index: 1,
                            icon: Icons.folder_outlined,
                            label: 'Ledger',
                            width: tabWidth,
                          ),
                          _buildTabItem(
                            index: 2,
                            icon: Icons.donut_large_rounded,
                            label: 'Analytics',
                            width: tabWidth,
                          ),
                          _buildTabItem(
                            index: 3,
                            icon: Icons.tune_rounded,
                            label: 'Budgets',
                            width: tabWidth,
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTabItem({
    required int index,
    required IconData icon,
    required String label,
    required double width,
  }) {
    // Proximity factor for smooth color/scale interpolation as the pill glides over
    final distance = (_pillPosition - index).abs();
    final proximity = (1.0 - distance).clamp(0.0, 1.0);

    const activeColor = Colors.white;
    const inactiveColor = Color(0xFF9EA3B0);

    final currentColor = Color.lerp(inactiveColor, activeColor, proximity)!;
    final currentScale = 1.0 + (0.05 * proximity);
    final currentWeight = proximity > 0.5 ? FontWeight.w600 : FontWeight.w500;

    return SizedBox(
      width: width,
      height: 64,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Transform.scale(
              scale: currentScale,
              child: Icon(
                icon,
                color: currentColor,
                size: 21,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: currentWeight,
                color: currentColor,
                letterSpacing: -0.2,
                fontFamily: 'PlusJakartaSans',
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- Translucent Liquid Glass FAB (Matching User Inspo Image) ---
  Widget _buildLiquidGlassFAB() {
    return _SpringScaleButton(
      onTap: _toggleDial,
      child: Container(
        width: 58,
        height: 58,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          // Translucent frosted glass matching the capsule
          color: Colors.white.withValues(alpha: 0.10),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.25),
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(29),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white.withValues(alpha: 0.20),
                    Colors.transparent,
                  ],
                ),
              ),
              child: Center(
                child: AnimatedBuilder(
                  animation: _rotationAnimation,
                  builder: (context, child) {
                    return Transform.rotate(
                      angle: _rotationAnimation.value * 2 * 3.141592653589793,
                      child: child,
                    );
                  },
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
    );
  }
}

// ---------------------------------------------------------------------------
// Interactive Spring-Scale Button for FAB
// ---------------------------------------------------------------------------
class _SpringScaleButton extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;

  const _SpringScaleButton({
    required this.child,
    required this.onTap,
  });

  @override
  State<_SpringScaleButton> createState() => _SpringScaleButtonState();
}

class _SpringScaleButtonState extends State<_SpringScaleButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _pressController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _pressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 90),
      reverseDuration: const Duration(milliseconds: 240),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.88).animate(
      CurvedAnimation(
        parent: _pressController,
        curve: Curves.easeInOut,
        reverseCurve: Curves.elasticOut,
      ),
    );
  }

  @override
  void dispose() {
    _pressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _pressController.forward(),
      onTapUp: (_) {
        _pressController.reverse();
        widget.onTap();
      },
      onTapCancel: () => _pressController.reverse(),
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: child,
          );
        },
        child: widget.child,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Speed Dial Fluid Glass Pill Button (Pure Typography, No Icon, Right-Aligned)
// ---------------------------------------------------------------------------
class _FluidPillButton extends StatefulWidget {
  final String label;
  final VoidCallback onTap;

  const _FluidPillButton({
    required this.label,
    required this.onTap,
  });

  @override
  State<_FluidPillButton> createState() => _FluidPillButtonState();
}

class _FluidPillButtonState extends State<_FluidPillButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _pressController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _pressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 80),
      reverseDuration: const Duration(milliseconds: 200),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.92).animate(
      CurvedAnimation(
        parent: _pressController,
        curve: Curves.easeInOut,
        reverseCurve: Curves.easeOutBack,
      ),
    );
  }

  @override
  void dispose() {
    _pressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _pressController.forward(),
      onTapUp: (_) {
        _pressController.reverse();
        widget.onTap();
      },
      onTapCancel: () => _pressController.reverse(),
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) => Transform.scale(
          scale: _scaleAnimation.value,
          alignment: Alignment.centerRight,
          child: child,
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 12),
          decoration: BoxDecoration(
            // Translucent glass body
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.25),
              width: 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.40),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
              child: Text(
                widget.label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                  fontFamily: 'PlusJakartaSans',
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
