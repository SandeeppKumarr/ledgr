import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/utils/currency_formatter.dart';

/// An expressive Material 3 Shape-Morphing privacy dot widget.
/// Cycles through 4 M3 shapes:
/// 1. 4-sided cookie
/// 2. 9-sided cookie
/// 3. 4-point diamond sparkle
/// 4. 8-petal flower
/// With asynchronous phase offsets across consecutive dots.
class MorphingPrivacyAmount extends StatelessWidget {
  final int cents;
  final TextStyle style;
  final String? prefix;
  final bool showSign;
  final double? dotSize;
  final double? dotSpacing;
  final int dotCount;
  final bool? isPrivate;

  const MorphingPrivacyAmount({
    super.key,
    required this.cents,
    required this.style,
    this.prefix,
    this.showSign = false,
    this.dotSize,
    this.dotSpacing,
    this.dotCount = 6,
    this.isPrivate,
  });

  @override
  Widget build(BuildContext context) {
    final private = isPrivate ?? CurrencyFormatter.isPrivacyMode;

    if (!private) {
      final dollars = cents / 100.0;
      final formatted = '\$${dollars.abs().toStringAsFixed(2).replaceAllMapped(
            RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
            (m) => '${m[1]},',
          )}';
      String text;
      if (prefix != null) {
        text = '$prefix$formatted';
      } else if (showSign) {
        text = cents > 0 ? '+$formatted' : (cents < 0 ? '-$formatted' : formatted);
      } else {
        text = formatted;
      }
      return Text(text, style: style);
    }

    final fontSize = style.fontSize ?? 16.0;
    final effectiveDotSize = dotSize ?? (fontSize * 0.44).clamp(7.0, 15.0);
    final effectiveSpacing = dotSpacing ?? (effectiveDotSize * 0.38).clamp(2.5, 6.0);
    final effectiveColor = style.color ?? Colors.white;

    // Resolve leading sign symbol
    String leadingSymbol = '\$';
    if (prefix != null) {
      leadingSymbol = prefix!;
    } else if (showSign) {
      leadingSymbol = cents > 0 ? '+\$' : (cents < 0 ? '-\$' : '\$');
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          leadingSymbol,
          style: style,
        ),
        SizedBox(width: effectiveSpacing),
        MorphingShapeDotsRow(
          count: dotCount,
          size: effectiveDotSize,
          spacing: effectiveSpacing,
          color: effectiveColor,
        ),
      ],
    );
  }
}

/// A row of asynchronous M3 morphing shape dots driven by a single efficient controller.
class MorphingShapeDotsRow extends StatefulWidget {
  final int count;
  final double size;
  final double spacing;
  final Color color;

  const MorphingShapeDotsRow({
    super.key,
    required this.count,
    required this.size,
    required this.spacing,
    required this.color,
  });

  @override
  State<MorphingShapeDotsRow> createState() => _MorphingShapeDotsRowState();
}

class _MorphingShapeDotsRowState extends State<MorphingShapeDotsRow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    // 3600ms total loop for 4 shapes (900ms per shape transition)
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final globalProgress = _controller.value;
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: List.generate(widget.count, (index) {
            // Asynchronous stagger: each dot is offset by a golden fraction of the cycle
            final phase = (globalProgress + (index * 0.17)) % 1.0;
            return Padding(
              padding: EdgeInsets.symmetric(horizontal: widget.spacing / 2),
              child: CustomPaint(
                size: Size(widget.size, widget.size),
                painter: _M3MorphingShapePainter(
                  progress: phase,
                  color: widget.color,
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

/// CustomPainter that renders continuous M3 shape morphing between:
/// 0: 4-sided cookie
/// 1: 9-sided cookie
/// 2: 4-point diamond sparkle
/// 3: 8-petal flower
class _M3MorphingShapePainter extends CustomPainter {
  final double progress; // 0.0 .. 1.0
  final Color color;

  static const int _sampleCount = 72;

  // Precomputed radius profiles for the 4 M3 shapes (normalized to unit radius 1.0)
  static final List<List<double>> _shapeRadii = _generateShapeProfiles();

  static List<List<double>> _generateShapeProfiles() {
    final profiles = List.generate(4, (_) => List<double>.filled(_sampleCount, 0.0));
    for (int i = 0; i < _sampleCount; i++) {
      final theta = (i * 2.0 * math.pi) / _sampleCount;

      // 1. 4-sided cookie: 4 pronounced rounded scallops
      profiles[0][i] = 0.70 + 0.30 * math.cos(4.0 * theta);

      // 2. 9-sided cookie: 9 delicate rippling scallops
      profiles[1][i] = 0.82 + 0.18 * math.cos(9.0 * theta);

      // 3. 4-point diamond sparkle: deep concave swoops to needle tips
      final cos2 = math.cos(2.0 * theta);
      final cos4 = cos2 * cos2;
      profiles[2][i] = 0.20 + 0.80 * (cos4 * cos4);

      // 4. 8-petal flower: smooth rounded convex petals
      profiles[3][i] = 0.68 + 0.32 * math.cos(8.0 * theta);
    }
    return profiles;
  }

  _M3MorphingShapePainter({
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.width / 2.0;
    final center = Offset(size.width / 2.0, size.height / 2.0);

    // Map 0.0 .. 1.0 into 4 stages: [0..1), [1..2), [2..3), [3..4)
    final continuousStage = progress * 4.0;
    final stageIndex = continuousStage.floor() % 4;
    final nextStageIndex = (stageIndex + 1) % 4;
    final subProgress = continuousStage - continuousStage.floor();

    // M3 Expressive motion curve:
    // Dwell for 18% of step, then elastic spring morph for remaining 82%
    final double morphT;
    final double scale;
    if (subProgress < 0.18) {
      morphT = 0.0;
      scale = 1.0;
    } else {
      final s = (subProgress - 0.18) / 0.82;
      morphT = Curves.easeInOutCubic.transform(s);
      // M3 subtle anticipation squash + bloom overshoot
      scale = 1.0 - 0.08 * math.sin(s * math.pi) + 0.04 * math.sin(s * 2.0 * math.pi);
    }

    // Rotation: 45 degrees rotation per morph
    final rotation = (stageIndex * (math.pi / 4.0)) + (morphT * (math.pi / 4.0));

    final rA = _shapeRadii[stageIndex];
    final rB = _shapeRadii[nextStageIndex];

    final path = Path();
    for (int i = 0; i < _sampleCount; i++) {
      final baseTheta = (i * 2.0 * math.pi) / _sampleCount;
      final theta = baseTheta + rotation;
      final currentRadius = (rA[i] + (rB[i] - rA[i]) * morphT) * radius * scale;

      final x = center.dx + currentRadius * math.cos(theta);
      final y = center.dy + currentRadius * math.sin(theta);

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _M3MorphingShapePainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}
