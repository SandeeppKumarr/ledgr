import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

class QuickActionsRow extends StatelessWidget {
  final VoidCallback onLogEntry;
  final VoidCallback onTransfer;
  final VoidCallback onBudgets;
  final VoidCallback onAnalytics;

  const QuickActionsRow({
    super.key,
    required this.onLogEntry,
    required this.onTransfer,
    required this.onBudgets,
    required this.onAnalytics,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildQuickAction(
            icon: Icons.add_rounded,
            label: 'Log Entry',
            color: AppColors.cyan,
            onTap: onLogEntry,
          ),
          _buildQuickAction(
            icon: Icons.swap_horiz_rounded,
            label: 'Transfer',
            color: AppColors.purple,
            onTap: onTransfer,
          ),
          _buildQuickAction(
            icon: Icons.donut_large_rounded,
            label: 'Budgets',
            color: AppColors.amber,
            onTap: onBudgets,
          ),
          _buildQuickAction(
            icon: Icons.insights_rounded,
            label: 'Analytics',
            color: AppColors.emerald,
            onTap: onAnalytics,
          ),
        ],
      ),
    );
  }

  Widget _buildQuickAction({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: color.withOpacity(0.3),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.15),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(
              icon,
              color: color,
              size: 24,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
