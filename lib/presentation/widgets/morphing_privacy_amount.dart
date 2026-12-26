import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../../core/utils/currency_formatter.dart';

/// Shared, ref-counted ticker clock driving ALL visible [MorphingShapeDotsRow]
/// widgets from a single frame callback instead of one AnimationController per
/// amount row. Automatically stops at 0Hz whenever no active row is visible
/// (e.g. privacy mode OFF, or user switched away from a TickerMode-gated tab).
class _PrivacyMorphClock extends ChangeNotifier {
  _PrivacyMorphClock._();
  static final _PrivacyMorphClock instance = _PrivacyMorphClock._();

  static const int _cycleMs = 3600;
  int _activeSubscribers = 0;
  Ticker? _ticker;
  int _elapsedOffsetMs = 0;
  int _sessionStartMs = 0;
  double progress = 0.0;

  void retain() {
    _activeSubscribers++;
    if (_activeSubscribers == 1) {
      _ticker ??= Ticker(_onTick);
      if (!_ticker!.isActive) {
        _sessionStartMs = DateTime.now().millisecondsSinceEpoch;
        _ticker!.start();
      }
    }
  }

  void release() {
    if (_activeSubscribers <= 0) return;
    _activeSubscribers--;
    if (_activeSubscribers == 0 && _ticker != null && _ticker!.isActive) {
      _elapsedOffsetMs = (progress * _cycleMs).round();
      _ticker!.stop();
    }
  }

  void _onTick(Duration elapsed) {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final totalMs = _elapsedOffsetMs + (nowMs - _sessionStartMs);
    progress = ((totalMs % _cycleMs) / _cycleMs);
    notifyListeners();
  }
}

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

  static final RegExp _commaRegex = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');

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
            _commaRegex,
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

/// Renders an entire row of asynchronous M3 morphing dots inside ONE single
/// CustomPaint driven by the shared [_PrivacyMorphClock] — zero widget rebuilds,
/// zero per-row AnimationControllers, zero allocations per frame.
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

class _MorphingShapeDotsRowState extends State<MorphingShapeDotsRow> {
  bool _isRetained = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final tickerEnabled = TickerMode.of(context);
    if (tickerEnabled && !_isRetained) {
      _PrivacyMorphClock.instance.retain();
      _isRetained = true;
    } else if (!tickerEnabled && _isRetained) {
      _PrivacyMorphClock.instance.release();
      _isRetained = false;
    }
  }

  @override
  void dispose() {
    if (_isRetained) {
      _PrivacyMorphClock.instance.release();
      _isRetained = false;
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final totalWidth = widget.count * (widget.size + widget.spacing);
    return RepaintBoundary(
      child: CustomPaint(
        size: Size(totalWidth, widget.size),
        painter: _M3MorphingDotsRowPainter(
          clock: _PrivacyMorphClock.instance,
          count: widget.count,
          dotSize: widget.size,
          spacing: widget.spacing,
          color: widget.color,
        ),
      ),
    );
  }
}

/// Zero-allocation CustomPainter rendering all staggered M3 shape-morphing dots
/// in a single canvas pass.
class _M3MorphingDotsRowPainter extends CustomPainter {
  final _PrivacyMorphClock clock;
  final int count;
  final double dotSize;
  final double spacing;
  final Color color;

  static const int _sampleCount = 72;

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
      profiles[0][i] = (0.82 - 0.22 * math.cos(4.0 * theta) + 0.04 * math.cos(8.0 * theta)).clamp(0.40, 1.0);
      profiles[1][i] = (0.84 + 0.16 * math.sin(9.0 * theta)).clamp(0.60, 1.0);
      final cos2 = math.cos(2.0 * theta);
      profiles[2][i] = (0.42 + 0.58 * (cos2 * cos2)).clamp(0.42, 1.0);
      final cos8 = math.cos(8.0 * theta);
      final petal = cos8 > 0 ? math.pow(cos8, 0.75).toDouble() : 0.0;
      profiles[3][i] = (0.44 + 0.56 * petal).clamp(0.44, 1.0);
    }
    return profiles;
  }

  _M3MorphingDotsRowPainter({
    required this.clock,
    required this.count,
    required this.dotSize,
    required this.spacing,
    required this.color,
  }) : super(repaint: clock);

  @override
  void paint(Canvas canvas, Size size) {
    final globalProgress = clock.progress;
    final radius = dotSize / 2.0;
    final centerY = size.height / 2.0;
    final stride = dotSize + spacing;
    _sharedPaint.color = color;

    for (int idx = 0; idx < count; idx++) {
      final phase = (globalProgress + (idx * 0.17)) % 1.0;
      final continuousStage = phase * 4.0;
      final stageIndex = continuousStage.floor() % 4;
      final nextStageIndex = (stageIndex + 1) % 4;
      final subProgress = continuousStage - continuousStage.floor();

      final double morphT;
      final double scale;
      if (subProgress < 0.18) {
        morphT = 0.0;
        scale = 1.0;
      } else {
        final s = (subProgress - 0.18) / 0.82;
        morphT = Curves.easeInOutCubic.transform(s);
        scale = 1.0 - 0.06 * math.sin(s * math.pi) + 0.04 * math.sin(s * 2.0 * math.pi);
      }

      final rotation = (stageIndex * (math.pi / 4.0)) + (morphT * (math.pi / 4.0));
      final rA = _shapeRadii[stageIndex];
      final rB = _shapeRadii[nextStageIndex];
      final cosR = math.cos(rotation);
      final sinR = math.sin(rotation);
      final centerX = (idx * stride) + (spacing / 2.0) + radius;

      _sharedPath.reset();
      for (int i = 0; i < _sampleCount; i++) {
        final cb = _cosTable[i];
        final sb = _sinTable[i];
        final currentRadius = (rA[i] + (rB[i] - rA[i]) * morphT) * radius * scale;
        final x = centerX + currentRadius * (cb * cosR - sb * sinR);
        final y = centerY + currentRadius * (sb * cosR + cb * sinR);

        if (i == 0) {
          _sharedPath.moveTo(x, y);
        } else {
          _sharedPath.lineTo(x, y);
        }
      }
      _sharedPath.close();
      canvas.drawPath(_sharedPath, _sharedPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _M3MorphingDotsRowPainter oldDelegate) {
    return oldDelegate.count != count ||
        oldDelegate.dotSize != dotSize ||
        oldDelegate.spacing != spacing ||
        oldDelegate.color != color ||
        oldDelegate.clock != clock;
  }
}
