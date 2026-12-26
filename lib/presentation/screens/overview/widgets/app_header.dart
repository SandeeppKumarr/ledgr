import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/vault_haptics.dart';
import '../../../widgets/ledgr_avatar.dart';

/// Clean top title bar matching the Obsidian Liquid Glass design language:
/// Left: staggered 3-line menu button (opens left drawer) + typed-out LEDGR wordmark.
/// Right: Fixed circular avatar button (live-synced to user's selected emblem /
/// future Nano Banana 3 avatar).
///
/// NOTE: Swap the [Text('LEDGR')] wordmark with the final Nano Banana 3
/// transparent PNG lockup under `assets/images/` once generated.
class AppHeader extends StatelessWidget {
  final VoidCallback? onMenuPressed;
  final VoidCallback? onAvatarPressed;
  final int? avatarIndex;

  /// Reactive default synced from VaultState so every screen header stays
  /// updated instantly even when no explicit [avatarIndex] is passed.
  static final ValueNotifier<int> globalAvatarIndex = ValueNotifier<int>(0);

  const AppHeader({
    super.key,
    this.onMenuPressed,
    this.onAvatarPressed,
    this.avatarIndex,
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
                VaultHaptics.light();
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
                VaultHaptics.light();
                onAvatarPressed?.call();
              },
              customBorder: const CircleBorder(),
              child: avatarIndex != null
                  ? LedgrAvatar(index: avatarIndex!, size: 40)
                  : ValueListenableBuilder<int>(
                      valueListenable: globalAvatarIndex,
                      builder: (_, idx, __) => LedgrAvatar(index: idx, size: 40),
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
