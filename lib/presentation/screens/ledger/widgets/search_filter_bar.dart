import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../widgets/glass_card.dart';

class SearchFilterBar extends StatelessWidget {
  final ValueChanged<String> onChanged;

  const SearchFilterBar({
    super.key,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        borderRadius: 18,
        child: TextField(
          onChanged: onChanged,
          textAlignVertical: TextAlignVertical.center,
          cursorColor: AppColors.textPrimary.withOpacity(0.85),
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            letterSpacing: -0.1,
          ),
          decoration: const InputDecoration(
            icon: Icon(
              Icons.search_rounded,
              color: AppColors.textSecondary,
              size: 19,
            ),
            hintText: 'Search transactions, payees, tags...',
            hintStyle: TextStyle(
              color: AppColors.textMuted,
              fontSize: 13.5,
              fontWeight: FontWeight.w400,
            ),
            border: InputBorder.none,
            isDense: true,
            contentPadding: EdgeInsets.symmetric(vertical: 11),
          ),
        ),
      ),
    );
  }
}
