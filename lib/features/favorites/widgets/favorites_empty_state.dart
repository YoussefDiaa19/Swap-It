import 'package:flutter/material.dart';
import '../../../core/theme/swap_colors.dart';

/// Shown when the user has not saved any items yet.
class FavoritesEmptyState extends StatelessWidget {
  final VoidCallback onListItemTap;

  const FavoritesEmptyState({
    super.key,
    required this.onListItemTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: c.fill,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.favorite_border_rounded,
                size: 40,
                color: c.subtle,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'No saved items yet',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: c.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tap the heart on any item to save it here for later.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: c.muted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onListItemTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: c.ink,
                foregroundColor: c.onInk,
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('List an Item'),
            ),
          ],
        ),
      ),
    );
  }
}
