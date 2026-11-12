import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

class CategoryPicker extends StatelessWidget {
  final String selectedCategory;
  final ValueChanged<String> onSelected;

  const CategoryPicker({
    super.key,
    required this.selectedCategory,
    required this.onSelected,
  });

  static const List<String> categories = [
    'Dining',
    'Groceries',
    'Housing',
    'Tech',
    'Salary',
    'Entertainment',
    'General',
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final cat = categories[index];
          final isSelected = selectedCategory == cat;
          return GestureDetector(
            onTap: () => onSelected(cat),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.cyan.withOpacity(0.2)
                    : Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected
                      ? AppColors.cyan.withOpacity(0.6)
                      : Colors.white.withOpacity(0.08),
                  width: 1,
                ),
              ),
              child: Text(
                cat,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? AppColors.cyan : AppColors.textSecondary,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
