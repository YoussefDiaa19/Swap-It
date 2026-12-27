import 'package:flutter/material.dart';
import '../../../core/theme/swap_colors.dart';

/// Horizontal category selector pills (All, Electronics, Fashion, Books, Home).
class CategorySelector extends StatelessWidget {
  final List<String> categories;
  final String selectedCategory;
  final ValueChanged<String> onCategorySelected;

  const CategorySelector({
    super.key,
    this.categories = const [
      'All',
      'Electronics',
      'Fashion',
      'Books',
      'Home',
    ],
    required this.selectedCategory,
    required this.onCategorySelected,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    return SizedBox(
      height: 38,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected =
              category.toLowerCase() == selectedCategory.toLowerCase();

          return GestureDetector(
            onTap: () => onCategorySelected(category),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? c.ink : c.fill,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected ? c.ink : c.border,
                  width: 0.8,
                ),
              ),
              child: Center(
                child: Text(
                  category,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: isSelected ? c.onInk : c.inkSoft,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
