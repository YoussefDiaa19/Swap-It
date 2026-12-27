import 'package:flutter/material.dart';
import '../../core/state/listings_provider.dart';
import '../../core/state/provider_ext.dart';
import '../../core/theme/swap_colors.dart';
import '../create_listing/create_listing_page.dart';
import '../home/item_details_page.dart';
import '../home/models/swap_item.dart';
import '../home/widgets/item_card.dart';
import 'favorites_controller.dart';
import 'widgets/favorites_empty_state.dart';

/// Favorites and bookmarked items screen synced with [ListingsProvider].
class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  final FavoritesController _fallbackController = FavoritesController();

  @override
  void dispose() {
    _fallbackController.dispose();
    super.dispose();
  }

  void _openDetails(SwapItem item) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ItemDetailsPage(item: item)),
    );
  }

  void _openCreateListing() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CreateListingPage()),
    );
  }

  void _removeFavorite(SwapItem item, ListingsProvider? listings) {
    final messenger = ScaffoldMessenger.of(context);
    if (listings != null) {
      listings.setFavorite(item.id, false);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Removed ${item.shortTitle} from favorites'),
            duration: const Duration(seconds: 3),
            action: SnackBarAction(
              label: 'UNDO',
              onPressed: () => listings.setFavorite(item.id, true),
            ),
          ),
        );
      return;
    }

    final index = _fallbackController.remove(item.id);
    if (index == -1) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Removed ${item.shortTitle} from favorites'),
          duration: const Duration(seconds: 3),
          action: SnackBarAction(
            label: 'UNDO',
            onPressed: () => _fallbackController.restore(item, index),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    final listings = maybeWatch<ListingsProvider>(context);

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        title: const Text('Favorites'),
        actions: [
          IconButton(
            tooltip: 'List an Item',
            icon: const Icon(Icons.add_circle_outline_rounded),
            onPressed: _openCreateListing,
          ),
        ],
      ),
      body: listings != null
          ? _buildBody(listings.favoriteItems, listings)
          : ListenableBuilder(
              listenable: _fallbackController,
              builder: (context, _) =>
                  _buildBody(_fallbackController.items, null),
            ),
    );
  }

  Widget _buildBody(List<SwapItem> items, ListingsProvider? listings) {
    if (items.isEmpty) {
      return FavoritesEmptyState(onListItemTap: _openCreateListing);
    }
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      physics: const BouncingScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.64,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return ItemCard(
          item: item,
          onTap: () => _openDetails(item),
          onFavoriteTap: () => _removeFavorite(item, listings),
        );
      },
    );
  }
}
