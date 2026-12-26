import 'dart:math' as math;
import 'package:flutter/material.dart';

/// 10 selectable non-human obsidian-titanium emblem avatars for Offline Vault users.
///
/// NOTE (Nano Banana 3 Asset Rule): These vector geometric placeholders render
/// cleanly today with zero binary bloat. Once the 10 generated square PNG avatars
/// are saved under `expense_app/assets/images/avatar_01.png` .. `avatar_10.png`,
/// flip [useGeneratedPngs] to `true` to load them seamlessly.
class LedgrAvatar extends StatelessWidget {
  static const bool useGeneratedPngs = false;
  static const int count = 10;

  static const List<String> names = [
    'Monolith',
    'Eclipse',
    'Prism',
    'Meridian',
    'Horizon',
    'Zenith',
    'Lattice',
    'Helix',
    'Orbit',
    'Apex',
  ];

  final int index;
  final double size;
  final bool showBorder;
  final bool isSelected;

  const LedgrAvatar({
    super.key,
    required this.index,
    this.size = 40,
    this.showBorder = true,
    this.isSelected = false,
  });

  int get _safeIndex => index.clamp(0, count - 1);

  @override
  Widget build(BuildContext context) {
    final safeIdx = _safeIndex;
    final assetNum = (safeIdx + 1).toString().padLeft(2, '0');
    final borderWidth = isSelected ? 1.8 : 1.1;
    final borderColor = isSelected
        ? Colors.white.withOpacity(0.88)
        : Colors.white.withOpacity(0.20);

    return Container(
      width: size,
      height: size,
      padding: showBorder ? EdgeInsets.all(isSelected ? 2.5 : 2.0) : EdgeInsets.zero,
      decoration: showBorder
          ? BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: borderColor, width: borderWidth),
            )
          : null,
      child: ClipOval(
        child: useGeneratedPngs
            ? Image.asset(
                'assets/images/avatar_$assetNum.png',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _VectorEmblem(index: safeIdx),
              )
            : _VectorEmblem(index: safeIdx),
      ),
    );
  }
}

class _VectorEmblem extends StatelessWidget {
  final int index;
  const _VectorEmblem({required this.index});

  // Subtle architectural obsidian-metal gradients (neutral-cool titanium spectrum)
  static const List<List<Color>> _bgPalettes = [
    [Color(0xFF282E3A), Color(0xFF0E1117)], // 0 Monolith (Steel)
    [Color(0xFF1F2B2E), Color(0xFF0B1113)], // 1 Eclipse (Emerald Slate)
    [Color(0xFF2A2636), Color(0xFF0F0D15)], // 2 Prism (Smoke Indigo)
    [Color(0xFF232C38), Color(0xFF0C1016)], // 3 Meridian (Deep Titanium)
    [Color(0xFF2E2A27), Color(0xFF12100E)], // 4 Horizon (Warm Bronze Slate)
    [Color(0xFF273036), Color(0xFF0D1215)], // 5 Zenith (Frost Iron)
    [Color(0xFF2C262E), Color(0xFF100E12)], // 6 Lattice (Graphite Plum)
    [Color(0xFF1E2D28), Color(0xFF0A110F)], // 7 Helix (Forest Obsidian)
    [Color(0xFF292D36), Color(0xFF0E1016)], // 8 Orbit (Chrome Night)
    [Color(0xFF312A2A), Color(0xFF120E0F)], // 9 Apex (Smoked Burgundy)
  ];

  static const List<Color> _accentTones = [
    Color(0xFFD5DCE8),
    Color(0xFF5EEAD4),
    Color(0xFFC4B5FD),
    Color(0xFF93C5FD),
    Color(0xFFE7C79B),
    Color(0xFFCBD5E1),
    Color(0xFFE2B6D5),
    Color(0xFF6EE7B7),
    Color(0xFFE2E8F0),
    Color(0xFFE59CA8),
  ];

  @override
  Widget build(BuildContext context) {
    final safe = index.clamp(0, _bgPalettes.length - 1);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _bgPalettes[safe],
        ),
      ),
      child: CustomPaint(
        painter: _EmblemPainter(
          variant: safe,
          accent: _accentTones[safe],
        ),
      ),
    );
  }
}

class _EmblemPainter extends CustomPainter {
  final int variant;
  final Color accent;

  const _EmblemPainter({required this.variant, required this.accent});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final c = Offset(w * 0.5, h * 0.5);
    final r = math.min(w, h) * 0.30;

    final stroke = Paint()
      ..color = accent.withOpacity(0.88)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.048).clamp(1.2, 2.6)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()
      ..color = accent.withOpacity(0.24)
      ..style = PaintingStyle.fill;

    final solid = Paint()
      ..color = accent.withOpacity(0.88)
      ..style = PaintingStyle.fill;

    switch (variant) {
      case 0: // Monolith — twin vertical slabs
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(c.dx - r * 0.42, c.dy), width: r * 0.56, height: r * 1.55),
            Radius.circular(r * 0.16),
          ),
          solid,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(c.dx + r * 0.42, c.dy + r * 0.16), width: r * 0.56, height: r * 1.22),
            Radius.circular(r * 0.16),
          ),
          fill,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(c.dx + r * 0.42, c.dy + r * 0.16), width: r * 0.56, height: r * 1.22),
            Radius.circular(r * 0.16),
          ),
          stroke,
        );
        break;
      case 1: // Eclipse — crescent ring
        canvas.drawCircle(c, r * 0.96, stroke);
        canvas.drawCircle(Offset(c.dx + r * 0.30, c.dy - r * 0.18), r * 0.62, solid);
        break;
      case 2: // Prism — diamond + inner facet
        final diamond = Path()
          ..moveTo(c.dx, c.dy - r * 1.08)
          ..lineTo(c.dx + r * 0.95, c.dy)
          ..lineTo(c.dx, c.dy + r * 1.08)
          ..lineTo(c.dx - r * 0.95, c.dy)
          ..close();
        canvas.drawPath(diamond, fill);
        canvas.drawPath(diamond, stroke);
        canvas.drawLine(Offset(c.dx, c.dy - r * 1.08), Offset(c.dx, c.dy + r * 1.08), stroke);
        break;
      case 3: // Meridian — globe rings
        canvas.drawCircle(c, r * 0.95, stroke);
        canvas.drawOval(Rect.fromCenter(center: c, width: r * 0.92, height: r * 1.9), stroke);
        canvas.drawLine(Offset(c.dx - r * 0.95, c.dy), Offset(c.dx + r * 0.95, c.dy), stroke);
        break;
      case 4: // Horizon — layered sun lines
        canvas.drawArc(
          Rect.fromCenter(center: Offset(c.dx, c.dy + r * 0.12), width: r * 1.4, height: r * 1.4),
          math.pi,
          math.pi,
          true,
          solid,
        );
        canvas.drawLine(Offset(c.dx - r * 1.05, c.dy + r * 0.36), Offset(c.dx + r * 1.05, c.dy + r * 0.36), stroke);
        canvas.drawLine(Offset(c.dx - r * 0.72, c.dy + r * 0.72), Offset(c.dx + r * 0.72, c.dy + r * 0.72), stroke);
        break;
      case 5: // Zenith — chevron tower
        for (int i = -1; i <= 1; i++) {
          final dy = i * r * 0.50;
          final p = Path()
            ..moveTo(c.dx - r * 0.85, c.dy + dy + r * 0.28)
            ..lineTo(c.dx, c.dy + dy - r * 0.32)
            ..lineTo(c.dx + r * 0.85, c.dy + dy + r * 0.28);
          canvas.drawPath(p, stroke);
        }
        break;
      case 6: // Lattice — 2×2 architectural rounded nodes
        final d = r * 0.52;
        final s = r * 0.72;
        for (int gx = -1; gx <= 1; gx += 2) {
          for (int gy = -1; gy <= 1; gy += 2) {
            final rect = RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset(c.dx + gx * d, c.dy + gy * d), width: s, height: s),
              Radius.circular(r * 0.2),
            );
            canvas.drawRRect(rect, (gx == gy) ? solid : fill);
            canvas.drawRRect(rect, stroke);
          }
        }
        break;
      case 7: // Helix — twin diagonal arcs
        canvas.drawOval(Rect.fromCenter(center: c, width: r * 1.9, height: r * 0.92), stroke);
        canvas.save();
        canvas.translate(c.dx, c.dy);
        canvas.rotate(math.pi / 2);
        canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: r * 1.9, height: r * 0.92), stroke);
        canvas.restore();
        canvas.drawCircle(c, r * 0.26, solid);
        break;
      case 8: // Orbit — core + orbiting satellite
        canvas.drawCircle(c, r * 0.36, solid);
        canvas.drawCircle(c, r * 0.95, stroke);
        canvas.drawCircle(Offset(c.dx + r * 0.67, c.dy - r * 0.67), r * 0.22, solid);
        break;
      case 9: // Apex — minimal mountain triangle
      default:
        final tri = Path()
          ..moveTo(c.dx, c.dy - r * 1.0)
          ..lineTo(c.dx + r * 1.0, c.dy + r * 0.78)
          ..lineTo(c.dx - r * 1.0, c.dy + r * 0.78)
          ..close();
        canvas.drawPath(tri, fill);
        canvas.drawPath(tri, stroke);
        final inner = Path()
          ..moveTo(c.dx, c.dy - r * 0.22)
          ..lineTo(c.dx + r * 0.42, c.dy + r * 0.56)
          ..lineTo(c.dx - r * 0.42, c.dy + r * 0.56)
          ..close();
        canvas.drawPath(inner, solid);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _EmblemPainter oldDelegate) {
    return oldDelegate.variant != variant || oldDelegate.accent != accent;
  }
}
