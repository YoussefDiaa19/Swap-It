import 'package:flutter/material.dart';
import '../../../core/theme/swap_colors.dart';

/// Clean rounded search bar with search icon, active filter indicator dot,
/// quick reset X badge, and filter sheet trigger.
class SearchFilterBar extends StatelessWidget {
  final ValueChanged<String>? onChanged;
  final VoidCallback? onFilterTap;
  final bool hasActiveFilters;
  final VoidCallback? onResetFilters;

  const SearchFilterBar({
    super.key,
    this.onChanged,
    this.onFilterTap,
    this.hasActiveFilters = false,
    this.onResetFilters,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: c.fill,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: c.border, width: 0.8),
        ),
        child: Row(
          children: [
            Icon(
              Icons.search_rounded,
              color: c.subtle,
              size: 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                onChanged: onChanged,
                style: TextStyle(fontSize: 14, color: c.ink),
                decoration: InputDecoration(
                  hintText: 'Search items to swap...',
                  hintStyle: TextStyle(
                    color: c.subtle,
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                  ),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
            // Quick-reset X button shown only when at least 1 filter is active.
            if (hasActiveFilters && onResetFilters != null)
              GestureDetector(
                onTap: onResetFilters,
                child: Tooltip(
                  message: 'Reset filters',
                  child: Container(
                    margin: const EdgeInsets.only(right: 4),
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: c.ink,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.close_rounded,
                      size: 13,
                      color: c.onInk,
                    ),
                  ),
                ),
              ),
            // Filter sliders button with a red badge dot when filters are applied.
            GestureDetector(
              onTap: onFilterTap,
              child: Padding(
                padding: const EdgeInsets.all(4.0),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(
                      Icons.tune_rounded,
                      color: hasActiveFilters ? c.ink : c.muted,
                      size: 20,
                    ),
                    if (hasActiveFilters)
                      Positioned(
                        top: -2,
                        right: -2,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: c.danger,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
