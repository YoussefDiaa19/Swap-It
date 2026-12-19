import '../../home/models/mock_swap_items.dart';
import '../../home/models/swap_item.dart';

/// Where one of the user's items is in its lifecycle.
/// Each value is one tab on the profile screen.
enum ListingStatus {
  active('Active Listed', 'Active Listings'),
  inTrade('Trading Vault', 'Trading Vault'),
  swapped('Trade History', 'Trade History');

  final String tabLabel;
  final String sectionTitle;

  const ListingStatus(this.tabLabel, this.sectionTitle);
}

/// One of the current user's own items, wrapping the shared [SwapItem]
/// model with owner-only info (offers received, trade status).
class MyListing {
  final SwapItem item;
  final ListingStatus status;
  final String moderationStatus;
  final int offersCount;

  /// Who the item is being / was swapped with (vault + history tabs).
  final String? tradePartner;
  final DateTime addedAt;

  const MyListing({
    required this.item,
    required this.status,
    required this.addedAt,
    this.moderationStatus = 'approved',
    this.offersCount = 0,
    this.tradePartner,
  });

  MyListing copyWith({
    SwapItem? item,
    ListingStatus? status,
    String? moderationStatus,
    String? tradePartner,
  }) {
    return MyListing(
      item: item ?? this.item,
      status: status ?? this.status,
      moderationStatus: moderationStatus ?? this.moderationStatus,
      addedAt: addedAt,
      offersCount: offersCount,
      tradePartner: tradePartner ?? this.tradePartner,
    );
  }
}

/// Mock listings reusing the home feed items so images/titles match.
final List<MyListing> mockMyListings = [
  MyListing(
    item: mockSwapItems[0], // Leica M6
    status: ListingStatus.active,
    offersCount: 3,
    addedAt: DateTime(2026, 12, 3),
  ),
  MyListing(
    item: mockSwapItems[3], // OP-1
    status: ListingStatus.active,
    addedAt: DateTime(2026, 12, 1),
  ),
  MyListing(
    item: mockSwapItems[1], // Margiela Tabi
    status: ListingStatus.active,
    offersCount: 1,
    addedAt: DateTime(2026, 11, 26),
  ),
  MyListing(
    item: mockSwapItems[5], // Aeron
    status: ListingStatus.active,
    offersCount: 2,
    addedAt: DateTime(2026, 11, 20),
  ),
  MyListing(
    item: mockSwapItems[2], // AirPods Max
    status: ListingStatus.inTrade,
    tradePartner: '@sara_k',
    addedAt: DateTime(2026, 11, 10),
  ),
  MyListing(
    item: mockSwapItems[4], // Dune
    status: ListingStatus.swapped,
    tradePartner: '@bookish_ben',
    addedAt: DateTime(2026, 10, 2),
  ),
];
