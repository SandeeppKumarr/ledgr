import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

/// Reusable floating bottom-right '+' liquid glass droplet that morphs
/// smoothly into a rounded-24 liquid glass card (matching Overview's FAB & morph card).
class FloatingPlusMorphController {
  _FloatingPlusMorphState? _state;

  void _attach(_FloatingPlusMorphState state) => _state = state;
  void _detach(_FloatingPlusMorphState state) {
    if (_state == state) _state = null;
  }

  void open() => _state?.open();
  void close() => _state?.close();
}

class FloatingPlusMorph extends StatefulWidget {
  final FloatingPlusMorphController? controller;
  final bool isAtLimit;
  final String? limitBadgeText;
  final VoidCallback? onAtLimitTap;
  final VoidCallback? onFabTap;
  final double cardHeight;
  final Widget Function(VoidCallback close) cardBuilder;

  const FloatingPlusMorph({
    super.key,
    this.controller,
    this.isAtLimit = false,
    this.limitBadgeText,
    this.onAtLimitTap,
    this.onFabTap,
    required this.cardHeight,
    required this.cardBuilder,
  });

  @override
  State<FloatingPlusMorph> createState() => _FloatingPlusMorphState();
}

class _FloatingPlusMorphState extends State<FloatingPlusMorph>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _isOpen = false;
  bool _isDragging = false;
  double _dragHeight = 64.0;
  double _dragTouchOffsetFromTop = 0.0;

  static const LiquidGlassSettings _glassSettings = LiquidGlassSettings(
    glassColor: Color(0x0AFFFFFF),
    thickness: 24,
    blur: 1.5,
    chromaticAberration: 0.015,
    saturation: 1.6,
    lightIntensity: 0.15,
    ambientStrength: 0.2,
  );

  @override
  void initState() {
    super.initState();
    widget.controller?._attach(this);
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
      reverseDuration: const Duration(milliseconds: 420),
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.dismissed && mounted) {
        setState(() {
          _isOpen = false;
          _isDragging = false;
        });
      }
    });
  }

  @override
  void didUpdateWidget(FloatingPlusMorph oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?._detach(this);
      widget.controller?._attach(this);
    }
  }

  @override
  void dispose() {
    widget.controller?._detach(this);
    _controller.dispose();
    super.dispose();
  }

  double get _clampedTargetHeight {
    final screenH = MediaQuery.of(context).size.height;
    return widget.cardHeight.clamp(160.0, screenH - 72.0);
  }

  void open() {
    HapticFeedback.lightImpact();
    _isDragging = false;
    _dragHeight = _clampedTargetHeight;
    setState(() => _isOpen = true);
    _controller.animateTo(1.0, curve: Curves.easeOutCubic);
  }

  void close() {
    HapticFeedback.lightImpact();
    FocusScope.of(context).unfocus();
    _isDragging = false;
    _controller.animateTo(0.0, curve: Curves.easeInOutCubic).orCancel.then((_) {
      if (mounted) {
        setState(() {
          _isOpen = false;
        });
      }
    }).catchError((_) {});
  }

  void _onPointerDown(PointerDownEvent event) {
    if (_controller.isAnimating) _controller.stop();
    final screenH = MediaQuery.of(context).size.height;
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final cardBottomY = screenH - (20.0 + bottomInset);
    final targetH = _clampedTargetHeight;

    final currentH = _isDragging
        ? _dragHeight
        : lerpDouble(64.0, targetH, _controller.value)!;
    final currentTopY = cardBottomY - currentH;

    _dragTouchOffsetFromTop = event.position.dy - currentTopY;
    _dragHeight = currentH;
    setState(() => _isDragging = true);
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (!_isDragging) return;
    final screenH = MediaQuery.of(context).size.height;
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final cardBottomY = screenH - (20.0 + bottomInset);
    final targetH = _clampedTargetHeight;

    final desiredTopY = event.position.dy - _dragTouchOffsetFromTop;
    final newHeight = (cardBottomY - desiredTopY).clamp(64.0, targetH);

    if (newHeight <= 72.0) {
      close();
      return;
    }

    _controller.value = ((newHeight - 64.0) / (targetH - 64.0)).clamp(0.0, 1.0);
    setState(() => _dragHeight = newHeight);
  }

  void _onPointerUp(PointerUpEvent event) => _finishDrag();
  void _onPointerCancel(PointerCancelEvent event) => _finishDrag();

  void _finishDrag() {
    if (!_isDragging) return;
    final targetH = _clampedTargetHeight;
    final progress = ((_dragHeight - 64.0) / (targetH - 64.0)).clamp(0.0, 1.0);
    setState(() => _isDragging = false);
    _controller.value = progress;

    if (progress < 0.50) {
      close();
    } else {
      _controller.animateTo(1.0, curve: Curves.easeOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final bottomOffset = 20.0 + bottomInset;

    return Stack(
      children: [
        // 1. Resting Floating '+' Droplet (Bottom-Right, matches Overview FAB)
        AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            if (_isOpen || _controller.value > 0.001) {
              return const SizedBox.shrink();
            }
            return Positioned(
              right: 16.0,
              bottom: bottomOffset,
              child: Opacity(
                opacity: widget.isAtLimit ? 0.45 : 1.0,
                child: AdaptiveLiquidGlassLayer(
                  settings: _glassSettings,
                  quality: GlassQuality.premium,
                  child: GlassButton.custom(
                    onTap: () {
                      if (widget.isAtLimit) {
                        HapticFeedback.vibrate();
                        widget.onAtLimitTap?.call();
                      } else if (widget.onFabTap != null) {
                        widget.onFabTap!();
                      } else {
                        open();
                      }
                    },
                    width: 64,
                    height: 64,
                    shape: const LiquidOval(),
                    settings: _glassSettings,
                    quality: GlassQuality.premium,
                    ambientBaseLight: 0.0,
                    glowRadius: 0.0,
                    glowOpacity: 0.0,
                    child: Center(
                      child: widget.isAtLimit
                          ? Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.lock_outline_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                                if (widget.limitBadgeText != null) ...[
                                  const SizedBox(height: 1),
                                  Text(
                                    widget.limitBadgeText!,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                      fontFamily: 'PlusJakartaSans',
                                    ),
                                  ),
                                ],
                              ],
                            )
                          : const Icon(
                              Icons.add_rounded,
                              color: Colors.white,
                              size: 28,
                            ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),

        // 2. Scrim + Morphed Card
        if (_isOpen || _controller.value > 0.001 || _isDragging) ...[
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final t = _controller.value.clamp(0.0, 1.0);
                if (t <= 0.001) return const SizedBox.shrink();
                return GestureDetector(
                  onTap: close,
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    color: Colors.black.withValues(alpha: 0.55 * t),
                  ),
                );
              },
            ),
          ),
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final targetH = _clampedTargetHeight;
                final screenW = MediaQuery.of(context).size.width;
                final t = _controller.value.clamp(0.0, 1.0);
                if (t <= 0.001 && !_isDragging) return const SizedBox.shrink();

                final currentWidth = lerpDouble(64.0, screenW - 32.0, t)!;
                final currentHeight =
                    _isDragging ? _dragHeight : lerpDouble(64.0, targetH, t)!;
                final currentRadius = lerpDouble(32.0, 24.0, t)!;

                return Stack(
                  children: [
                    Positioned(
                      right: 16.0,
                      bottom: bottomOffset,
                      width: currentWidth,
                      height: currentHeight,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(currentRadius),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.42 * t),
                              blurRadius: 24,
                              offset: Offset(0, 6 * t),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(currentRadius),
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: AdaptiveLiquidGlassLayer(
                                  settings: _glassSettings,
                                  quality: GlassQuality.premium,
                                  child: AdaptiveGlass.grouped(
                                    shape: LiquidRoundedRectangle(
                                      borderRadius: currentRadius,
                                    ),
                                    quality: GlassQuality.premium,
                                    child: const SizedBox.expand(),
                                  ),
                                ),
                              ),
                              if (t > 0.20)
                                Opacity(
                                  opacity: ((t - 0.20) / 0.80).clamp(0.0, 1.0),
                                  child: SingleChildScrollView(
                                    physics: const NeverScrollableScrollPhysics(),
                                    child: SizedBox(
                                      width: screenW - 32.0,
                                      height: targetH,
                                      child: widget.cardBuilder(close),
                                    ),
                                  ),
                                ),
                              Positioned(
                                left: 0,
                                right: 0,
                                top: 0,
                                height: 48,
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
                  ],
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}
