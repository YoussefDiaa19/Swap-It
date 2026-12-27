import 'package:flutter/material.dart';
import '../../../core/theme/swap_colors.dart';

/// Section title row with "Recent Drops", subtitle tag, and Filters action pill.
class SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final int filterCount;
  final VoidCallback? onFiltersTap;
  final VoidCallback? onResetFilters;

  const SectionHeader({
    super.key,
    this.title = 'Recent Drops',
    this.subtitle = 'Explore',
    this.filterCount = 0,
    this.onFiltersTap,
    this.onResetFilters,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 18, bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: c.ink,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: c.subtle,
                ),
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                onTap: onFiltersTap,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: filterCount > 0 ? c.ink : c.fill,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: filterCount > 0 ? c.ink : c.border,
                      width: 0.8,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.filter_list_rounded,
                        size: 14,
                        color: filterCount > 0 ? c.onInk : c.inkSoft,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Filters ($filterCount)',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: filterCount > 0 ? c.onInk : c.inkSoft,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (filterCount > 0 && onResetFilters != null) ...[
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: onResetFilters,
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: c.fill,
                      shape: BoxShape.circle,
                      border: Border.all(color: c.border),
                    ),
                    child: Icon(
                      Icons.close_rounded,
                      size: 14,
                      color: c.ink,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
