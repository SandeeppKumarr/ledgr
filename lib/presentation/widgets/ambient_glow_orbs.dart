import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

/// Neutral Anodized Titanium + Overhead Studio Falloff background.
/// Exact 1:1 port of the HTML preview using direct Canvas coordinates:
/// - True neutral graphite/carbon base (`#12151C -> #0F1218 -> #0B0E14`)
/// - Exact two-point radial studio spotlight in clean neutral silver-white
/// - Subtle diagonal anodized bevel sheen (`0..w, 0..0.7*h`)
/// - Very subtle lower ambient titanium bounce wash for low-brightness AMOLED depth
/// - Cached 256×256 neutral mid-gray `softLight` micro-grain (zero color cast,
///   zero brightness shift, kills OLED banding, zero GPU churn)
///
/// Legacy [primaryColor] and [secondaryColor] parameters are kept optional for
/// call-site compatibility and intentionally ignored so every screen shares
/// the same cohesive obsidian hardware backdrop.
class AmbientGlowOrbs extends StatefulWidget {
  final Color? primaryColor;
  final Color? secondaryColor;

  const AmbientGlowOrbs({
    super.key,
    this.primaryColor,
    this.secondaryColor,
  });

  @override
  State<AmbientGlowOrbs> createState() => _AmbientGlowOrbsState();
}

class _AmbientGlowOrbsState extends State<AmbientGlowOrbs> {
  static ui.Image? _cachedGrain;
  static bool _isGenerating = false;
  static final List<VoidCallback> _listeners = [];

  @override
  void initState() {
    super.initState();
    if (_cachedGrain == null) {
      _listeners.add(_onGrainReady);
      _ensureGrainGenerated();
    }
  }

  @override
  void dispose() {
    _listeners.remove(_onGrainReady);
    super.dispose();
  }

  void _onGrainReady() {
    if (mounted) {
      setState(() {});
    }
  }

  static void _ensureGrainGenerated() {
    if (_isGenerating || _cachedGrain != null) return;
    _isGenerating = true;

    const size = 256;
    final pixels = Uint8List(size * size * 4);
    final rng = math.Random(11);
    for (int i = 0; i < size * size; i++) {
      // Opaque neutral mid-gray noise (100..156, centered at exact 128).
      // Valid premultiplied alpha (A = 255) and color-neutral under softLight —
      // crisp anodized micro-grain visible both naked and through translucent glass.
      final v = 128 + (rng.nextInt(57) - 28);
      final idx = i * 4;
      pixels[idx] = v;
      pixels[idx + 1] = v;
      pixels[idx + 2] = v;
      pixels[idx + 3] = 255;
    }

    ui.decodeImageFromPixels(
      pixels,
      size,
      size,
      ui.PixelFormat.rgba8888,
      (ui.Image image) {
        _cachedGrain = image;
        _isGenerating = false;
        final pending = List<VoidCallback>.from(_listeners);
        _listeners.clear();
        for (final cb in pending) {
          cb();
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _TitaniumBackdropPainter(grainTile: _cachedGrain),
          ),
        ),
      ),
    );
  }
}

class _TitaniumBackdropPainter extends CustomPainter {
  final ui.Image? grainTile;

  const _TitaniumBackdropPainter({this.grainTile});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;

    // 1. Neutral-cool anodized titanium vertical base (gently lifted mid/bottom
    // so low-brightness AMOLED screens never crush the lower half to flat black)
    final basePaint = Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        Offset(0, h),
        const [
          Color(0xFF12151C),
          Color(0xFF0F1218),
          Color(0xFF0B0E14),
        ],
        const [0.0, 0.48, 1.0],
      );
    canvas.drawRect(rect, basePaint);

    // 2. Exact HTML two-point overhead spotlight (subtle cool white-silver)
    // HTML: createRadialGradient(w * 0.5, -h * 0.08, 0, w * 0.5, h * 0.08, w * 1.15)
    final spotPaint = Paint()
      ..shader = ui.Gradient.radial(
        Offset(w * 0.5, h * 0.08),
        w * 1.15,
        const [
          Color.fromRGBO(226, 232, 243, 0.20),
          Color.fromRGBO(182, 190, 204, 0.08),
          Color.fromRGBO(0, 0, 0, 0.0),
        ],
        const [0.0, 0.35, 1.0],
        TileMode.clamp,
        null,
        Offset(w * 0.5, -h * 0.08),
        0.0,
      );
    canvas.drawRect(rect, spotPaint);

    // 3. Exact HTML diagonal bevel sheen (0,0 -> w, h*0.7)
    final sheenPaint = Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        Offset(w, h * 0.7),
        const [
          Color.fromRGBO(255, 255, 255, 0.0),
          Color.fromRGBO(226, 232, 243, 0.045),
          Color.fromRGBO(255, 255, 255, 0.0),
        ],
        const [0.0, 0.46, 0.54],
      );
    canvas.drawRect(rect, sheenPaint);

    // 3b. Subtle lower ambient titanium bounce wash so the bottom half and
    // floating nav bar always have gentle titanium depth to refract
    final lowerBouncePaint = Paint()
      ..shader = ui.Gradient.radial(
        Offset(w * 0.5, h * 0.94),
        w * 1.05,
        const [
          Color.fromRGBO(196, 206, 224, 0.065),
          Color.fromRGBO(150, 162, 184, 0.025),
          Color.fromRGBO(0, 0, 0, 0.0),
        ],
        const [0.0, 0.45, 1.0],
      );
    canvas.drawRect(rect, lowerBouncePaint);

    // 4. Neutral mid-gray micro-grain via softLight (zero color shift, zero TV static)
    final tile = grainTile;
    if (tile != null) {
      final grainPaint = Paint()
        ..shader = ui.ImageShader(
          tile,
          TileMode.repeated,
          TileMode.repeated,
          Matrix4.identity().storage,
        )
        ..blendMode = BlendMode.softLight
        ..filterQuality = FilterQuality.none;
      canvas.drawRect(rect, grainPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _TitaniumBackdropPainter oldDelegate) {
    return oldDelegate.grainTile != grainTile;
  }
}
