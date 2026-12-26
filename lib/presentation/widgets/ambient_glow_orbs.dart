import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// Shared adaptive backdrop:
/// - Dark Mode: neutral-cool Anodized Titanium + Overhead Studio Falloff + neutral grain
/// - Light Mode: warm off-white archival cotton paper with subtle light crumbles,
///   gentle fold creases, organic fibers, and delicate tactile paper grain.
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
  static ui.Image? _cachedPaperTile;
  static bool _isGeneratingDark = false;
  static bool _isGeneratingPaper = false;
  static final List<VoidCallback> _listeners = [];

  @override
  void initState() {
    super.initState();
    final needDark = !AppColors.isLight && _cachedGrain == null;
    final needPaper = AppColors.isLight && _cachedPaperTile == null;
    if (needDark || needPaper) {
      _listeners.add(_onTextureReady);
      if (needDark) _ensureGrainGenerated();
      if (needPaper) _ensurePaperTileGenerated();
    }
  }

  @override
  void dispose() {
    _listeners.remove(_onTextureReady);
    super.dispose();
  }

  void _onTextureReady() {
    if (mounted) {
      setState(() {});
    }
  }

  static void _notifyListeners() {
    final pending = List<VoidCallback>.from(_listeners);
    _listeners.clear();
    for (final cb in pending) {
      cb();
    }
  }

  static void _ensureGrainGenerated() {
    if (_isGeneratingDark || _cachedGrain != null) return;
    _isGeneratingDark = true;

    const size = 256;
    final pixels = Uint8List(size * size * 4);
    final rng = math.Random(11);
    for (int i = 0; i < size * size; i++) {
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
        _isGeneratingDark = false;
        _notifyListeners();
      },
    );
  }

  /// Generates a seamless 512×512 tactile crumpled archival paper texture
  /// using tileable multi-octave value noise, soft folded ridge creases,
  /// gentle directional lighting, fine cotton fibers, and micro tooth grain.
  static void _ensurePaperTileGenerated() {
    if (_isGeneratingPaper || _cachedPaperTile != null) return;
    _isGeneratingPaper = true;

    const size = 512;
    const gridMax = 64;
    final rng = math.Random(42);

    // Tileable random lattice for smooth periodic value noise
    double hash(int x, int y, int period, int seed) {
      final wx = ((x % period) + period) % period;
      final wy = ((y % period) + period) % period;
      int h = wx * 374761393 + wy * 668265263 + seed * 1442695041;
      h = (h ^ (h >> 13)) * 1274126177;
      h = h ^ (h >> 16);
      return (h & 0x7FFFFFFF) / 2147483647.0;
    }

    double smoothstep(double t) => t * t * (3.0 - 2.0 * t);

    double tileNoise(double px, double py, int period, int seed) {
      final gx = px * period;
      final gy = py * period;
      final ix = gx.floor();
      final iy = gy.floor();
      final fx = smoothstep(gx - ix);
      final fy = smoothstep(gy - iy);

      final v00 = hash(ix, iy, period, seed);
      final v10 = hash(ix + 1, iy, period, seed);
      final v01 = hash(ix, iy + 1, period, seed);
      final v11 = hash(ix + 1, iy + 1, period, seed);

      final top = v00 + (v10 - v00) * fx;
      final bot = v01 + (v11 - v01) * fx;
      return top + (bot - top) * fy;
    }

    // Build heightfield with soft paper crumbles (ridge creases + broad folds)
    final heights = Float32List(size * size);
    for (int y = 0; y < size; y++) {
      final ny = y / size;
      for (int x = 0; x < size; x++) {
        final nx = x / size;

        // Broad gentle paper undulation
        final broad = tileNoise(nx, ny, 4, 1);

        // Soft crumpled ridge creases (folded triangular ridges)
        final r1 = 1.0 - (tileNoise(nx, ny, 5, 17) * 2.0 - 1.0).abs();
        final r2 = 1.0 - (tileNoise(nx, ny, 9, 31) * 2.0 - 1.0).abs();
        final r3 = 1.0 - (tileNoise(nx, ny, 16, 53) * 2.0 - 1.0).abs();

        // Subtle sharper crease highlights
        final crease = math.pow(r1, 2.6) * 0.48 +
            math.pow(r2, 2.9) * 0.34 +
            math.pow(r3, 2.4) * 0.18;

        // Fine paper pulp unevenness
        final pulp = tileNoise(nx, ny, 32, 89) * 0.18 +
            tileNoise(nx, ny, gridMax, 131) * 0.10;

        heights[y * size + x] = broad * 0.32 + crease * 0.56 + pulp;
      }
    }

    // Shade heightfield with oblique upper-left warm daylight so crumbles pop softly
    final pixels = Uint8List(size * size * 4);
    for (int y = 0; y < size; y++) {
      final yUp = (y - 1 + size) % size;
      final yDn = (y + 1) % size;
      for (int x = 0; x < size; x++) {
        final xLt = (x - 1 + size) % size;
        final xRt = (x + 1) % size;

        final hC = heights[y * size + x];
        final dx = heights[y * size + xRt] - heights[y * size + xLt];
        final dy = heights[yDn * size + x] - heights[yUp * size + x];

        // Gentle oblique bevel lighting from top-left (-0.7, -0.7)
        final shade = (dx * -110.0) + (dy * -110.0) + (hC - 0.52) * 28.0;

        // Fine cotton paper tooth speckle
        final tooth = (rng.nextDouble() - 0.5) * 14.0;

        final delta = shade + tooth;
        // Neutral-warm gallery off-white paper base around #F5F4F1 (zero yellow cast)
        final r = (246.0 + delta).clamp(220.0, 255.0).toInt();
        final g = (245.0 + delta).clamp(219.0, 255.0).toInt();
        final b = (242.0 + delta * 0.99).clamp(216.0, 254.0).toInt();

        final idx = (y * size + x) * 4;
        pixels[idx] = r;
        pixels[idx + 1] = g;
        pixels[idx + 2] = b;
        pixels[idx + 3] = 255;
      }
    }

    // Draw ~180 delicate short cotton fiber flecks directly into the pixel buffer
    for (int i = 0; i < 180; i++) {
      double fx = rng.nextDouble() * size;
      double fy = rng.nextDouble() * size;
      final angle = rng.nextDouble() * math.pi * 2.0;
      final len = 6 + rng.nextInt(14);
      final isLight = rng.nextBool();
      final dfx = math.cos(angle);
      final dfy = math.sin(angle);
      for (int s = 0; s < len; s++) {
        final px = ((fx.round() % size) + size) % size;
        final py = ((fy.round() % size) + size) % size;
        final idx = (py * size + px) * 4;
        if (isLight) {
          pixels[idx] = math.min(255, pixels[idx] + 7);
          pixels[idx + 1] = math.min(255, pixels[idx + 1] + 6);
          pixels[idx + 2] = math.min(255, pixels[idx + 2] + 5);
        } else {
          pixels[idx] = math.max(0, pixels[idx] - 9);
          pixels[idx + 1] = math.max(0, pixels[idx + 1] - 9);
          pixels[idx + 2] = math.max(0, pixels[idx + 2] - 10);
        }
        fx += dfx;
        fy += dfy;
      }
    }

    ui.decodeImageFromPixels(
      pixels,
      size,
      size,
      ui.PixelFormat.rgba8888,
      (ui.Image image) {
        _cachedPaperTile = image;
        _isGeneratingPaper = false;
        _notifyListeners();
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
              paperTile: _cachedPaperTile,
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
  final ui.Image? paperTile;
  final bool isLight;

  static Size? _cachedSize;
  static bool? _cachedIsLight;
  static ui.Shader? _baseShader;
  static ui.Shader? _spotShader;
  static ui.Shader? _sheenShader;
  static ui.Shader? _lowerBounceShader;
  static ui.Image? _cachedGrainTile;
  static ui.Shader? _grainShader;
  static ui.Image? _cachedPaperRef;
  static ui.Shader? _paperShader;

  static final Paint _rectPaint = Paint();
  static final Paint _paperPaint = Paint()..filterQuality = FilterQuality.low;
  static final Paint _grainPaint = Paint()
    ..blendMode = BlendMode.softLight
    ..filterQuality = FilterQuality.none;

  const _TitaniumBackdropPainter({
    this.grainTile,
    this.paperTile,
    required this.isLight,
  });

  static void _ensureShaders(
    Size size,
    bool isLight,
    ui.Image? grain,
    ui.Image? paper,
  ) {
    if (_cachedSize != size || _cachedIsLight != isLight) {
      _cachedSize = size;
      _cachedIsLight = isLight;
      final w = size.width;
      final h = size.height;

      if (isLight) {
        // Gentle neutral daylight falloff & soft stone paper edge vignette
        _baseShader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, h),
          const [
            Color(0xFFF8F7F4),
            Color(0xFFF5F4F1),
            Color(0xFFECEBE6),
          ],
          const [0.0, 0.55, 1.0],
        );

        _spotShader = ui.Gradient.radial(
          Offset(w * 0.5, h * 0.04),
          w * 1.15,
          const [
            Color.fromRGBO(255, 255, 255, 0.34),
            Color.fromRGBO(250, 249, 247, 0.12),
            Color.fromRGBO(245, 244, 241, 0.0),
          ],
          const [0.0, 0.45, 1.0],
          TileMode.clamp,
          null,
          Offset(w * 0.5, -h * 0.06),
          0.0,
        );

        _sheenShader = ui.Gradient.linear(
          Offset.zero,
          Offset(w, h * 0.72),
          const [
            Color.fromRGBO(255, 255, 255, 0.0),
            Color.fromRGBO(255, 255, 255, 0.10),
            Color.fromRGBO(255, 255, 255, 0.0),
          ],
          const [0.0, 0.46, 0.54],
        );

        _lowerBounceShader = ui.Gradient.radial(
          Offset(w * 0.5, h * 0.98),
          w * 1.1,
          const [
            Color.fromRGBO(205, 203, 198, 0.18),
            Color.fromRGBO(216, 214, 209, 0.06),
            Color.fromRGBO(236, 235, 230, 0.0),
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

    if (grain != null && _cachedGrainTile != grain) {
      _cachedGrainTile = grain;
      _grainShader = ui.ImageShader(
        grain,
        TileMode.repeated,
        TileMode.repeated,
        Matrix4.identity().storage,
      );
    }

    if (paper != null && _cachedPaperRef != paper) {
      _cachedPaperRef = paper;
      _paperShader = ui.ImageShader(
        paper,
        TileMode.repeated,
        TileMode.repeated,
        Matrix4.identity().storage,
      );
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    _ensureShaders(size, isLight, grainTile, paperTile);
    final rect = Offset.zero & size;

    if (isLight && _paperShader != null) {
      // Draw real crumpled archival paper tile as base, then soft daylight vignette
      _paperPaint.shader = _paperShader;
      canvas.drawRect(rect, _paperPaint);

      _rectPaint.shader = _spotShader;
      canvas.drawRect(rect, _rectPaint);

      _rectPaint.shader = _lowerBounceShader;
      canvas.drawRect(rect, _rectPaint);
      return;
    }

    _rectPaint.shader = _baseShader;
    canvas.drawRect(rect, _rectPaint);

    _rectPaint.shader = _spotShader;
    canvas.drawRect(rect, _rectPaint);

    _rectPaint.shader = _sheenShader;
    canvas.drawRect(rect, _rectPaint);

    _rectPaint.shader = _lowerBounceShader;
    canvas.drawRect(rect, _rectPaint);

    if (!isLight && _grainShader != null) {
      _grainPaint.shader = _grainShader;
      canvas.drawRect(rect, _grainPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _TitaniumBackdropPainter oldDelegate) {
    return oldDelegate.grainTile != grainTile ||
        oldDelegate.paperTile != paperTile ||
        oldDelegate.isLight != isLight;
  }
}
