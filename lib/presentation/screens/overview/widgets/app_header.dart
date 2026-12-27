import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/vault_haptics.dart';
import '../../../widgets/ledgr_avatar.dart';

/// Clean top title bar matching the Obsidian Liquid Glass design language:
/// Left: staggered 3-line menu button (opens left drawer) + LEDGR wordmark PNG.
/// Right: Fixed circular avatar button (live-synced to user's selected avatar).
class AppHeader extends StatelessWidget {
  final VoidCallback? onMenuPressed;
  final VoidCallback? onAvatarPressed;
  final int? avatarIndex;
  final bool showPrivacyToggle;
  final bool isPrivacyMode;
  final VoidCallback? onPrivacyToggle;

  /// Reactive default synced from VaultState so every screen header stays
  /// updated instantly even when no explicit [avatarIndex] is passed.
  static final ValueNotifier<int> globalAvatarIndex = ValueNotifier<int>(0);

  const AppHeader({
    super.key,
    this.onMenuPressed,
    this.onAvatarPressed,
    this.avatarIndex,
    this.showPrivacyToggle = false,
    this.isPrivacyMode = false,
    this.onPrivacyToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Row(
        children: [
          // 1. Left 3-line menu button (frosted obsidian / warm vellum circle)
          Material(
            color: AppColors.pillFill,
            shape: CircleBorder(
              side: BorderSide(
                color: AppColors.glassBorderLight,
                width: 1.0,
              ),
            ),
            child: InkWell(
              onTap: () {
                VaultHaptics.light();
                onMenuPressed?.call();
              },
              customBorder: const CircleBorder(),
              child: SizedBox(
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

          // 2. Ledgr transparent wordmark (auto-swaps Dark vs Light Paper mode)
          Image.asset(
            AppColors.isLight
                ? 'assets/images/ledgr_wordmark_light_mode.png'
                : 'assets/images/ledgr_wordmark_dark_mode.png',
            height: 21,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
            semanticLabel: 'Ledgr',
          ),

          const Spacer(),

          // Optional Overview-only privacy eye toggle (matching 40dp frosted circle)
          if (showPrivacyToggle) ...[
            Material(
              color: isPrivacyMode
                  ? AppColors.ink(AppColors.isLight ? 0.11 : 0.14)
                  : AppColors.pillFill,
              shape: CircleBorder(
                side: BorderSide(
                  color: isPrivacyMode
                      ? AppColors.ink(0.32)
                      : AppColors.glassBorderLight,
                  width: 1.0,
                ),
              ),
              child: InkWell(
                onTap: () {
                  VaultHaptics.medium();
                  onPrivacyToggle?.call();
                },
                customBorder: const CircleBorder(),
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: Center(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      transitionBuilder: (child, anim) =>
                          ScaleTransition(scale: anim, child: child),
                      child: Icon(
                        isPrivacyMode
                            ? Icons.visibility_off_rounded
                            : Icons.visibility_rounded,
                        key: ValueKey<bool>(isPrivacyMode),
                        size: 19,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
          ],

          // 3. Right avatar slot (permanent; holds 10 selectable cute 2D avatars)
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
