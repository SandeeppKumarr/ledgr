import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_gradients.dart';

/// Marks a vertical scroll viewport whose top edge should keep any descendant
/// [GlassCard]'s rounded top corners and glass border visually intact as the
/// card scrolls underneath the boundary (instead of slicing them flat).
class ScrollViewportBoundary extends InheritedWidget {
  final ScrollController controller;
  final GlobalKey viewportKey;

  const ScrollViewportBoundary({
    super.key,
    required this.controller,
    required this.viewportKey,
    required super.child,
  });

  static ScrollViewportBoundary? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<ScrollViewportBoundary>();
  }

  @override
  bool updateShouldNotify(covariant ScrollViewportBoundary oldWidget) {
    return controller != oldWidget.controller ||
        viewportKey != oldWidget.viewportKey;
  }
}

class GlassCard extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? backgroundColor;
  final Border? border;
  final VoidCallback? onTap;
  final double blurSigma;
  final List<BoxShadow>? shadows;
  final Gradient? borderGradient;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16.0),
    this.borderRadius = 24.0,
    this.backgroundColor,
    this.border,
    this.onTap,
    this.blurSigma = 0.0,
    this.shadows,
    this.borderGradient,
  });

  @override
  State<GlassCard> createState() => _GlassCardState();
}

class _GlassCardState extends State<GlassCard> {
  final GlobalKey _cardKey = GlobalKey();
  double? _cachedScrollOffset;
  Size? _cachedCardSize;
  double _cachedPinnedTop = 0.0;

  @override
  void didUpdateWidget(covariant GlassCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.borderRadius != widget.borderRadius) {
      _cachedScrollOffset = null;
      _cachedCardSize = null;
    }
  }

  double _computePinnedTop(
    ScrollViewportBoundary boundary,
    Size cardSize,
  ) {
    final hasClients = boundary.controller.hasClients;
    final currentOffset = hasClients ? boundary.controller.offset : 0.0;
    if (_cachedScrollOffset == currentOffset && _cachedCardSize == cardSize) {
      return _cachedPinnedTop;
    }

    final cardBox = _cardKey.currentContext?.findRenderObject() as RenderBox?;
    final viewportBox =
        boundary.viewportKey.currentContext?.findRenderObject() as RenderBox?;
    if (cardBox == null ||
        viewportBox == null ||
        !cardBox.attached ||
        !viewportBox.attached ||
        !cardBox.hasSize ||
        !viewportBox.hasSize) {
      return 0.0;
    }

    try {
      final topInViewport =
          cardBox.localToGlobal(Offset.zero, ancestor: viewportBox).dy;
      final double pinnedTop;
      if (topInViewport >= 0.0) {
        pinnedTop = 0.0;
      } else {
        final maxOverlap =
            math.max(0.0, cardSize.height - widget.borderRadius * 2);
        pinnedTop = (-topInViewport).clamp(0.0, maxOverlap);
      }
      _cachedScrollOffset = currentOffset;
      _cachedCardSize = cardSize;
      _cachedPinnedTop = pinnedTop;
      return pinnedTop;
    } catch (_) {
      return 0.0;
    }
  }

  RRect _buildPinnedRRect(
    ScrollViewportBoundary boundary,
    Size size, {
    double inset = 0.0,
  }) {
    final top = _computePinnedTop(boundary, size);
    final radius = math.max(0.0, widget.borderRadius - inset);
    return RRect.fromLTRBR(
      inset,
      top + inset,
      size.width - inset,
      size.height - inset,
      Radius.circular(radius),
    );
  }

  Widget _buildInnerContent() {
    Widget innerContent = Container(
      padding: widget.padding,
      color: widget.backgroundColor ?? AppColors.glassCard,
      child: widget.child,
    );

    if (widget.onTap != null) {
      innerContent = Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          splashColor: AppColors.cyan.withOpacity(0.12),
          highlightColor: AppColors.cyan.withOpacity(0.06),
          child: innerContent,
        ),
      );
    }

    return innerContent;
  }

  @override
  Widget build(BuildContext context) {
    final boundary = ScrollViewportBoundary.maybeOf(context);
    // Default to clean rim-lit translucent glass with NO muddy overlapping drop shadow
    // (heavy blurRadius shadows smear together into a dark band across carousels and
    // darken BackdropFilter glass behind adjacent cards). Explicit caller shadows remain supported.
    final effectiveShadows = widget.shadows ?? const <BoxShadow>[];
    final effectiveGradient =
        widget.borderGradient ?? AppGradients.specularBorder;

    if (boundary == null) {
      return CustomPaint(
        painter: effectiveShadows.isEmpty
            ? null
            : _CardShadowPainter(
                rrectBuilder: (size) => RRect.fromRectAndRadius(
                  Offset.zero & size,
                  Radius.circular(widget.borderRadius),
                ),
                shadows: effectiveShadows,
              ),
        foregroundPainter: _CardBorderPainter(
          borderRadius: widget.borderRadius,
          rrectBuilder: (size) => RRect.fromLTRBR(
            0.5,
            0.5,
            size.width - 0.5,
            size.height - 0.5,
            Radius.circular(math.max(0.0, widget.borderRadius - 0.5)),
          ),
          gradient: effectiveGradient,
        ),
        child: Padding(
          padding: const EdgeInsets.all(1.0),
          child: ClipRRect(
            borderRadius:
                BorderRadius.circular(math.max(0.0, widget.borderRadius - 1.0)),
            child: widget.blurSigma > 0
                ? BackdropFilter(
                    filter: ImageFilter.blur(
                      sigmaX: widget.blurSigma,
                      sigmaY: widget.blurSigma,
                    ),
                    child: _buildInnerContent(),
                  )
                : _buildInnerContent(),
          ),
        ),
      );
    }

    // Hardware-accelerated ClipRRect (no stencil ClipPath / Path.combine flicker on Impeller)
    return KeyedSubtree(
      key: _cardKey,
      child: CustomPaint(
        painter: effectiveShadows.isEmpty
            ? null
            : _CardShadowPainter(
                controller: boundary.controller,
                rrectBuilder: (size) => _buildPinnedRRect(boundary, size),
                shadows: effectiveShadows,
              ),
        foregroundPainter: _CardBorderPainter(
          controller: boundary.controller,
          borderRadius: widget.borderRadius,
          rrectBuilder: (size) => _buildPinnedRRect(boundary, size, inset: 0.5),
          gradient: effectiveGradient,
        ),
        child: ClipRRect(
          clipper: _PinnedCardRRectClipper(
            controller: boundary.controller,
            rrectBuilder: (size) => _buildPinnedRRect(boundary, size, inset: 1.0),
          ),
          child: widget.blurSigma > 0
              ? BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: widget.blurSigma,
                    sigmaY: widget.blurSigma,
                  ),
                  child: _buildInnerContent(),
                )
              : _buildInnerContent(),
        ),
      ),
    );
  }
}

class _PinnedCardRRectClipper extends CustomClipper<RRect> {
  final ScrollController controller;
  final RRect Function(Size size) rrectBuilder;

  _PinnedCardRRectClipper({
    required this.controller,
    required this.rrectBuilder,
  }) : super(reclip: controller);

  @override
  RRect getClip(Size size) {
    return rrectBuilder(size);
  }

  @override
  bool shouldReclip(covariant _PinnedCardRRectClipper oldClipper) {
    return oldClipper.controller != controller;
  }
}

class _CardShadowPainter extends CustomPainter {
  final ScrollController? controller;
  final RRect Function(Size size) rrectBuilder;
  final List<BoxShadow> shadows;

  _CardShadowPainter({
    this.controller,
    required this.rrectBuilder,
    required this.shadows,
  }) : super(repaint: controller);

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = rrectBuilder(size);
    for (final shadow in shadows) {
      final paint = shadow.toPaint();
      final shifted = rrect.shift(shadow.offset).inflate(shadow.spreadRadius);
      canvas.drawRRect(shifted, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _CardShadowPainter oldDelegate) {
    return oldDelegate.controller != controller ||
        oldDelegate.shadows != shadows;
  }
}

class _CardBorderPainter extends CustomPainter {
  final ScrollController? controller;
  final double borderRadius;
  final RRect Function(Size size) rrectBuilder;
  final Gradient gradient;

  Rect? _cachedRect;
  Gradient? _cachedGradient;
  Shader? _cachedShader;
  final Paint _strokePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.0;

  _CardBorderPainter({
    this.controller,
    required this.borderRadius,
    required this.rrectBuilder,
    required this.gradient,
  }) : super(repaint: controller);

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = rrectBuilder(size);
    final outer = rrect.outerRect;
    if (_cachedRect != outer || _cachedGradient != gradient || _cachedShader == null) {
      _cachedRect = outer;
      _cachedGradient = gradient;
      _cachedShader = gradient.createShader(outer);
    }
    _strokePaint.shader = _cachedShader;
    canvas.drawRRect(rrect, _strokePaint);
  }

  @override
  bool shouldRepaint(covariant _CardBorderPainter oldDelegate) {
    return oldDelegate.controller != controller ||
        oldDelegate.borderRadius != borderRadius ||
        oldDelegate.gradient != gradient;
  }
}
