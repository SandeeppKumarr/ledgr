import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

/// Unified Anodized Titanium + Overhead Studio Falloff background.
/// Replaces the legacy cyan/purple glowing orbs across all screens with:
/// - Deep matte carbon vertical base (`#12151B -> #0B0C0F -> #060709`)
/// - Single neutral cool-silver overhead studio spotlight wash
/// - Subtle diagonal anodized bevel sheen
/// - Cached 256×256 monochrome film grain tile (kills OLED banding, zero GPU churn)
///
/// Legacy [primaryColor] and [secondaryColor] parameters are kept optional for
/// call-site compatibility and intentionally ignored so every screen shares
/// the same cohesive obsidian hardware backdrop.
class AmbientGlowOrbs extends StatelessWidget {
  final Color? primaryColor;
  final Color? secondaryColor;

  const AmbientGlowOrbs({
    super.key,
    this.primaryColor,
    this.secondaryColor,
  });

  @override
  Widget build(BuildContext context) {
    return const Positioned.fill(
      child: IgnorePointer(
        child: RepaintBoundary(
          child: Stack(
            fit: StackFit.expand,
            children: [
              // 1. Deep cool obsidian / gunmetal vertical base
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.0, 0.45, 1.0],
                    colors: [
                      Color(0xFF0F141D),
                      Color(0xFF080B11),
                      Color(0xFF04060A),
                    ],
                  ),
                ),
              ),
              // 2. Single crisp cool ice-silver overhead studio spotlight falloff
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0.0, -0.88),
                    radius: 1.35,
                    stops: [0.0, 0.40, 1.0],
                    colors: [
                      Color(0x3AC8DAFA), // ~23% cool ice-silver studio light
                      Color(0x169BB4D8), // ~9% cool steel falloff
                      Color(0x00000000),
                    ],
                  ),
                ),
              ),
              // 3. Subtle cool diagonal anodized bevel sheen
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment(1.0, 0.45),
                    stops: [0.0, 0.46, 0.54, 1.0],
                    colors: [
                      Color(0x00FFFFFF),
                      Color(0x0FC8D8F5), // ~6% cool metallic bevel
                      Color(0x00FFFFFF),
                      Color(0x00FFFFFF),
                    ],
                  ),
                ),
              ),
              // 4. Static cached micro film grain tile (anti-banding matte finish)
              _TitaniumGrainLayer(),
            ],
          ),
        ),
      ),
    );
  }
}

class _TitaniumGrainLayer extends StatefulWidget {
  const _TitaniumGrainLayer();

  @override
  State<_TitaniumGrainLayer> createState() => _TitaniumGrainLayerState();
}

class _TitaniumGrainLayerState extends State<_TitaniumGrainLayer> {
  static ui.Image? _cachedTile;
  static bool _isGenerating = false;
  static final List<VoidCallback> _listeners = [];

  @override
  void initState() {
    super.initState();
    if (_cachedTile == null) {
      _listeners.add(_onTileReady);
      _ensureTileGenerated();
    }
  }

  @override
  void dispose() {
    _listeners.remove(_onTileReady);
    super.dispose();
  }

  void _onTileReady() {
    if (mounted) {
      setState(() {});
    }
  }

  static void _ensureTileGenerated() {
    if (_isGenerating || _cachedTile != null) return;
    _isGenerating = true;

    const size = 256;
    final pixels = Uint8List(size * size * 4);
    final rng = math.Random(11);
    for (int i = 0; i < size * size; i++) {
      // Premultiplied RGBA8888 cool-tinted matte micro-grain (R < G < B <= A).
      // Keeps dark AMOLED pixels cool slate instead of shifting warm/brownish.
      final isLight = rng.nextBool();
      final alpha = rng.nextInt(10); // 0..9
      final r = isLight ? (alpha * 0.72).round() : 0;
      final g = isLight ? (alpha * 0.86).round() : 0;
      final b = isLight ? alpha : 0;
      final idx = i * 4;
      pixels[idx] = r;
      pixels[idx + 1] = g;
      pixels[idx + 2] = b;
      pixels[idx + 3] = alpha;
    }

    ui.decodeImageFromPixels(
      pixels,
      size,
      size,
      ui.PixelFormat.rgba8888,
      (ui.Image image) {
        _cachedTile = image;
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
    final tile = _cachedTile;
    if (tile == null) return const SizedBox.shrink();

    return CustomPaint(
      painter: _GrainTilePainter(tile),
    );
  }
}

class _GrainTilePainter extends CustomPainter {
  final ui.Image tile;

  const _GrainTilePainter(this.tile);

  @override
  void paint(Canvas canvas, Size size) {
    final shader = ui.ImageShader(
      tile,
      TileMode.repeated,
      TileMode.repeated,
      Matrix4.identity().storage,
    );
    final paint = Paint()
      ..shader = shader
      ..filterQuality = FilterQuality.none;
    canvas.drawRect(Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(covariant _GrainTilePainter oldDelegate) {
    return oldDelegate.tile != tile;
  }
}
