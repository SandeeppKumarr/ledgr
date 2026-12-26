import '../../../../core/theme/app_colors.dart';
import 'package:flutter/material.dart';

class DeleteConfirmSheet extends StatelessWidget {
  final String title;
  final String message;
  final String confirmLabel;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  const DeleteConfirmSheet({
    super.key,
    required this.title,
    required this.message,
    this.confirmLabel = 'Delete',
    required this.onCancel,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Drag Indicator (Exact match to AddAccountSheet)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.only(top: 4, bottom: 6),
            child: Center(
              child: Container(
                width: 40,
                height: 4.5,
                decoration: BoxDecoration(
                  color: AppColors.ink(0.60),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),

          // Header: Title
          Text(
            title,
            style: TextStyle(
              fontSize: 18.0,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: AppColors.textPrimary,
              fontFamily: 'PlusJakartaSans',
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),

          // Message Description
          Text(
            message,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.40,
              fontWeight: FontWeight.w400,
              color: AppColors.ink(0.70),
              fontFamily: 'PlusJakartaSans',
            ),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          const Spacer(),

          // Two Action Buttons (Side by Side)
          Row(
            children: [
              // Cancel Button (Frosted obsidian glass droplet)
              Expanded(
                child: GestureDetector(
                  onTap: onCancel,
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.ink(0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.ink(0.14),
                        width: 0.8,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'Cancel',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14.0,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'PlusJakartaSans',
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Delete Button (Translucent crimson glass with glowing red text)
              Expanded(
                child: GestureDetector(
                  onTap: onConfirm,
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
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0x35EF4444),
                          blurRadius: 12,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      confirmLabel,
                      style: const TextStyle(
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
}
