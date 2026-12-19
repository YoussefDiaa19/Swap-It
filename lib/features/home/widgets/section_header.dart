import 'package:flutter/material.dart';

/// Section title row with "Recent Drops", "Verified" subtitle/tag,
/// and "Filters (2)" action button.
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
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 18, bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Section Title + Verified subtitle
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF111827),
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF9CA3AF),
                ),
              ),
            ],
          ),

          // Filters pill button (with active styling + quick X reset when filtered)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                onTap: onFiltersTap,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: filterCount > 0
                        ? const Color(0xFF111827)
                        : const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(16),
                    border:
                        Border.all(color: const Color(0xFFE5E7EB), width: 0.8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.filter_list_rounded,
                        size: 14,
                        color: filterCount > 0
                            ? Colors.white
                            : const Color(0xFF374151),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Filters ($filterCount)',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: filterCount > 0
                              ? Colors.white
                              : const Color(0xFF374151),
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
                      color: const Color(0xFFF3F4F6),
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      size: 14,
                      color: Color(0xFF111827),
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
