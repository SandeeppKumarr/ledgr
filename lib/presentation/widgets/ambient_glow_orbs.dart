import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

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
            painter: _TitaniumBackdropPainter(
              grainTile: _cachedGrain,
              isLight: AppColors.isLight,
            ),
          ),
        ),
      ),
    );
  }
}

class _TitaniumBackdropPainter extends CustomPainter {
  final ui.Image? grainTile;
  final bool isLight;

  // Cached shaders keyed by Size + mode + grainTile so paint() allocates zero GPU objects per frame.
  static Size? _cachedSize;
  static bool? _cachedIsLight;
  static ui.Shader? _baseShader;
  static ui.Shader? _spotShader;
  static ui.Shader? _sheenShader;
  static ui.Shader? _lowerBounceShader;
  static ui.Image? _cachedGrainTile;
  static ui.Shader? _grainShader;
  static final Paint _rectPaint = Paint();
  static final Paint _grainPaint = Paint()
    ..blendMode = BlendMode.softLight
    ..filterQuality = FilterQuality.none;

  const _TitaniumBackdropPainter({
    this.grainTile,
    required this.isLight,
  });

  static void _ensureShaders(Size size, bool isLight, ui.Image? tile) {
    if (_cachedSize != size || _cachedIsLight != isLight) {
      _cachedSize = size;
      _cachedIsLight = isLight;
      final w = size.width;
      final h = size.height;

      if (isLight) {
        // Warm archival off-white paper backdrop (#F7F4EE -> #F3EFE7 -> #EAE4D8)
        _baseShader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, h),
          const [
            Color(0xFFF7F4EE),
            Color(0xFFF3EFE7),
            Color(0xFFEBE5DA),
          ],
          const [0.0, 0.52, 1.0],
        );

        _spotShader = ui.Gradient.radial(
          Offset(w * 0.5, h * 0.06),
          w * 1.15,
          const [
            Color.fromRGBO(255, 253, 248, 0.72),
            Color.fromRGBO(252, 248, 240, 0.28),
            Color.fromRGBO(243, 239, 231, 0.0),
          ],
          const [0.0, 0.42, 1.0],
          TileMode.clamp,
          null,
          Offset(w * 0.5, -h * 0.06),
          0.0,
        );

        _sheenShader = ui.Gradient.linear(
          Offset.zero,
          Offset(w, h * 0.72),
          const [
            Color.fromRGBO(255, 252, 245, 0.0),
            Color.fromRGBO(255, 252, 245, 0.24),
            Color.fromRGBO(255, 252, 245, 0.0),
          ],
          const [0.0, 0.46, 0.54],
        );

        _lowerBounceShader = ui.Gradient.radial(
          Offset(w * 0.5, h * 0.96),
          w * 1.05,
          const [
            Color.fromRGBO(218, 208, 190, 0.26),
            Color.fromRGBO(226, 218, 202, 0.08),
            Color.fromRGBO(235, 229, 218, 0.0),
          ],
          const [0.0, 0.48, 1.0],
        );
      } else {
        _baseShader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, h),
          const [
            Color(0xFF12151C),
            Color(0xFF0F1218),
            Color(0xFF0B0E14),
          ],
          const [0.0, 0.48, 1.0],
        );

        _spotShader = ui.Gradient.radial(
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

        _sheenShader = ui.Gradient.linear(
          Offset.zero,
          Offset(w, h * 0.7),
          const [
            Color.fromRGBO(255, 255, 255, 0.0),
            Color.fromRGBO(226, 232, 243, 0.045),
            Color.fromRGBO(255, 255, 255, 0.0),
          ],
          const [0.0, 0.46, 0.54],
        );

        _lowerBounceShader = ui.Gradient.radial(
          Offset(w * 0.5, h * 0.94),
          w * 1.05,
          const [
            Color.fromRGBO(196, 206, 224, 0.065),
            Color.fromRGBO(150, 162, 184, 0.025),
            Color.fromRGBO(0, 0, 0, 0.0),
          ],
          const [0.0, 0.45, 1.0],
        );
      }
    }

    if (tile != null && _cachedGrainTile != tile) {
      _cachedGrainTile = tile;
      _grainShader = ui.ImageShader(
        tile,
        TileMode.repeated,
        TileMode.repeated,
        Matrix4.identity().storage,
      );
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    _ensureShaders(size, isLight, grainTile);
    final rect = Offset.zero & size;

    _rectPaint.shader = _baseShader;
    canvas.drawRect(rect, _rectPaint);

    _rectPaint.shader = _spotShader;
    canvas.drawRect(rect, _rectPaint);

    _rectPaint.shader = _sheenShader;
    canvas.drawRect(rect, _rectPaint);

    _rectPaint.shader = _lowerBounceShader;
    canvas.drawRect(rect, _rectPaint);

    if (_grainShader != null) {
      _grainPaint.shader = _grainShader;
      _grainPaint.color = isLight
          ? const Color.fromRGBO(255, 255, 255, 0.34)
          : const Color(0xFFFFFFFF);
      canvas.drawRect(rect, _grainPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _TitaniumBackdropPainter oldDelegate) {
    return oldDelegate.grainTile != grainTile || oldDelegate.isLight != isLight;
  }
}
