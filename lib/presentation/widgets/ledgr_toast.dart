import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// Compact, Dynamic-Island-inspired liquid glass status capsule centered cleanly
/// in the top header band (`top: safeTop + 6`). Never blocks content cards,
/// floating FABs, or the bottom navigation bar.
class LedgrToast {
  static OverlayEntry? _currentEntry;

  static void dismiss() {
    _currentEntry?.remove();
    _currentEntry = null;
  }

  static void show(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String title,
    String? subtitle, // kept for call-site compatibility, shown only concisely if no action
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = const Duration(seconds: 3),
  }) {
    dismiss();
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _LedgrCapsuleToast(
        icon: icon,
        iconColor: iconColor,
        title: title,
        actionLabel: actionLabel,
        onAction: () {
          dismiss();
          onAction?.call();
        },
        duration: duration,
        onDismissed: () {
          if (_currentEntry == entry) {
            entry.remove();
            _currentEntry = null;
          }
        },
      ),
    );

    _currentEntry = entry;
    overlay.insert(entry);
  }
}

class _LedgrCapsuleToast extends StatefulWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Duration duration;
  final VoidCallback onDismissed;

  const _LedgrCapsuleToast({
    required this.icon,
    required this.iconColor,
    required this.title,
    this.actionLabel,
    this.onAction,
    required this.duration,
    required this.onDismissed,
  });

  @override
  State<_LedgrCapsuleToast> createState() => _LedgrCapsuleToastState();
}

class _LedgrCapsuleToastState extends State<_LedgrCapsuleToast>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  Timer? _timer;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
      reverseDuration: const Duration(milliseconds: 180),
    )..forward();
    _timer = Timer(widget.duration, _close);
  }

  void _close() {
    if (_closing || !mounted) return;
    _closing = true;
    _timer?.cancel();
    _ctrl.reverse().then((_) {
      if (mounted) widget.onDismissed();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topSafe = MediaQuery.of(context).padding.top;
    final adapted = AppColors.adaptAccent(widget.iconColor);

    return Positioned(
      left: 24,
      right: 24,
      top: topSafe + 8,
      child: Align(
        alignment: Alignment.topCenter,
        child: Material(
          color: Colors.transparent,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.90, end: 1.0).animate(
              CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack),
            ),
            child: FadeTransition(
              opacity: CurvedAnimation(parent: _ctrl, curve: Curves.easeOut),
              child: GestureDetector(
                onTap: _close,
                onVerticalDragEnd: (d) {
                  if ((d.primaryVelocity ?? 0) < -80) _close();
                },
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(100),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: AppColors.isLight ? 0.10 : 0.45,
                        ),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(100),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                      child: Container(
                        height: 36,
                        padding: EdgeInsets.fromLTRB(
                          11,
                          0,
                          widget.actionLabel != null ? 5 : 13,
                          0,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.isLight
                              ? const Color(0xE6FFFFFF)
                              : const Color(0xE0141822),
                          borderRadius: BorderRadius.circular(100),
                          border: Border.all(
                            color: AppColors.ink(AppColors.isLight ? 0.12 : 0.16),
                            width: 0.9,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(widget.icon, size: 15, color: adapted),
                            const SizedBox(width: 7),
                            Flexible(
                              child: Text(
                                widget.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: 'PlusJakartaSans',
                                  fontSize: 12.2,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -0.15,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            if (widget.actionLabel != null &&
                                widget.onAction != null) ...[
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: widget.onAction,
                                behavior: HitTestBehavior.opaque,
                                child: Container(
                                  height: 26,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: AppColors.ink(0.11),
                                    borderRadius: BorderRadius.circular(100),
                                  ),
                                  child: Text(
                                    widget.actionLabel!,
                                    style: TextStyle(
                                      fontFamily: 'PlusJakartaSans',
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.3,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
