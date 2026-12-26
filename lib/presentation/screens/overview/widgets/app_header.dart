import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';

/// Clean top title bar matching the Obsidian Liquid Glass design language:
/// Left: 3-line menu button (opens left drawer) + typed-out LEDGR wordmark.
/// Right: Fixed circular avatar button (placeholder for the 10 custom avatars).
///
/// NOTE: Swap the [Text('LEDGR')] wordmark with the final Nano Banana 3
/// transparent PNG lockup under `assets/images/` once generated.
class AppHeader extends StatelessWidget {
  final VoidCallback? onMenuPressed;
  final VoidCallback? onAvatarPressed;

  const AppHeader({
    super.key,
    this.onMenuPressed,
    this.onAvatarPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Row(
        children: [
          // 1. Left 3-line menu button (frosted obsidian glass circle)
          Material(
            color: Colors.white.withOpacity(0.06),
            shape: CircleBorder(
              side: BorderSide(
                color: Colors.white.withOpacity(0.14),
                width: 1.0,
              ),
            ),
            child: InkWell(
              onTap: () {
                HapticFeedback.lightImpact();
                onMenuPressed?.call();
              },
              customBorder: const CircleBorder(),
              child: const SizedBox(
                width: 40,
                height: 40,
                child: Center(
                  child: _StaggeredMenuIcon(
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),

          // 2. Typed-out LEDGR wordmark (clean replacement slot for Nano Banana 3 logo)
          const Text(
            'LEDGR',
            style: TextStyle(
              fontFamily: 'PlusJakartaSans',
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: 3.4,
              color: AppColors.textPrimary,
              height: 1.0,
            ),
          ),

          const Spacer(),

          // 3. Right avatar slot (permanent; will hold 10 selectable generated avatars)
          Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            child: InkWell(
              onTap: () {
                HapticFeedback.lightImpact();
                onAvatarPressed?.call();
              },
              customBorder: const CircleBorder(),
              child: Container(
                width: 40,
                height: 40,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withOpacity(0.22),
                    width: 1.2,
                  ),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withOpacity(0.14),
                        const Color(0xFF1A2232),
                      ],
                    ),
                  ),
                  child: const Icon(
                    Icons.person_outline_rounded,
                    size: 19,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Crisp unequal-length 3-line menu glyph (top full, middle shorter, bottom full).
class _StaggeredMenuIcon extends StatelessWidget {
  final Color color;

  const _StaggeredMenuIcon({required this.color});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(18, 14),
      painter: _StaggeredMenuPainter(color),
    );
  }
}

class _StaggeredMenuPainter extends CustomPainter {
  final Color color;

  const _StaggeredMenuPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // Top line: full width
    canvas.drawLine(
      Offset(1, size.height * 0.14),
      Offset(size.width - 1, size.height * 0.14),
      paint,
    );
    // Middle line: shorter (matches the HTML preview proportions)
    canvas.drawLine(
      Offset(1, size.height * 0.50),
      Offset(size.width * 0.64, size.height * 0.50),
      paint,
    );
    // Bottom line: full width
    canvas.drawLine(
      Offset(1, size.height * 0.86),
      Offset(size.width - 1, size.height * 0.86),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _StaggeredMenuPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
