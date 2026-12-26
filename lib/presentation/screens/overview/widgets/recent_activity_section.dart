import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/repositories/vault_repository.dart';
import '../../../../domain/models/models.dart';
import '../../transactions/widgets/category_selector_bar.dart';
import '../../../widgets/glass_card.dart';
import '../../../widgets/morphing_privacy_amount.dart';

class RecentActivitySection extends StatefulWidget {
  final List<Transaction> transactions;
  final List<Account> accounts;
  final Map<String, Account>? accountsById;
  final VoidCallback onViewAll;
  final Function(Transaction)? onTapTransaction;
  final Function(Transaction)? onEditTransaction;
  final Function(Transaction)? onDeleteTransaction;

  const RecentActivitySection({
    super.key,
    required this.transactions,
    this.accounts = const [],
    this.accountsById,
    required this.onViewAll,
    this.onTapTransaction,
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

  @override
  Widget build(BuildContext context) {
    final accountById = widget.accountsById ??
        <String, Account>{
          for (final a in widget.accounts) a.id: a,
        };
    final displayCount =
        widget.transactions.length < 5 ? widget.transactions.length : 5;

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
                    color: AppColors.textSecondary,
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
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Column(
                children: [
                  for (int i = 0; i < displayCount; i++) ...[
                    RepaintBoundary(
                      child: SwipeableTransactionTile(
                        key: ValueKey(widget.transactions[i].id),
                        transaction: widget.transactions[i],
                        account: accountById[widget.transactions[i].accountId],
                        toAccount: widget.transactions[i].toAccountId == null
                            ? null
                            : accountById[widget.transactions[i].toAccountId!],
                        openTileIdNotifier: _openTileIdNotifier,
                        onTap: widget.onTapTransaction != null
                            ? () => widget.onTapTransaction!(widget.transactions[i])
                            : null,
                        onEdit: () =>
                            widget.onEditTransaction?.call(widget.transactions[i]),
                        onDelete: () =>
                            widget.onDeleteTransaction?.call(widget.transactions[i]),
                      ),
                    ),
                    if (i < displayCount - 1)
                      Divider(
                        height: 1,
                        thickness: 0.6,
                        color: Colors.white.withOpacity(0.06),
                        indent: 58,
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
/// while preserving the 100% exact continuous unified GlassCard appearance at rest.
class SwipeableTransactionTile extends StatefulWidget {
  final Transaction transaction;
  final Account? account;
  final Account? toAccount;
  final ValueNotifier<String?> openTileIdNotifier;
  final VoidCallback? onTap;
  final VoidCallback? onIconTap;
  final bool isSelected;
  final bool isPrevSelected;
  final bool isNextSelected;
  final bool isSelectionMode;
  final bool respectPrivacyMode;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const SwipeableTransactionTile({
    super.key,
    required this.transaction,
    this.account,
    this.toAccount,
    required this.openTileIdNotifier,
    this.onTap,
    this.onIconTap,
    this.isSelected = false,
    this.isPrevSelected = false,
    this.isNextSelected = false,
    this.isSelectionMode = false,
    this.respectPrivacyMode = true,
    this.onEdit,
    this.onDelete,
  });

  @override
  State<SwipeableTransactionTile> createState() => SwipeableTransactionTileState();
}

class SwipeableTransactionTileState extends State<SwipeableTransactionTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  double _dragExtent = 0.0;
  static const double _revealDistance = 96.0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );

    widget.openTileIdNotifier.addListener(_onOpenTileChanged);
  }

  @override
  void didUpdateWidget(SwipeableTransactionTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isSelectionMode && !oldWidget.isSelectionMode && _controller.value > 0.0) {
      _close();
    }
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
      // Allow swiping left, forbid swiping right
      if (_dragExtent > 0.0) {
        _dragExtent = 0.0;
      } else if (_dragExtent < -(_revealDistance + 20.0)) {
        _dragExtent = -(_revealDistance + 20.0);
      }
      _controller.value = (-_dragExtent / _revealDistance).clamp(0.0, 1.0);
    });
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0.0;
    if (velocity < -250 || _dragExtent < -38.0) {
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
      return 'Yesterday, $timeStr';
    } else if (diffDays < 7 && diffDays > 0) {
      const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      return '${weekdays[date.weekday - 1]}, $timeStr';
    } else {
      const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${months[date.month - 1]} ${date.day}, $timeStr';
    }
  }

  Widget _buildCategoryIcon(String category, String txType) {
    final color = Color(VaultRepository.instance.getCategoryColorValue(category));
    final bgColor = color.withValues(alpha: 0.16);
    final hasEmoji = CategorySelectorBar.startsWithEmoji(category);

    final Widget normalIcon;
    if (hasEmoji) {
      final firstChar = CategorySelectorBar.extractLeadingEmoji(category);
      normalIcon = Container(
        key: const ValueKey('cat_emoji'),
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: bgColor,
          shape: BoxShape.circle,
          border: Border.all(color: color.withValues(alpha: 0.28), width: 0.8),
        ),
        alignment: Alignment.center,
        child: Text(firstChar, style: const TextStyle(fontSize: 20)),
      );
    } else {
      final icon = txType == 'TRANSFER'
          ? Icons.swap_horiz_rounded
          : CategorySelectorBar.getCategoryIcon(category);
      normalIcon = Container(
        key: const ValueKey('cat_icon'),
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: bgColor,
          shape: BoxShape.circle,
          border: Border.all(color: color.withValues(alpha: 0.28), width: 0.8),
        ),
        child: Icon(icon, color: color, size: 21),
      );
    }

    final Widget iconChild = AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
      child: widget.isSelected
          ? Container(
              key: const ValueKey('selected_check'),
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.cyan.withValues(alpha: 0.24),
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.cyan, width: 1.5),
              ),
              child: const Icon(
                Icons.check_rounded,
                color: AppColors.cyan,
                size: 22,
              ),
            )
          : normalIcon,
    );

    if (widget.onIconTap == null) return iconChild;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        widget.onIconTap!();
      },
      behavior: HitTestBehavior.opaque,
      child: iconChild,
    );
  }

  String _truncate15(String s) {
    final trimmed = s.trim();
    if (trimmed.length <= 15) return trimmed;
    return '${trimmed.substring(0, 15)}...';
  }

  String _truncate10(String s) {
    final trimmed = s.trim();
    if (trimmed.length <= 10) return trimmed;
    return '${trimmed.substring(0, 10)}...';
  }

  Widget _buildTransactionRow(Transaction tx, Account? account, Account? toAccount) {
    final isIncome = tx.txType == 'INCOME';
    final isTransfer = tx.txType == 'TRANSFER';
    final isArchived = (account?.isArchived ?? false) || (isTransfer && (toAccount?.isArchived ?? false));

    final String titleText;
    final String primarySub;
    final String? secondarySub;
    if (isTransfer) {
      final fromName = account?.name ?? 'Account';
      final toName = toAccount?.name ?? 'Account';
      titleText = '$fromName → $toName';
      primarySub = 'Transfer';
      secondarySub = null;
    } else {
      titleText = _truncate15(tx.payee);
      primarySub = _truncate10(account?.name ?? 'Account');
      final rawCat = tx.category.isNotEmpty
          ? CategorySelectorBar.stripLeadingEmoji(tx.category)
          : 'General';
      secondarySub = _truncate10(rawCat);
    }

    final amountColor = isTransfer
        ? AppColors.textSecondary
        : (isIncome ? const Color(0xFF10B981) : AppColors.textPrimary);
    final amountPrefix = isTransfer ? '\$' : (isIncome ? '+\$' : '-\$');
    final dateText = _formatDate(tx.timestampMs);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(
        color: widget.isSelected
            ? Colors.white.withValues(alpha: 0.06)
            : Colors.transparent,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(widget.isPrevSelected ? 0 : 14),
          bottom: Radius.circular(widget.isNextSelected ? 0 : 14),
        ),
      ),
      child: Row(
        children: [
          _buildCategoryIcon(tx.category, tx.txType),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        titleText,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.3,
                        ),
                        maxLines: isTransfer ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isArchived) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.07),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.14),
                            width: 0.6,
                          ),
                        ),
                        child: const Text(
                          'Archived',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  secondarySub != null ? '$primarySub  •  $secondarySub' : primarySub,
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
                isPrivate: widget.respectPrivacyMode ? null : false,
                prefix: amountPrefix,
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: amountColor,
                  letterSpacing: -0.3,
                ),
                dotSize: 6.0,
                dotSpacing: 2.2,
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
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final progress = _controller.value;
        final currentOffset = -progress * _revealDistance;

        return Stack(
          clipBehavior: Clip.none,
          children: [
            // 1. Foreground Sliding Transaction Row (100% transparent, identical to original visuals)
            Transform.translate(
              offset: Offset(currentOffset, 0),
              child: GestureDetector(
                onHorizontalDragStart:
                    widget.isSelectionMode ? null : _onHorizontalDragStart,
                onHorizontalDragUpdate:
                    widget.isSelectionMode ? null : _onHorizontalDragUpdate,
                onHorizontalDragEnd:
                    widget.isSelectionMode ? null : _onHorizontalDragEnd,
                onTap: progress > 0.05
                    ? _close
                    : (widget.isSelectionMode ? widget.onIconTap : widget.onTap),
                behavior: HitTestBehavior.opaque,
                child: _buildTransactionRow(widget.transaction, widget.account, widget.toAccount),
              ),
            ),

            // 2. Action Buttons placed ON TOP of foreground, pinned to the right
            if (progress > 0.001)
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                width: _revealDistance,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Opacity(
                    opacity: progress.clamp(0.0, 1.0),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Edit Button (Frosted obsidian glass droplet with crisp white icon)
                        Transform.scale(
                          scale: (0.50 + (0.50 * progress)).clamp(0.0, 1.0),
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              _close();
                              HapticFeedback.lightImpact();
                              widget.onEdit?.call();
                            },
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.08),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.16),
                                  width: 0.8,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.30),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.edit_rounded,
                                size: 16.5,
                                color: Colors.white.withOpacity(0.92),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),

                        // Delete Button (Frosted crimson obsidian glass droplet with coral icon)
                        Transform.scale(
                          scale: (0.50 + (0.50 * progress)).clamp(0.0, 1.0),
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              _close();
                              HapticFeedback.mediumImpact();
                              widget.onDelete?.call();
                            },
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: const Color(0x22EF4444),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0x55EF4444),
                                  width: 0.8,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0x30EF4444),
                                    blurRadius: 10,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.delete_rounded,
                                size: 17,
                                color: Color(0xFFF87171),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
