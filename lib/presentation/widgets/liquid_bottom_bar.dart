import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_colors.dart';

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
    with SingleTickerProviderStateMixin {
  late AnimationController _dialController;
  late Animation<double> _rotationAnimation;
  late Animation<double> _transferAnimation;
  late Animation<double> _incomeAnimation;
  late Animation<double> _expenseAnimation;
  late Animation<double> _scrimAnimation;

  bool _isDialOpen = false;

  @override
  void initState() {
    super.initState();
    _dialController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
      reverseDuration: const Duration(milliseconds: 260),
    );

    // Rotation from + to × (45 degrees = 0.125 turns)
    _rotationAnimation = Tween<double>(begin: 0.0, end: 0.125).animate(
      CurvedAnimation(
        parent: _dialController,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeInOutCubic,
      ),
    );

    // Staggered launch physics for 3 pills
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

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.bottomCenter,
      clipBehavior: Clip.none,
      children: [
        // 1. Full Screen Blurred Scrim (active when dial is open)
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
                      sigmaX: 14 * progress,
                      sigmaY: 14 * progress,
                    ),
                    child: Container(
                      color: Colors.black.withOpacity(0.55 * progress),
                    ),
                  ),
                );
              },
            ),
          ),

        // 2. The 3 Speed Dial Floating Pills
        if (_isDialOpen)
          Positioned(
            right: 16,
            bottom: 24 + 58 + 14, // Directly above the FAB
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _buildSpeedDialPill(
                  label: 'Expense',
                  type: 'EXPENSE',
                  accentColor: AppColors.coral,
                  icon: Icons.north_east_rounded,
                  animation: _expenseAnimation,
                  targetOffsetY: -12.0,
                ),
                const SizedBox(height: 12),
                _buildSpeedDialPill(
                  label: 'Income',
                  type: 'INCOME',
                  accentColor: AppColors.emerald,
                  icon: Icons.south_west_rounded,
                  animation: _incomeAnimation,
                  targetOffsetY: -6.0,
                ),
                const SizedBox(height: 12),
                _buildSpeedDialPill(
                  label: 'Transfer',
                  type: 'TRANSFER',
                  accentColor: AppColors.purple,
                  icon: Icons.swap_horiz_rounded,
                  animation: _transferAnimation,
                  targetOffsetY: 0.0,
                ),
              ],
            ),
          ),

        // 3. Bottom Bar Capsule & FAB Row
        Positioned(
          left: 16,
          right: 16,
          bottom: 24,
          child: Row(
            children: [
              // Left Capsule (Tabs: Overview, Ledger, Analytics, Budgets)
              Expanded(
                child: _buildGlassCapsule(),
              ),

              const SizedBox(width: 12),

              // Right Circular Glowing FAB (+)
              _buildGlowingFAB(),
            ],
          ),
        ),
      ],
    );
  }

  // --- Speed Dial Pill Widget ---
  Widget _buildSpeedDialPill({
    required String label,
    required String type,
    required Color accentColor,
    required IconData icon,
    required Animation<double> animation,
    required double targetOffsetY,
  }) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final val = animation.value;
        if (val <= 0.01) return const SizedBox.shrink();

        final translateY = (1.0 - val) * 40.0;
        final scale = 0.5 + (0.5 * val);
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
      child: _PillButton(
        label: label,
        accentColor: accentColor,
        icon: icon,
        onTap: () => _onPillTap(type),
      ),
    );
  }

  // --- Frosted Glass Capsule ---
  Widget _buildGlassCapsule() {
    return Container(
      height: 68,
      decoration: BoxDecoration(
        color: const Color(0xEB10131B),
        borderRadius: BorderRadius.circular(34),
        border: Border.all(
          color: Colors.white.withOpacity(0.14),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.55),
            blurRadius: 28,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: AppColors.cyan.withOpacity(0.06),
            blurRadius: 18,
            spreadRadius: -2,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(34),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.white.withOpacity(0.06),
                  Colors.transparent,
                ],
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _PhysicsTabItem(
                  icon: Icons.account_balance_wallet_outlined,
                  label: 'Overview',
                  isSelected: widget.currentIndex == 0,
                  onTap: () => widget.onTabSelected(0),
                ),
                _PhysicsTabItem(
                  icon: Icons.receipt_long_outlined,
                  label: 'Ledger',
                  isSelected: widget.currentIndex == 1,
                  onTap: () => widget.onTabSelected(1),
                ),
                _PhysicsTabItem(
                  icon: Icons.donut_large_rounded,
                  label: 'Analytics',
                  isSelected: widget.currentIndex == 2,
                  onTap: () => widget.onTabSelected(2),
                ),
                _PhysicsTabItem(
                  icon: Icons.tune_rounded,
                  label: 'Budgets',
                  isSelected: widget.currentIndex == 3,
                  onTap: () => widget.onTabSelected(3),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- Separate Glowing Cyan FAB ---
  Widget _buildGlowingFAB() {
    return _SpringScaleButton(
      onTap: _toggleDial,
      child: Container(
        width: 58,
        height: 58,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF00F2FE),
              Color(0xFF00D2FE),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF00F2FE).withOpacity(0.55),
              blurRadius: 22,
              spreadRadius: 1,
              offset: const Offset(0, 4),
            ),
          ],
          border: Border.all(
            color: Colors.white.withOpacity(0.5),
            width: 1.5,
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
              color: Color(0xFF080C14),
              size: 32,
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
      duration: const Duration(milliseconds: 100),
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

  void _onTapDown(TapDownDetails _) {
    _pressController.forward();
  }

  void _onTapUp(TapUpDetails _) {
    _pressController.reverse();
    widget.onTap();
  }

  void _onTapCancel() {
    _pressController.reverse();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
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
// Speed Dial Pill Button
// ---------------------------------------------------------------------------
class _PillButton extends StatefulWidget {
  final String label;
  final Color accentColor;
  final IconData icon;
  final VoidCallback onTap;

  const _PillButton({
    required this.label,
    required this.accentColor,
    required this.icon,
    required this.onTap,
  });

  @override
  State<_PillButton> createState() => _PillButtonState();
}

class _PillButtonState extends State<_PillButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _pressController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _pressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 90),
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
          child: child,
        ),
        child: Container(
          width: 154,
          height: 48,
          decoration: BoxDecoration(
            color: const Color(0xEE141824),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: widget.accentColor.withOpacity(0.45),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: widget.accentColor.withOpacity(0.30),
                blurRadius: 18,
                offset: const Offset(0, 4),
              ),
              BoxShadow(
                color: Colors.black.withOpacity(0.6),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: widget.accentColor.withOpacity(0.18),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: widget.accentColor.withOpacity(0.35),
                          width: 1,
                        ),
                      ),
                      child: Icon(
                        widget.icon,
                        color: widget.accentColor,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      widget.label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ],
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
// Physics Tab Item with Glowing Active State & Tap Physics
// ---------------------------------------------------------------------------
class _PhysicsTabItem extends StatefulWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _PhysicsTabItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  State<_PhysicsTabItem> createState() => _PhysicsTabItemState();
}

class _PhysicsTabItemState extends State<_PhysicsTabItem>
    with SingleTickerProviderStateMixin {
  late AnimationController _pressController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _pressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 90),
      reverseDuration: const Duration(milliseconds: 220),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.90).animate(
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
    const activeColor = AppColors.cyan;
    const inactiveColor = Color(0xFF8E95A5);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _pressController.forward(),
      onTapUp: (_) {
        _pressController.reverse();
        HapticFeedback.selectionClick();
        widget.onTap();
      },
      onTapCancel: () => _pressController.reverse(),
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) => Transform.scale(
          scale: _scaleAnimation.value,
          child: child,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon with Ambient Radial Glow when active
              Stack(
                alignment: Alignment.center,
                children: [
                  if (widget.isSelected)
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: activeColor.withOpacity(0.45),
                            blurRadius: 16,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                    ),
                  Icon(
                    widget.icon,
                    color: widget.isSelected ? activeColor : inactiveColor,
                    size: 24,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: widget.isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: widget.isSelected ? activeColor : inactiveColor,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
