import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../domain/models/models.dart';
import 'category_selector_bar.dart';

class TransactionReceiptSheet extends StatelessWidget {
  static final DateFormat _receiptIdDateFormat = DateFormat('yyMMddHHmm');
  static final DateFormat _displayDateTimeFormat =
      DateFormat('MMM d, yyyy, h:mm a');

  final Transaction transaction;
  final Account? account;
  final Account? toAccount;
  final int? sequenceNumber;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const TransactionReceiptSheet({
    super.key,
    required this.transaction,
    this.account,
    this.toAccount,
    this.sequenceNumber,
    required this.onEdit,
    required this.onDelete,
  });

  String _formatReceiptId(Transaction tx) {
    final dt = DateTime.fromMillisecondsSinceEpoch(tx.timestampMs);
    final datePart = _receiptIdDateFormat.format(dt);
    final seed =
        '${tx.payee}|${tx.accountId}|${tx.toAccountId ?? ''}|${tx.category}|${tx.amountCents}|${tx.timestampMs}';
    int hash = 0x811c9dc5;
    for (final code in seed.codeUnits) {
      hash ^= code;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    final hashHex =
        (hash & 0xFFFF).toRadixString(16).toUpperCase().padLeft(4, '0');
    return '#$datePart-${tx.amountCents}-$hashHex';
  }

  @override
  Widget build(BuildContext context) {
    final isIncome = transaction.txType == 'INCOME';
    final isTransfer = transaction.txType == 'TRANSFER';
    final isArchived = (account?.isArchived ?? false) ||
        (isTransfer && (toAccount?.isArchived ?? false));

    final String typeLabel =
        isTransfer ? 'Transfer' : (isIncome ? 'Income' : 'Expense');
    final Color typeColor = isTransfer
        ? const Color(0xFF93C5FD)
        : (isIncome ? AppColors.emerald : AppColors.coralText);

    final String amountText = isTransfer
        ? CurrencyFormatter.formatCents(transaction.amountCents)
        : CurrencyFormatter.formatCents(
            isIncome ? transaction.amountCents : -transaction.amountCents,
            showSign: isIncome,
          );

    final String titleText = isTransfer
        ? '${account?.name ?? 'Account'} → ${toAccount?.name ?? 'Account'}'
        : (transaction.payee.isNotEmpty
            ? transaction.payee
            : CategorySelectorBar.stripLeadingEmoji(transaction.category));

    final DateTime dt =
        DateTime.fromMillisecondsSinceEpoch(transaction.timestampMs);
    final String dateTimeStr = _displayDateTimeFormat.format(dt);

    final String categoryStr = isTransfer
        ? 'Transfer'
        : (transaction.category.isNotEmpty
            ? transaction.category
            : 'General');

    final String accountStr = isTransfer
        ? '${account?.name ?? 'Account'} to ${toAccount?.name ?? 'Account'}'
        : 'Paid from ${account?.name ?? 'Account'}';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
      child: Column(
        children: [
          // Top Drag Indicator
          Center(
            child: Container(
              width: 40,
              height: 4.5,
              margin: const EdgeInsets.only(top: 4, bottom: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.60),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),

          // Receipt Paper Container with subtle perforated bottom edge
          ClipPath(
            clipper: _ReceiptEdgeClipper(),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 22),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.06),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(18),
                ),

              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Type Status Chip
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3.5,
                    ),
                    decoration: BoxDecoration(
                      color: typeColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: typeColor.withValues(alpha: 0.45),
                        width: 0.8,
                      ),
                    ),
                    child: Text(
                      typeLabel.toUpperCase(),
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.9,
                        color: typeColor,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Large Amount
                  Text(
                    amountText,
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1.0,
                      color: isIncome
                          ? AppColors.emerald
                          : (isTransfer
                              ? AppColors.textPrimary
                              : Colors.white),
                      fontFamily: 'PlusJakartaSans',
                    ),
                  ),
                  const SizedBox(height: 4),

                  // Payee / Transfer Title
                  Text(
                    titleText,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.2,
                    ),
                  ),

                  const SizedBox(height: 14),
                  const _DashedDivider(),
                  const SizedBox(height: 12),

                  // Detail Rows
                  _buildDetailRow('DATE & TIME', dateTimeStr),
                  const SizedBox(height: 8),
                  _buildDetailRow('CATEGORY', categoryStr),
                  const SizedBox(height: 8),
                  _buildAccountRow(accountStr, isArchived),
                  if (transaction.notes.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _buildDetailRow('NOTE', transaction.notes),
                  ],

                  const SizedBox(height: 12),
                  const _DashedDivider(),
                  const SizedBox(height: 10),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        'TRANSACTION ID',
                        style: TextStyle(
                        fontSize: 11.0,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: Colors.white.withValues(alpha: 0.72),
                      ),
                      ),
                      Text(
                        '#${sequenceNumber ?? 1}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.4,
                          color: AppColors.textSecondary,
                          fontFamily: 'PlusJakartaSans',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 10),

          // Bottom Action Buttons (Exact match to DeleteConfirmSheet)
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    onEdit();
                  },
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.14),
                        width: 0.8,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      'Edit',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14.0,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'PlusJakartaSans',
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.mediumImpact();
                    onDelete();
                  },
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0x33EF4444),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0x80EF4444),
                        width: 1.0,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x35EF4444),
                          blurRadius: 12,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      'Delete',
                      style: TextStyle(
                        color: Color(0xFFFF6B6B),
                        fontSize: 14.0,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'PlusJakartaSans',
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          label,
          style: TextStyle(
                        fontSize: 11.0,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: Colors.white.withValues(alpha: 0.72),
                      ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAccountRow(String accountStr, bool isArchived) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          'ACCOUNT',
          style: TextStyle(
                        fontSize: 11.0,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: Colors.white.withValues(alpha: 0.72),
                      ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  accountStr,
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (isArchived) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1.5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.16),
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
        ),
      ],
    );
  }
}

class _DashedDivider extends StatelessWidget {
  const _DashedDivider();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 1,
      width: double.infinity,
      child: CustomPaint(painter: _DashedLinePainter()),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.16)
      ..strokeWidth = 1.0;
    const dashWidth = 5.0;
    const dashSpace = 4.0;
    double startX = 0;
    while (startX < size.width) {
      canvas.drawLine(
        Offset(startX, 0),
        Offset((startX + dashWidth).clamp(0, size.width), 0),
        paint,
      );
      startX += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ReceiptEdgeClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    const toothWidth = 10.0;
    const toothHeight = 5.0;
    if (size.width <= 0 || size.height <= toothHeight) {
      return Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height));
    }
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height - toothHeight);

    final count = math.max(1, (size.width / toothWidth).floor());
    final step = size.width / count;
    for (int i = count; i > 0; i--) {
      final xMid = (i - 0.5) * step;
      final xLeft = (i - 1) * step;
      path.lineTo(xMid, size.height);
      path.lineTo(xLeft, size.height - toothHeight);
    }

    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
