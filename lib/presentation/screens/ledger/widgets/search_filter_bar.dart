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
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        borderRadius: 18,
        child: TextField(
          onChanged: onChanged,
          style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
          decoration: const InputDecoration(
            icon: Icon(Icons.search_rounded, color: AppColors.textMuted, size: 20),
            hintText: 'Search transactions, payees, tags...',
            hintStyle: TextStyle(color: AppColors.textMuted, fontSize: 14),
            border: InputBorder.none,
            isDense: true,
          ),
        ),
      ),
    );
  }
}
