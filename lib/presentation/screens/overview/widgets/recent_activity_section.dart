import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../domain/models/models.dart';
import '../../../widgets/glass_card.dart';
import '../../../widgets/morphing_privacy_amount.dart';

class RecentActivitySection extends StatefulWidget {
  final List<Transaction> transactions;
  final List<Account> accounts;
  final VoidCallback onViewAll;
  final Function(Transaction)? onEditTransaction;
  final Function(Transaction)? onDeleteTransaction;

  const RecentActivitySection({
    super.key,
    required this.transactions,
    this.accounts = const [],
    required this.onViewAll,
    this.onEditTransaction,
    this.onDeleteTransaction,
  });

  @override
  State<RecentActivitySection> createState() => _RecentActivitySectionState();
}

class _RecentActivitySectionState extends State<RecentActivitySection> {
  // Keeps track of the currently swiped-open transaction ID so only one is open at a time
  final ValueNotifier<String?> _openTileIdNotifier = ValueNotifier<String?>(null);

  @override
  void dispose() {
    _openTileIdNotifier.dispose();
    super.dispose();
  }

  Account? _findAccount(String accountId) {
    try {
      return widget.accounts.firstWhere((a) => a.id == accountId);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayItems = widget.transactions.take(4).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'RECENT ACTIVITY',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                  color: AppColors.textSecondary,
                ),
              ),
              GestureDetector(
                onTap: widget.onViewAll,
                child: const Text(
                  'View All',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.cyan,
                  ),
                ),
              ),
            ],
          ),
        ),
        // Exactly 16px from RECENT ACTIVITY header to Transaction Card top
        const SizedBox(height: 16),
        if (widget.transactions.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Center(
              child: Text(
                'No transactions logged yet',
                style: TextStyle(color: AppColors.textMuted, fontSize: 13),
              ),
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: GlassCard(
              borderRadius: 24,
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Column(
                children: [
                  for (int i = 0; i < displayItems.length; i++) ...[
                    SwipeableTransactionTile(
                      key: ValueKey(displayItems[i].id),
                      transaction: displayItems[i],
                      account: _findAccount(displayItems[i].accountId),
                      openTileIdNotifier: _openTileIdNotifier,
                      onEdit: () => widget.onEditTransaction?.call(displayItems[i]),
                      onDelete: () => widget.onDeleteTransaction?.call(displayItems[i]),
                    ),
                    if (i < displayItems.length - 1)
                      Divider(
                        height: 1,
                        thickness: 0.6,
                        color: Colors.white.withOpacity(0.06),
                        indent: 70,
                        endIndent: 16,
                      ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// A smooth swipe-to-reveal transaction row revealing circular Edit and Delete action buttons
class SwipeableTransactionTile extends StatefulWidget {
  final Transaction transaction;
  final Account? account;
  final ValueNotifier<String?> openTileIdNotifier;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const SwipeableTransactionTile({
    super.key,
    required this.transaction,
    this.account,
    required this.openTileIdNotifier,
    this.onEdit,
    this.onDelete,
  });

  @override
  State<SwipeableTransactionTile> createState() => _SwipeableTransactionTileState();
}

class _SwipeableTransactionTileState extends State<SwipeableTransactionTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  double _dragExtent = 0.0;
  static const double _revealDistance = 104.0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );

    widget.openTileIdNotifier.addListener(_onOpenTileChanged);
  }

  @override
  void dispose() {
    widget.openTileIdNotifier.removeListener(_onOpenTileChanged);
    _controller.dispose();
    super.dispose();
  }

  void _onOpenTileChanged() {
    if (widget.openTileIdNotifier.value != widget.transaction.id && _controller.value > 0.0) {
      _close();
    }
  }

  void _onHorizontalDragStart(DragStartDetails details) {
    widget.openTileIdNotifier.value = widget.transaction.id;
  }

  void _onHorizontalDragUpdate(DragUpdateDetails details) {
    setState(() {
      _dragExtent += details.primaryDelta ?? 0.0;
      // Allow swiping left with rubber band past threshold, forbid swiping right
      if (_dragExtent > 0.0) {
        _dragExtent = 0.0;
      } else if (_dragExtent < -(_revealDistance + 24.0)) {
        _dragExtent = -(_revealDistance + 24.0);
      }
      _controller.value = (-_dragExtent / _revealDistance).clamp(0.0, 1.0);
    });
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0.0;
    if (velocity < -300 || _dragExtent < -40.0) {
      // Snap open
      HapticFeedback.lightImpact();
      _controller.animateTo(1.0, curve: Curves.easeOutCubic);
      _dragExtent = -_revealDistance;
      widget.openTileIdNotifier.value = widget.transaction.id;
    } else {
      // Snap close
      _close();
    }
  }

  void _close() {
    if (mounted) {
      _controller.animateTo(0.0, curve: Curves.easeOutCubic);
      setState(() {
        _dragExtent = 0.0;
      });
    }
  }

  String _formatDate(int timestampMs) {
    if (timestampMs <= 0) return 'Recent';
    final date = DateTime.fromMillisecondsSinceEpoch(timestampMs);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final txDate = DateTime(date.year, date.month, date.day);

    final diffDays = today.difference(txDate).inDays;

    final hour = date.hour == 0 ? 12 : (date.hour > 12 ? date.hour - 12 : date.hour);
    final minute = date.minute.toString().padLeft(2, '0');
    final ampm = date.hour >= 12 ? 'PM' : 'AM';
    final timeStr = '$hour:$minute $ampm';

    if (diffDays == 0) {
      return 'Today, $timeStr';
    } else if (diffDays == 1) {
      return 'Yesterday';
    } else if (diffDays < 7 && diffDays > 0) {
      const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      return weekdays[date.weekday - 1];
    } else {
      const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${months[date.month - 1]} ${date.day}';
    }
  }

  Widget _buildCategoryIcon(String category, String txType) {
    IconData icon;
    Color iconColor;
    Color bgColor;

    final cat = category.toLowerCase();
    if (txType == 'INCOME' || cat.contains('income') || cat.contains('salary') || cat.contains('client')) {
      icon = Icons.payments_rounded;
      iconColor = const Color(0xFF10B981);
      bgColor = const Color(0x2810B981);
    } else if (cat.contains('dining') || cat.contains('coffee') || cat.contains('food') || cat.contains('restaurant')) {
      icon = Icons.coffee_rounded;
      iconColor = const Color(0xFFC084FC);
      bgColor = const Color(0x28A855F7);
    } else if (cat.contains('hardware') || cat.contains('tech') || cat.contains('apple') || cat.contains('device')) {
      icon = Icons.devices_rounded;
      iconColor = const Color(0xFFE2E8F0);
      bgColor = const Color(0xFF232A36);
    } else if (cat.contains('groceries') || cat.contains('market')) {
      icon = Icons.shopping_basket_rounded;
      iconColor = const Color(0xFF38BDF8);
      bgColor = const Color(0x2838BDF8);
    } else if (cat.contains('travel') || cat.contains('uber') || cat.contains('transport')) {
      icon = Icons.directions_car_rounded;
      iconColor = const Color(0xFFFB923C);
      bgColor = const Color(0x28FB923C);
    } else if (cat.contains('housing') || cat.contains('rent')) {
      icon = Icons.home_rounded;
      iconColor = const Color(0xFF818CF8);
      bgColor = const Color(0x28818CF8);
    } else if (cat.contains('shopping')) {
      icon = Icons.shopping_bag_rounded;
      iconColor = const Color(0xFFF472B6);
      bgColor = const Color(0x28F472B6);
    } else {
      icon = Icons.receipt_long_rounded;
      iconColor = const Color(0xFF94A3B8);
      bgColor = const Color(0xFF1E2530);
    }

    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: bgColor,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: iconColor, size: 21),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tx = widget.transaction;
    final isIncome = tx.txType == 'INCOME';
    final accountName = widget.account?.name ?? 'Account';
    final categoryDisplay = tx.category.isNotEmpty ? tx.category : 'General';
    final subtitleText = '$accountName  •  $categoryDisplay';
    final amountColor = isIncome ? const Color(0xFF10B981) : AppColors.textPrimary;
    final dateText = _formatDate(tx.timestampMs);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final progress = _controller.value;
        final currentOffset = -progress * _revealDistance;

        return ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            children: [
              // 1. Background Action Buttons (Revealed on slide)
              Positioned.fill(
                child: Container(
                  color: const Color(0xFF0F121A), // Seamless dark obsidian background
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 12),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Edit Button (Circular slate container with sky-blue pencil icon)
                      Transform.scale(
                        scale: (0.45 + (0.55 * progress)).clamp(0.0, 1.0),
                        child: Opacity(
                          opacity: progress.clamp(0.0, 1.0),
                          child: GestureDetector(
                            onTap: () {
                              _close();
                              HapticFeedback.lightImpact();
                              widget.onEdit?.call();
                            },
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: const Color(0xFF232836),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.12),
                                  width: 1.0,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.35),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.mode_edit_outline_rounded,
                                size: 18,
                                color: Color(0xFF60A5FA),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Delete Button (Circular crimson red container with white trashcan icon)
                      Transform.scale(
                        scale: (0.45 + (0.55 * progress)).clamp(0.0, 1.0),
                        child: Opacity(
                          opacity: progress.clamp(0.0, 1.0),
                          child: GestureDetector(
                            onTap: () {
                              _close();
                              HapticFeedback.mediumImpact();
                              widget.onDelete?.call();
                            },
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: const Color(0xFFB91C1C),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xFFEF4444).withOpacity(0.40),
                                  width: 1.0,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0x66B91C1C),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.delete_outline_rounded,
                                size: 19,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // 2. Foreground Sliding Transaction Row
              Transform.translate(
                offset: Offset(currentOffset, 0),
                child: GestureDetector(
                  onHorizontalDragStart: _onHorizontalDragStart,
                  onHorizontalDragUpdate: _onHorizontalDragUpdate,
                  onHorizontalDragEnd: _onHorizontalDragEnd,
                  onTap: progress > 0.05 ? _close : null,
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF131620), // Matches GlassCard internal dark fill
                      borderRadius: BorderRadius.circular(16),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    child: Row(
                      children: [
                        _buildCategoryIcon(tx.category, tx.txType),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                tx.payee,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                  letterSpacing: -0.3,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 3),
                              Text(
                                subtitleText,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w400,
                                  color: AppColors.textMuted,
                                  letterSpacing: -0.1,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            MorphingPrivacyAmount(
                              cents: tx.amountCents,
                              prefix: isIncome ? '+\$' : '-\$',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: amountColor,
                                letterSpacing: -0.3,
                              ),
                              dotSize: 7.5,
                              dotSpacing: 3.0,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              dateText,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w400,
                                color: AppColors.textMuted,
                                letterSpacing: -0.1,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
