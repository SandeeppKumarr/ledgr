import 'package:flutter/material.dart';
import '../../../../state/vault_state.dart';

/// Fixed row of 4 circular Obsidian Liquid Glass action buttons (68×68 true circles).
/// Matches the exact resting frosted-glass look of the original buttons WITHOUT
/// live scroll-morphing, pill-shrinking, or expensive backdrop refraction physics.
class QuickActionsRow extends StatelessWidget {
  final VaultState vaultState;
  final VoidCallback onScanner;
  final VoidCallback onSearch;
  final VoidCallback onPrivacy;
  final VoidCallback onExport;

  const QuickActionsRow({
    super.key,
    required this.vaultState,
    required this.onScanner,
    required this.onSearch,
    required this.onPrivacy,
    required this.onExport,
  });

  @override
  Widget build(BuildContext context) {
    final isPrivacy = vaultState.isPrivacyMode;

    return RepaintBoundary(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _StaticCircleGlassButton(
              icon: Icons.qr_code_scanner_rounded,
              label: 'Scanner',
              onTap: onScanner,
            ),
            _StaticCircleGlassButton(
              icon: Icons.search_rounded,
              label: 'Search',
              onTap: onSearch,
            ),
            _StaticCircleGlassButton(
              icon: isPrivacy
                  ? Icons.visibility_off_rounded
                  : Icons.visibility_rounded,
              label: isPrivacy ? 'Hidden' : 'Privacy',
              isActive: isPrivacy,
              onTap: onPrivacy,
            ),
            _StaticCircleGlassButton(
              icon: Icons.ios_share_rounded,
              label: 'Export',
              onTap: onExport,
            ),
          ],
        ),
      ),
    );
  }
}

/// Static frosted obsidian glass circle matching the exact paused look of the
/// original liquid glass droplet: crisp specular rim, subtle diagonal sheen,
/// soft active glow — zero shader/refraction/physics simulation cost.
class _StaticCircleGlassButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isActive;

  const _StaticCircleGlassButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isActive = false,
  });

  @override
  State<_StaticCircleGlassButton> createState() =>
      _StaticCircleGlassButtonState();
}

class _StaticCircleGlassButtonState extends State<_StaticCircleGlassButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.isActive;
    final iconColor = active ? Colors.white : Colors.white.withOpacity(0.92);
    final labelColor = active ? Colors.white : Colors.white.withOpacity(0.90);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 95),
        curve: Curves.easeOutCubic,
        child: Container(
          width: 68.0,
          height: 68.0,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: active
                  ? [
                      Colors.white.withOpacity(0.22),
                      Colors.white.withOpacity(0.08),
                      const Color(0xFF141822).withOpacity(0.90),
                    ]
                  : [
                      Colors.white.withOpacity(0.13),
                      Colors.white.withOpacity(0.045),
                      const Color(0xFF10131C).withOpacity(0.88),
                    ],
              stops: const [0.0, 0.45, 1.0],
            ),
            border: Border.all(
              color: active
                  ? Colors.white.withOpacity(0.55)
                  : Colors.white.withOpacity(0.18),
              width: active ? 1.2 : 0.95,
            ),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: Colors.white.withOpacity(0.18),
                      blurRadius: 12.0,
                      spreadRadius: 0.5,
                    ),
                  ]
                : [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.28),
                      blurRadius: 10.0,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: Stack(
            children: [
              // Subtle paused top-arc specular reflection matching liquid glass look
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        center: const Alignment(-0.45, -0.65),
                        radius: 0.85,
                        colors: [
                          Colors.white.withOpacity(active ? 0.16 : 0.10),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              // Icon centered at exact original resting y=24
              Positioned(
                left: 0,
                right: 0,
                top: 12.0,
                height: 24.0,
                child: Center(
                  child: Icon(
                    widget.icon,
                    size: 24.0,
                    color: iconColor,
                  ),
                ),
              ),
              // Label centered at exact original resting y=47.5
              Positioned(
                left: 4.0,
                right: 4.0,
                top: 40.5,
                height: 14.0,
                child: Center(
                  child: Text(
                    widget.label,
                    style: TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 10.5,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                      letterSpacing: -0.2,
                      color: labelColor,
                      height: 1.0,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
