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
    this.blurSigma = 2.5,
    this.shadows,
    this.borderGradient,
  });

  @override
  State<GlassCard> createState() => _GlassCardState();
}

class _GlassCardState extends State<GlassCard> {
  final GlobalKey _cardKey = GlobalKey();

  double _computePinnedTop(
    ScrollViewportBoundary boundary,
    Size cardSize,
  ) {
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
      if (topInViewport >= 0.0) return 0.0;

      // Clamp so once the remaining visible height shrinks to 2 * borderRadius,
      // the rounded pill glides smoothly up off the boundary without squishing.
      final maxOverlap = math.max(0.0, cardSize.height - widget.borderRadius * 2);
      return (-topInViewport).clamp(0.0, maxOverlap);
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

  List<BoxShadow> get _effectiveShadows =>
      widget.shadows ??
      [
        BoxShadow(
          color: Colors.black.withOpacity(0.40),
          blurRadius: 24,
          offset: const Offset(0, 10),
        ),
      ];

  Gradient get _effectiveBorderGradient =>
      widget.borderGradient ?? AppGradients.specularBorder;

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

  RRect _buildStandardRRect(Size size, {double inset = 0.0}) {
    final radius = math.max(0.0, widget.borderRadius - inset);
    return RRect.fromLTRBR(
      inset,
      inset,
      size.width - inset,
      size.height - inset,
      Radius.circular(radius),
    );
  }

  Widget _buildStandardCard() {
    final innerRadius = math.max(0.0, widget.borderRadius - 1.0);

    return CustomPaint(
      painter: _PinnedShadowPainter(
        rrectBuilder: (size) => _buildStandardRRect(size),
        shadows: _effectiveShadows,
        borderRadius: widget.borderRadius,
      ),
      foregroundPainter: _PinnedBorderPainter(
        rrectBuilder: (size) => _buildStandardRRect(size, inset: 0.5),
        gradient: _effectiveBorderGradient,
        borderRadius: widget.borderRadius,
      ),
      child: Padding(
        padding: const EdgeInsets.all(1.0),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(innerRadius),
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: widget.blurSigma,
              sigmaY: widget.blurSigma,
            ),
            child: _buildInnerContent(),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final boundary = ScrollViewportBoundary.maybeOf(context);
    if (boundary == null) {
      return _buildStandardCard();
    }

    return KeyedSubtree(
      key: _cardKey,
      child: CustomPaint(
        painter: _PinnedShadowPainter(
          controller: boundary.controller,
          rrectBuilder: (size) => _buildPinnedRRect(boundary, size),
          shadows: _effectiveShadows,
          borderRadius: widget.borderRadius,
        ),
        foregroundPainter: _PinnedBorderPainter(
          controller: boundary.controller,
          rrectBuilder: (size) => _buildPinnedRRect(boundary, size, inset: 0.5),
          gradient: _effectiveBorderGradient,
          borderRadius: widget.borderRadius,
        ),
        child: ClipPath(
          clipper: _PinnedCardClipper(
            controller: boundary.controller,
            rrectBuilder: (size) => _buildPinnedRRect(boundary, size, inset: 1.0),
          ),
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: widget.blurSigma,
              sigmaY: widget.blurSigma,
            ),
            child: _buildInnerContent(),
          ),
        ),
      ),
    );
  }
}

class _PinnedCardClipper extends CustomClipper<Path> {
  final ScrollController controller;
  final RRect Function(Size size) rrectBuilder;

  _PinnedCardClipper({
    required this.controller,
    required this.rrectBuilder,
  }) : super(reclip: controller);

  @override
  Path getClip(Size size) {
    return Path()..addRRect(rrectBuilder(size));
  }

  @override
  bool shouldReclip(covariant _PinnedCardClipper oldClipper) {
    return oldClipper.controller != controller;
  }
}

class _PinnedShadowPainter extends CustomPainter {
  final ScrollController? controller;
  final RRect Function(Size size) rrectBuilder;
  final List<BoxShadow> shadows;
  final double borderRadius;

  _PinnedShadowPainter({
    this.controller,
    required this.rrectBuilder,
    required this.shadows,
    required this.borderRadius,
  }) : super(repaint: controller);

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = rrectBuilder(size);
    // Clip out the card interior so the drop shadow only radiates OUTSIDE —
    // never darkening the translucent smoked-glass background behind the card.
    canvas.save();
    final outer = Path()
      ..addRect(Rect.fromLTRB(-80, -80, size.width + 80, size.height + 80));
    final hole = Path()..addRRect(rrect);
    canvas.clipPath(Path.combine(PathOperation.difference, outer, hole));
    for (final shadow in shadows) {
      final paint = shadow.toPaint();
      final shifted = rrect.shift(shadow.offset).inflate(shadow.spreadRadius);
      canvas.drawRRect(shifted, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PinnedShadowPainter oldDelegate) {
    return oldDelegate.controller != controller ||
        oldDelegate.shadows != shadows ||
        oldDelegate.borderRadius != borderRadius;
  }
}

class _PinnedBorderPainter extends CustomPainter {
  final ScrollController? controller;
  final RRect Function(Size size) rrectBuilder;
  final Gradient gradient;
  final double borderRadius;

  _PinnedBorderPainter({
    this.controller,
    required this.rrectBuilder,
    required this.gradient,
    required this.borderRadius,
  }) : super(repaint: controller);

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = rrectBuilder(size);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..shader = gradient.createShader(rrect.outerRect);
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _PinnedBorderPainter oldDelegate) {
    return oldDelegate.controller != controller ||
        oldDelegate.gradient != gradient ||
        oldDelegate.borderRadius != borderRadius;
  }
}
