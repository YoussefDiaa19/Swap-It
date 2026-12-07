import 'package:flutter/material.dart';
import '../../../core/theme/swap_colors.dart';
import '../models/my_listing.dart';

/// Pill-shaped tabs: [Active Listed 12] [Trading Vault 4] [Trade History 8]
class ListingTabBar extends StatelessWidget {
  final ListingStatus selected;
  final Map<ListingStatus, int> counts;
  final ValueChanged<ListingStatus> onChanged;

  const ListingTabBar({
    super.key,
    required this.selected,
    required this.counts,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final status in ListingStatus.values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _TabPill(
                label: status.tabLabel,
                count: counts[status] ?? 0,
                isSelected: status == selected,
                onTap: () => onChanged(status),
              ),
            ),
        ],
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  final String label;
  final int count;
  final bool isSelected;
  final VoidCallback onTap;

  const _TabPill({
    required this.label,
    required this.count,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: isSelected,
      button: true,
      child: Material(
        color: isSelected ? SwapColors.ink : SwapColors.fill,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.white : SwapColors.inkSoft,
                  ),
                ),
                const SizedBox(width: 6),
                isSelected
                    ? Container(
                        padding:
                            const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '$count',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: SwapColors.ink,
                          ),
                        ),
                      )
                    : Text(
                        '$count',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: SwapColors.muted,
                        ),
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
