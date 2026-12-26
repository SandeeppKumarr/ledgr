import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/utils/currency_formatter.dart';

/// An expressive Material 3 Shape-Morphing privacy dot widget.
/// Cycles through the 4 exact M3 shapes requested by the user:
/// 1. 4-sided cookie (concave sides, 4 rounded corner lobes)
/// 2. 9-sided cookie (9 soft rippling scallops)
/// 3. 4-point diamond sparkle (✦ sharp cardinal tips, deep concave swoops)
/// 4. 8-petal flower (8 distinct rounded oval petals)
/// With asynchronous phase offsets across consecutive dots and M3 spring morphing.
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
    final private = isPrivate ?? CurrencyFormatter.overviewPrivacyMode;

    if (!private) {
      final dollars = cents / 100.0;
      final numStr = dollars.abs().toStringAsFixed(2).replaceAllMapped(
            RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
            (m) => '${m[1]},',
          );
      String text;
      if (prefix != null) {
        if (prefix!.contains(r'$')) {
          text = '$prefix$numStr';
        } else {
          text = '$prefix\$$numStr';
        }
      } else if (showSign) {
        text = cents > 0 ? '+\$$numStr' : (cents < 0 ? '-\$$numStr' : '\$$numStr');
      } else {
        text = cents < 0 ? '-\$$numStr' : '\$$numStr';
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
    } else if (cents < 0) {
      leadingSymbol = '-\$';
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
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final globalProgress = _controller.value;
          return Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: List.generate(widget.count, (index) {
              // Asynchronous stagger: each dot is offset by a fraction of the cycle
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
      ),
    );
  }
}

/// CustomPainter that renders continuous M3 shape morphing between:
/// 0: 4-sided cookie (concave sides, 4 rounded corner lobes)
/// 1: 9-sided cookie (9 delicate rippling scallops)
/// 2: 4-point diamond sparkle (✦ sharp cardinal tips, deep concave swoops)
/// 3: 8-petal flower (8 distinct rounded oval petals)
class _M3MorphingShapePainter extends CustomPainter {
  final double progress; // 0.0 .. 1.0
  final Color color;

  static const int _sampleCount = 72;

  // Precomputed radius profiles for the 4 M3 shapes (normalized to unit radius 1.0)
  static final List<List<double>> _shapeRadii = _generateShapeProfiles();
  static final List<double> _cosTable = List<double>.generate(
    _sampleCount,
    (i) => math.cos((i * 2.0 * math.pi) / _sampleCount),
  );
  static final List<double> _sinTable = List<double>.generate(
    _sampleCount,
    (i) => math.sin((i * 2.0 * math.pi) / _sampleCount),
  );
  static final Path _sharedPath = Path();
  static final Paint _sharedPaint = Paint()
    ..style = PaintingStyle.fill
    ..isAntiAlias = true;

  static List<List<double>> _generateShapeProfiles() {
    final profiles = List.generate(4, (_) => List<double>.filled(_sampleCount, 0.0));
    for (int i = 0; i < _sampleCount; i++) {
      final theta = (i * 2.0 * math.pi) / _sampleCount;

      // 1. 4-sided cookie: concave indentations on top/bottom/left/right,
      //    and 4 prominent rounded corner lobes at 45°, 135°, 225°, 315°
      //    (Matches the M3 "4-sided cookie" reference image exactly)
      profiles[0][i] = (0.82 - 0.22 * math.cos(4.0 * theta) + 0.04 * math.cos(8.0 * theta)).clamp(0.40, 1.0);

      // 2. 9-sided cookie: 9 delicate rounded scallops around perimeter
      //    with top scallop at 12 o'clock
      //    (Matches the M3 "9-sided cookie" reference image exactly)
      profiles[1][i] = (0.84 + 0.16 * math.sin(9.0 * theta)).clamp(0.60, 1.0);

      // 3. Plump 4-point diamond star (✦):
      //    Thick, elegant gemstone star with broad 42% waist and 4 distinct points
      //    (Smoothly sweeps from 1.0 at tips to 0.42 at waists, never a skinny "+")
      final cos2 = math.cos(2.0 * theta);
      profiles[2][i] = (0.42 + 0.58 * (cos2 * cos2)).clamp(0.42, 1.0);

      // 4. 8-petal flower: 8 distinct rounded oval petals
      //    with deep crevices between them and top petal at 12 o'clock
      //    (Matches the M3 "Flower" reference image exactly)
      final cos8 = math.cos(8.0 * theta);
      final petal = cos8 > 0 ? math.pow(cos8, 0.75).toDouble() : 0.0;
      profiles[3][i] = (0.44 + 0.56 * petal).clamp(0.44, 1.0);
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
    // Dwell for 18% of step (settled recognition), then elastic spring morph for remaining 82%
    final double morphT;
    final double scale;
    if (subProgress < 0.18) {
      morphT = 0.0;
      scale = 1.0;
    } else {
      final s = (subProgress - 0.18) / 0.82;
      morphT = Curves.easeInOutCubic.transform(s);
      // M3 signature subtle anticipation squash (-6%) + bloom overshoot (+4%)
      scale = 1.0 - 0.06 * math.sin(s * math.pi) + 0.04 * math.sin(s * 2.0 * math.pi);
    }

    // M3 Rotation: continuous smooth 45° spin per morph step
    final rotation = (stageIndex * (math.pi / 4.0)) + (morphT * (math.pi / 4.0));

    final rA = _shapeRadii[stageIndex];
    final rB = _shapeRadii[nextStageIndex];
    final cosR = math.cos(rotation);
    final sinR = math.sin(rotation);

    // Zero-allocation reuse with trig angle-addition (cos/sin lookup tables)
    _sharedPath.reset();
    for (int i = 0; i < _sampleCount; i++) {
      final cb = _cosTable[i];
      final sb = _sinTable[i];
      final currentRadius = (rA[i] + (rB[i] - rA[i]) * morphT) * radius * scale;
      final x = center.dx + currentRadius * (cb * cosR - sb * sinR);
      final y = center.dy + currentRadius * (sb * cosR + cb * sinR);

      if (i == 0) {
        _sharedPath.moveTo(x, y);
      } else {
        _sharedPath.lineTo(x, y);
      }
    }
    _sharedPath.close();

    _sharedPaint.color = color;
    canvas.drawPath(_sharedPath, _sharedPaint);
  }

  @override
  bool shouldRepaint(covariant _M3MorphingShapePainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}
