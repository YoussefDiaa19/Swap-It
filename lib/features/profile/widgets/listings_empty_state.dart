import 'package:flutter/material.dart';
import '../../../core/theme/swap_colors.dart';
import '../models/my_listing.dart';

/// Shown when the selected "My Listings" tab has no items.
class ListingsEmptyState extends StatelessWidget {
  final ListingStatus status;
  final VoidCallback onCreateListing;

  const ListingsEmptyState({
    super.key,
    required this.status,
    required this.onCreateListing,
  });

  @override
  Widget build(BuildContext context) {
    final (IconData icon, String title, String body) = switch (status) {
      ListingStatus.active => (
          Icons.inventory_2_outlined,
          'No active listings',
          'List something you no longer use and start getting swap offers.',
        ),
      ListingStatus.inTrade => (
          Icons.lock_clock_outlined,
          'Your vault is empty',
          'Items appear here while a swap is in escrow.',
        ),
      ListingStatus.swapped => (
          Icons.history_rounded,
          'No trades yet',
          'Completed swaps will show up here.',
        ),
    };

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      decoration: BoxDecoration(
        color: SwapColors.fill,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Icon(icon, size: 36, color: SwapColors.subtle),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: SwapColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            body,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: SwapColors.muted),
          ),
          if (status == ListingStatus.active) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onCreateListing,
              style: OutlinedButton.styleFrom(
                foregroundColor: SwapColors.ink,
                side: const BorderSide(color: SwapColors.ink),
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('List an item'),
            ),
          ],
        ],
      ),
    );
  }
}
