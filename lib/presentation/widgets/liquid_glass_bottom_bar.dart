import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_bottom_nav/src/liquid_glass_renderer/liquid_glass_renderer.dart';

class LiquidTabItem {
  final String id;
  final String label;
  final IconData icon;

  const LiquidTabItem({
    required this.id,
    required this.label,
    required this.icon,
  });
}

/// Floating Liquid Glass Navigation Bar matching iOS 26 fluid design.
///
/// Features:
/// 1. Asymmetric viscous fluid stretch tab animation (butter-smooth liquid morph, no elastic wobble).
/// 2. Left liquid glass capsule with 4 navigation tabs.
/// 3. Right detached circular liquid glass FAB with '+' icon.
/// 4. Tap FAB triggers fluid speed dial: 3 right-aligned fluid glass pills flow up,
///    '+' rotates into '×', background blurs and dims.
class LiquidGlassBottomBar extends StatefulWidget {
  final int currentIndex;
  final ValueChanged<int> onTabSelected;
  final ValueChanged<String> onActionSelected;
  final List<LiquidTabItem>? items;

  const LiquidGlassBottomBar({
    super.key,
    required this.currentIndex,
    required this.onTabSelected,
    required this.onActionSelected,
    this.items,
  });

  @override
  State<LiquidGlassBottomBar> createState() => _LiquidGlassBottomBarState();
}

class _LiquidGlassBottomBarState extends State<LiquidGlassBottomBar>
    with TickerProviderStateMixin {
  // Speed Dial Controller
  late AnimationController _dialController;
  late Animation<double> _rotationAnimation;
  late Animation<double> _transferAnim;
  late Animation<double> _incomeAnim;
  late Animation<double> _expenseAnim;
  late Animation<double> _scrimAnim;
  bool _isDialOpen = false;

  // Fluid Tab Transition Controller (Viscous Liquid Stretch)
  late AnimationController _tabController;
  double _pillPosition = 0.0;
  double _startPosition = 0.0;
  double _targetPosition = 0.0;
  bool _isDragging = false;
  double _dragStartX = 0.0;
  double _dragStartPillPos = 0.0;
  int _lastHapticIndex = 0;

  static const double _barHeight = 62.0;
  static const double _fabSize = 62.0;
  static const double _gap = 10.0;

  List<LiquidTabItem> get _items =>
      widget.items ??
      const [
        LiquidTabItem(
          id: 'overview',
          label: 'Overview',
          icon: Icons.grid_view_rounded,
        ),
        LiquidTabItem(
          id: 'ledger',
          label: 'Ledger',
          icon: Icons.folder_outlined,
        ),
        LiquidTabItem(
          id: 'analytics',
          label: 'Analytics',
          icon: Icons.donut_large_rounded,
        ),
        LiquidTabItem(
          id: 'budgets',
          label: 'Budgets',
          icon: Icons.tune_rounded,
        ),
      ];

  @override
  void initState() {
    super.initState();
    _pillPosition = widget.currentIndex.toDouble();
    _startPosition = _pillPosition;
    _targetPosition = _pillPosition;
    _lastHapticIndex = widget.currentIndex;

    // 1. Butter-smooth cubic glide controller (viscous liquid droplet stretch)
    _tabController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    )
      ..addListener(() {
        if (!_isDragging) {
          setState(() {});
        }
      })
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _pillPosition = _targetPosition;
          _startPosition = _targetPosition;
        }
      });

    // 2. Speed Dial Controller
    _dialController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
      reverseDuration: const Duration(milliseconds: 200),
    );

    _rotationAnimation = Tween<double>(begin: 0.0, end: 0.125).animate(
      CurvedAnimation(
        parent: _dialController,
        curve: Curves.easeOutCubic,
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
  void didUpdateWidget(covariant LiquidGlassBottomBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentIndex != oldWidget.currentIndex && !_isDragging) {
      _startTabTransition(widget.currentIndex.toDouble());
    }
  }

  void _startTabTransition(double target) {
    if (_targetPosition == target && _tabController.isAnimating) return;
    if (_tabController.isAnimating) {
      final t = _tabController.value;
      _startPosition = _startPosition + (_targetPosition - _startPosition) * t;
    } else {
      _startPosition = _pillPosition;
    }
    _targetPosition = target;
    _pillPosition = target;
    _tabController.forward(from: 0.0);
  }

  @override
  void dispose() {
    _tabController.dispose();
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
    widget.onActionSelected(action);
  }

  void _onTabTap(int index) {
    if (widget.currentIndex != index) {
      HapticFeedback.selectionClick();
      widget.onTabSelected(index);
      _startTabTransition(index.toDouble());
    }
  }

  // --- Horizontal Drag Handlers for Dragging the Liquid Pill ---
  void _onDragStart(DragStartDetails details, double tabWidth) {
    _tabController.stop();
    setState(() {
      _isDragging = true;
      _dragStartX = details.localPosition.dx;
      _dragStartPillPos = _pillPosition;
    });
    HapticFeedback.lightImpact();
  }

  void _onDragUpdate(DragUpdateDetails details, double tabWidth) {
    if (tabWidth <= 0) return;
    final deltaX = details.localPosition.dx - _dragStartX;
    final newPos = (_dragStartPillPos + deltaX / tabWidth).clamp(0.0, (_items.length - 1).toDouble());
    setState(() {
      _pillPosition = newPos;
    });

    final snapIndex = _pillPosition.round().clamp(0, _items.length - 1);
    if (snapIndex != _lastHapticIndex) {
      _lastHapticIndex = snapIndex;
      HapticFeedback.selectionClick();
    }
  }

  void _onDragEnd(DragEndDetails details, double tabWidth) {
    final velocity = details.primaryVelocity ?? 0.0;
    int target = _pillPosition.round();
    if (velocity < -300) {
      target = _pillPosition.floor();
    } else if (velocity > 300) {
      target = _pillPosition.ceil();
    }
    target = target.clamp(0, _items.length - 1);

    setState(() {
      _isDragging = false;
    });

    if (target != widget.currentIndex) {
      widget.onTabSelected(target);
    }
    _startTabTransition(target.toDouble());
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final totalBottomOffset = bottomInset + 16.0;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // 1. Dimmed & Blurred Scrim when Speed Dial is Open
        if (_isDialOpen)
          Positioned.fill(
            child: GestureDetector(
              onTap: _closeDial,
              behavior: HitTestBehavior.opaque,
              child: AnimatedBuilder(
                animation: _scrimAnim,
                builder: (context, _) {
                  return Opacity(
                    opacity: _scrimAnim.value,
                    child: BackdropFilter(
                      filter: ImageFilter.blur(
                        sigmaX: 16 * _scrimAnim.value,
                        sigmaY: 16 * _scrimAnim.value,
                      ),
                      child: Container(
                        color: Colors.black.withValues(alpha: 0.50 * _scrimAnim.value),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

        // 2. Speed Dial Floating Pills (Expense, Income, Transfer)
        if (_isDialOpen)
          Positioned(
            right: 16.0,
            bottom: totalBottomOffset + _fabSize + 16.0,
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

        // 3. Bottom Bar Row: [Capsule (Expanded)] + [Gap] + [Circular FAB]
        Positioned(
          left: 16.0,
          right: 16.0,
          bottom: totalBottomOffset,
          height: _barHeight,
          child: Row(
            children: [
              // Liquid Glass Left Capsule
              Expanded(
                child: _buildCapsule(),
              ),

              const SizedBox(width: _gap),

              // Liquid Glass Right Circular FAB
              _buildFab(),
            ],
          ),
        ),
      ],
    );
  }

  // --- 1. Capsule Widget (Liquid Glass with Viscous Stretch Tab Slider) ---
  Widget _buildCapsule() {
    return Container(
      height: _barHeight,
      foregroundDecoration: ShapeDecoration(
        shape: LiquidRoundedSuperellipse(
          borderRadius: 31.0,
          side: BorderSide(
            color: Colors.white.withValues(alpha: 0.12),
            width: 1.0,
          ),
        ),
      ),
      child: Stack(
        children: [
          // Liquid Glass Shader Refraction Background
          Positioned.fill(
            child: LiquidGlass.withOwnLayer(
              shape: const LiquidRoundedSuperellipse(borderRadius: 31.0),
              settings: LiquidGlassSettings(
                glassColor: Colors.white.withValues(alpha: 0.04),
                thickness: 28,
                blur: 1.5,
                chromaticAberration: 0.015,
                saturation: 1.6,
                lightIntensity: 0.15,
                ambientStrength: 0.2,
              ),
              child: const SizedBox.expand(),
            ),
          ),

          // Tab Items & Viscous Selection Pill
          LayoutBuilder(
            builder: (context, constraints) {
              final tabCount = _items.length;
              final tabWidth = constraints.maxWidth / tabCount;
              const pillHeight = 48.0;
              const pillTop = (_barHeight - pillHeight) / 2;
              final basePillWidth = tabWidth - 6.0;

              double pillLeft;
              double pillWidth;

              if (_isDragging) {
                pillWidth = basePillWidth;
                pillLeft = _pillPosition * tabWidth + 3.0;
              } else if (_tabController.isAnimating) {
                final t = _tabController.value;
                final startLeft = _startPosition * tabWidth + 3.0;
                final targetLeft = _targetPosition * tabWidth + 3.0;
                final startRight = startLeft + basePillWidth;
                final targetRight = targetLeft + basePillWidth;

                if (_targetPosition >= _startPosition) {
                  // Moving right: leading right edge shoots forward, trailing left edge lags
                  final lead = Curves.easeOutCubic.transform(t);
                  final trail = Curves.easeInCubic.transform(t);
                  final right = startRight + (targetRight - startRight) * lead;
                  final left = startLeft + (targetLeft - startLeft) * trail;
                  pillLeft = left;
                  pillWidth = (right - left).clamp(basePillWidth, basePillWidth * 1.8);
                } else {
                  // Moving left: leading left edge shoots forward, trailing right edge lags
                  final lead = Curves.easeOutCubic.transform(t);
                  final trail = Curves.easeInCubic.transform(t);
                  final left = startLeft + (targetLeft - startLeft) * lead;
                  final right = startRight + (targetRight - startRight) * trail;
                  pillLeft = left;
                  pillWidth = (right - left).clamp(basePillWidth, basePillWidth * 1.8);
                }
              } else {
                pillLeft = widget.currentIndex * tabWidth + 3.0;
                pillWidth = basePillWidth;
              }

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragStart: (d) => _onDragStart(d, tabWidth),
                onHorizontalDragUpdate: (d) => _onDragUpdate(d, tabWidth),
                onHorizontalDragEnd: (d) => _onDragEnd(d, tabWidth),
                onTapUp: (details) {
                  final index =
                      (details.localPosition.dx / tabWidth).floor().clamp(0, tabCount - 1);
                  _onTabTap(index);
                },
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // A. Viscous Liquid Glass Selection Bubble
                    Positioned(
                      left: pillLeft,
                      top: pillTop,
                      width: pillWidth,
                      height: pillHeight,
                      child: Container(
                        decoration: ShapeDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          shape: LiquidRoundedSuperellipse(
                            borderRadius: 24.0,
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.20),
                              width: 0.8,
                            ),
                          ),
                          shadows: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.30),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(24.0),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.white.withValues(alpha: 0.22),
                                    Colors.white.withValues(alpha: 0.04),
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

                    // B. Interactive Tab Icons & Labels
                    Row(
                      children: List.generate(tabCount, (index) {
                        final item = _items[index];
                        final isSelected = widget.currentIndex == index;

                        return SizedBox(
                          width: tabWidth,
                          height: _barHeight,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                item.icon,
                                size: 21,
                                color: isSelected
                                    ? Colors.white
                                    : const Color(0xFF8E93A2),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                item.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: isSelected
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? Colors.white
                                      : const Color(0xFF8E93A2),
                                  fontFamily: 'PlusJakartaSans',
                                  letterSpacing: -0.1,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // --- 2. Floating Circular Liquid Glass FAB ---
  Widget _buildFab() {
    return GestureDetector(
      onTap: _toggleDial,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: _fabSize,
        height: _fabSize,
        foregroundDecoration: ShapeDecoration(
          shape: LiquidRoundedSuperellipse(
            borderRadius: _fabSize / 2,
            side: BorderSide(
              color: Colors.white.withValues(alpha: 0.16),
              width: 1.0,
            ),
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Liquid Glass Shader Refraction in FAB
            Positioned.fill(
              child: LiquidGlass.withOwnLayer(
                shape: LiquidRoundedSuperellipse(borderRadius: _fabSize / 2),
                settings: LiquidGlassSettings(
                  glassColor: Colors.white.withValues(alpha: 0.05),
                  thickness: 28,
                  blur: 1.5,
                  chromaticAberration: 0.015,
                  saturation: 1.6,
                  lightIntensity: 0.18,
                  ambientStrength: 0.2,
                ),
                child: const SizedBox.expand(),
              ),
            ),

            // Subtle inner specular sheen
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  center: const Alignment(0.0, -0.6),
                  radius: 0.9,
                  colors: [
                    Colors.white.withValues(alpha: 0.16),
                    Colors.transparent,
                  ],
                ),
              ),
            ),

            // Rotating '+' to '×'
            RotationTransition(
              turns: _rotationAnimation,
              child: const Icon(
                Icons.add_rounded,
                color: Colors.white,
                size: 28,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- 3. Speed Dial Glass Pills (No icons, Right-aligned, Liquid Glass) ---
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
              child: GestureDetector(
                onTap: onTap,
                behavior: HitTestBehavior.opaque,
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  decoration: ShapeDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    shape: LiquidRoundedSuperellipse(
                      borderRadius: 22.0,
                      side: BorderSide(
                        color: Colors.white.withValues(alpha: 0.22),
                        width: 1.0,
                      ),
                    ),
                    shadows: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.35),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(22.0),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.white.withValues(alpha: 0.20),
                              Colors.white.withValues(alpha: 0.03),
                              Colors.transparent,
                            ],
                            stops: const [0.0, 0.45, 1.0],
                          ),
                        ),
                        child: Text(
                          label,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            fontFamily: 'PlusJakartaSans',
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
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
