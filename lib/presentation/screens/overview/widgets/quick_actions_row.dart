import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' hide GlassCard;
import '../../../../state/vault_state.dart';

class QuickActionsRow extends StatefulWidget {
  final VaultState vaultState;
  final VoidCallback onScanner;
  final VoidCallback onSearch;
  final VoidCallback onPrivacy;
  final VoidCallback onExport;
  final double scrollProgress;

  const QuickActionsRow({
    super.key,
    required this.vaultState,
    required this.onScanner,
    required this.onSearch,
    required this.onPrivacy,
    required this.onExport,
    this.scrollProgress = 0.0,
  });

  @override
  State<QuickActionsRow> createState() => _QuickActionsRowState();
}

class _QuickActionsRowState extends State<QuickActionsRow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _blendController;
  late final Animation<double> _blendAnimation;
  final Set<int> _activeIndices = {};
  Set<int> _isolationIndices = {};

  @override
  void initState() {
    super.initState();
    _blendController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
      reverseDuration: const Duration(milliseconds: 220),
    );
    _blendAnimation = CurvedAnimation(
      parent: _blendController,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
  }

  @override
  void dispose() {
    _blendController.dispose();
    super.dispose();
  }

  void _onPointerDown(int index) {
    setState(() {
      _activeIndices.add(index);
      _isolationIndices = Set.from(_activeIndices);
    });
    if (_activeIndices.length == 1) {
      _blendController.forward();
    }
  }

  void _onPointerUp(int index) {
    setState(() {
      _activeIndices.remove(index);
    });
    if (_activeIndices.isEmpty) {
      _blendController.reverse().then((_) {
        if (mounted && _activeIndices.isEmpty) {
          setState(() {
            _isolationIndices.clear();
          });
        }
      });
    } else {
      setState(() {
        _isolationIndices = Set.from(_activeIndices);
      });
    }
  }

  /// Dynamic layer isolation:
  /// - In circle mode (scrollProgress == 0), the 33px gap naturally prevents distant bridging;
  ///   returning false always ensures useOwnLayer never flips in circle mode (zero glow popping!).
  /// - In pill mode (scrollProgress > 0), the wider 76px pills sit closer together (~16px gap).
  ///   Any button distant from active touches gets useOwnLayer: true so distant pills never chain-fuse!
  bool _shouldUseOwnLayer(int i) {
    if (widget.scrollProgress == 0.0) return false;
    if (_isolationIndices.isEmpty) return false;
    if (_isolationIndices.contains(i)) return false;
    for (final active in _isolationIndices) {
      if ((active - i).abs() == 1) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final isPrivacy = widget.vaultState.isPrivacyMode;

    return AnimatedBuilder(
      animation: _blendAnimation,
      builder: (context, child) {
        // Dynamic surface tension blend radius: exactly 18.0 as requested.
        final dynamicBlend = _blendAnimation.value * 18.0;

        return AdaptiveLiquidGlassLayer(
          settings: const LiquidGlassSettings(
            glassColor: Color(0x0AFFFFFF),
            thickness: 24,
            blur: 1.5,
            chromaticAberration: 0.015,
            saturation: 1.6,
            lightIntensity: 0.15,
            ambientStrength: 0.2,
          ),
          quality: GlassQuality.premium,
          blendAmount: dynamicBlend,
          clipExpansion: const EdgeInsets.symmetric(horizontal: 40.0, vertical: 30.0),
          child: child!,
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // 1. Scanner (Camera viewfinder, index 0)
            _CircleGlassActionButton(
              icon: CupertinoIcons.camera_viewfinder,
              label: 'Scanner',
              scrollProgress: widget.scrollProgress,
              useOwnLayer: _shouldUseOwnLayer(0),
              onTap: widget.onScanner,
              onPressStart: () => _onPointerDown(0),
              onPressEnd: () => _onPointerUp(0),
            ),

            // 2. Search (index 1)
            _CircleGlassActionButton(
              icon: CupertinoIcons.search,
              label: 'Search',
              scrollProgress: widget.scrollProgress,
              useOwnLayer: _shouldUseOwnLayer(1),
              onTap: widget.onSearch,
              onPressStart: () => _onPointerDown(1),
              onPressEnd: () => _onPointerUp(1),
            ),

            // 3. Privacy Eye ("Ghost Mode", index 2)
            _CircleGlassActionButton(
              icon: isPrivacy
                  ? CupertinoIcons.eye_slash_fill
                  : CupertinoIcons.eye_fill,
              label: isPrivacy ? 'Hidden' : 'Privacy',
              isActive: isPrivacy,
              scrollProgress: widget.scrollProgress,
              useOwnLayer: _shouldUseOwnLayer(2),
              onTap: widget.onPrivacy,
              onPressStart: () => _onPointerDown(2),
              onPressEnd: () => _onPointerUp(2),
            ),

            // 4. Export (index 3)
            _CircleGlassActionButton(
              icon: CupertinoIcons.square_arrow_up,
              label: 'Export',
              scrollProgress: widget.scrollProgress,
              useOwnLayer: _shouldUseOwnLayer(3),
              onTap: widget.onExport,
              onPressStart: () => _onPointerDown(3),
              onPressEnd: () => _onPointerUp(3),
            ),
          ],
        ),
      ),
    );
  }
}

/// A circular liquid glass droplet button (68x68 true circle at rest) that
/// fluidly and continuously morphs into an elongated pill (76x36 stadium capsule) when scrolled.
/// The icon and label fluidly animate their coordinates via continuous interpolation
/// with zero discrete jumps or snapping.
class _CircleGlassActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final VoidCallback? onPressStart;
  final VoidCallback? onPressEnd;
  final bool isActive;
  final double scrollProgress;
  final bool useOwnLayer;

  const _CircleGlassActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.onPressStart,
    this.onPressEnd,
    this.isActive = false,
    this.scrollProgress = 0.0,
    this.useOwnLayer = false,
  });

  @override
  Widget build(BuildContext context) {
    // Pure monochrome glass styling: NO color used!
    // Active state uses pure white icons/labels with luminous illuminated glass platter,
    // crisp specular rim ring, and soft white halo. Inactive state softens to muted slate.
    final iconColor = isActive ? Colors.white : Colors.white.withOpacity(0.92);
    final labelColor = isActive ? Colors.white : Colors.white.withOpacity(0.90);

    // Continuous geometry interpolation (wider 76px long pill when scrolled):
    // At rest (0.0): 68w × 68h true circle with generous 33px resting gap.
    // When scrolled (1.0): 76w × 36h true stadium capsule long pill.
    final currentW = lerpDouble(68.0, 76.0, scrollProgress)!;
    final currentH = lerpDouble(68.0, 36.0, scrollProgress)!;
    final isResting = scrollProgress == 0.0;

    // Fluid continuous element coordinates:
    // When scrolled, both icon and label are locked to currentH / 2.0 so the center of the icon,
    // the center of the text, and the center of the pill capsule are 100% unified!
    final iconSize = lerpDouble(24.0, 15.0, scrollProgress)!;
    final iconLeft = lerpDouble((currentW - iconSize) / 2.0, 8.5, scrollProgress)!;
    final iconCenterY = lerpDouble(24.0, currentH / 2.0, scrollProgress)!;
    final iconTop = iconCenterY - (iconSize / 2.0);

    const labelBoxHeight = 14.0;
    final labelFontSize = lerpDouble(10.5, 9.5, scrollProgress)!;
    final labelLeft = lerpDouble(0.0, 26.5, scrollProgress)!;
    final labelRight = lerpDouble(0.0, 6.0, scrollProgress)!;
    final labelCenterY = lerpDouble(47.5, currentH / 2.0, scrollProgress)!;
    final labelTop = labelCenterY - (labelBoxHeight / 2.0);
    final labelAlignX = lerpDouble(0.0, -0.2, scrollProgress)!;

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => onPressStart?.call(),
      onPointerUp: (_) => onPressEnd?.call(),
      onPointerCancel: (_) => onPressEnd?.call(),
      child: GlassButton.custom(
        onTap: onTap,
        label: label,
        width: currentW,
        height: currentH,
        // Crucial fix: LiquidOval at rest guarantees an exact mathematical circle/ellipse
        // that NEVER flattens into a squircle under LiquidStretch touch scaling!
        shape: isResting
            ? const LiquidOval()
            : const LiquidRoundedRectangle(borderRadius: 100.0),
        quality: GlassQuality.premium,
        useOwnLayer: useOwnLayer,
        stretch: 0.5,
        glowRadius: 0.0,
        glowColor: Colors.transparent,
        pressLightColor: Colors.transparent,
        ambientBaseLight: 0.0,
        // Match ancestor settings identically so useOwnLayer toggle never causes brightness popping:
        settings: const LiquidGlassSettings(
          glassColor: Color(0x0AFFFFFF),
          thickness: 24,
          blur: 1.5,
          chromaticAberration: 0.015,
          saturation: 1.6,
          lightIntensity: 0.15,
          ambientStrength: 0.2,
        ),
        child: SizedBox(
          width: currentW,
          height: currentH,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Active highlight rim and glow drawn as a zero-padding sibling layer.
              // Crucial fix: using DecoratedBox here instead of Container(decoration) prevents
              // Flutter from adding internal border padding, keeping coordinates 100% identical!
              if (isActive)
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: isResting ? BoxShape.circle : BoxShape.rectangle,
                        borderRadius: isResting ? null : BorderRadius.circular(100.0),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.55),
                          width: 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.white.withOpacity(0.18),
                            blurRadius: 10.0,
                            spreadRadius: 1.0,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              // 1. Fluidly Moving Icon (Arches smoothly from top-center to left-middle)
              Positioned(
                left: iconLeft,
                top: iconTop,
                width: iconSize,
                height: iconSize,
                child: Center(
                  child: Icon(
                    icon,
                    size: iconSize,
                    color: iconColor,
                  ),
                ),
              ),

              // 2. Fluidly Moving Label (Arches smoothly from bottom-center to right-middle)
              Positioned(
                left: labelLeft,
                right: labelRight,
                top: labelTop,
                height: 14.0,
                child: Align(
                  alignment: Alignment(labelAlignX, 0.0),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: labelFontSize,
                      fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                      letterSpacing: -0.2,
                      color: labelColor,
                      height: 1.0,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
