import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/config/supabase_config.dart';
import '../../core/state/auth_provider.dart';
import '../../core/state/listings_provider.dart';
import '../../core/state/provider_ext.dart';
import '../../core/theme/swap_colors.dart';
import '../auth/auth_navigation.dart';
import '../create_listing/create_listing_page.dart';
import '../home/item_details_page.dart';
import '../home/models/swap_item.dart';
import 'edit_profile_page.dart';
import 'help_support_page.dart';
import 'legal_page.dart';
import 'models/my_listing.dart';
import 'models/user_profile.dart';
import 'saved_drafts_page.dart';
import 'settings_page.dart';
import 'widgets/listing_tab_bar.dart';
import 'widgets/listings_empty_state.dart';
import 'widgets/my_listing_card.dart';
import 'widgets/profile_drawer.dart';
import 'widgets/profile_header.dart';
import 'widgets/profile_stats_row.dart';

/// "My Profile" tab.
///
/// Layout (top → bottom), following the profile mockup:
/// - App bar: @username ✓ + ☰ (opens [ProfileDrawer] on the right)
/// - [ProfileHeader]: avatar, name, location, bio
/// - [ProfileStatsRow]: listed / swaps / rating / escrow
/// - "List New Item" + share buttons
/// - [ListingTabBar]: Active Listed / Trading Vault / Trade History
/// - Grid of [MyListingCard]s for the selected tab
///
/// All data is local mock state until Supabase is plugged in.
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  UserProfile _fallbackUser = mockCurrentUser;
  final List<MyListing> _fallbackListings =
      SupabaseConfig.isInitialized ? [] : List.of(mockMyListings);
  ListingStatus _selectedTab = ListingStatus.active;
  bool _sortAlphabetically = false;

  UserProfile get _currentUser =>
      maybeRead<AuthProvider>(context)?.currentUser ?? _fallbackUser;

  // ---------------------------------------------------------------- data

  List<MyListing> _visibleListingsFor(List<MyListing> source) {
    final list = source.where((l) => l.status == _selectedTab).toList();
    if (_sortAlphabetically) {
      list.sort((a, b) =>
          a.item.title.toLowerCase().compareTo(b.item.title.toLowerCase()));
    } else {
      list.sort((a, b) => b.addedAt.compareTo(a.addedAt));
    }
    return list;
  }

  Map<ListingStatus, int> _countsFor(List<MyListing> source) => {
        for (final status in ListingStatus.values)
          status: source.where((l) => l.status == status).length,
      };

  // ----------------------------------------------------------- navigation

  Future<void> _push(Widget page) {
    return Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  /// Closes the drawer, then runs [action].
  void _fromDrawer(VoidCallback action) {
    _scaffoldKey.currentState?.closeEndDrawer();
    action();
  }

  Future<void> _openCreateListing() async {
    final newItem = await Navigator.of(context).push<SwapItem>(
      MaterialPageRoute(builder: (_) => const CreateListingPage()),
    );
    if (newItem == null || !mounted) return;
    if (maybeRead<ListingsProvider>(context) == null) {
      setState(() {
        _fallbackListings.insert(
          0,
          MyListing(
            item: newItem,
            status: ListingStatus.active,
            addedAt: DateTime.now(),
          ),
        );
      });
    }
    setState(() {
      _selectedTab = ListingStatus.active;
      _sortAlphabetically = false;
    });
  }

  Future<void> _openEditProfile() async {
    final updated = await Navigator.of(context).push<UserProfile>(
      MaterialPageRoute(builder: (_) => EditProfilePage(user: _currentUser)),
    );
    if (updated != null && mounted) {
      if (maybeRead<AuthProvider>(context) == null) {
        setState(() => _fallbackUser = updated);
      }
      _showSnack('Profile updated');
    }
  }

  Future<void> _shareProfile() async {
    final link = 'https://swapit.app/@${_currentUser.username}';
    await Clipboard.setData(ClipboardData(text: link));
    _showSnack('Profile link copied: $link');
  }

  Future<void> _confirmLogOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text(
          "You'll need to sign in again to propose swaps and chat with traders.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: SwapColors.danger),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) AuthNavigation.signOut(context);
  }

  // -------------------------------------------------------- card actions

  void _replaceListing(MyListing oldListing, ListingStatus status, {String? tradePartner}) {
    final provider = maybeRead<ListingsProvider>(context);
    if (provider != null) {
      provider.updateMyListingStatus(oldListing, status, tradePartner: tradePartner);
      return;
    }
    final index = _fallbackListings.indexOf(oldListing);
    if (index != -1) {
      setState(
        () => _fallbackListings[index] =
            oldListing.copyWith(status: status, tradePartner: tradePartner),
      );
    }
  }

  Future<void> _onListingAction(MyListing listing, ListingAction action) async {
    switch (action) {
      case ListingAction.edit:
        await Navigator.of(context).push<SwapItem>(
          MaterialPageRoute(
            builder: (_) => CreateListingPage(existingItem: listing.item),
          ),
        );
      case ListingAction.markSwapped:
        _replaceListing(
          listing,
          ListingStatus.swapped,
          tradePartner: 'Offline trade',
        );
        _showSnack('"${listing.item.title}" moved to Trade History');
      case ListingAction.relist:
        _replaceListing(listing, ListingStatus.active);
        _showSnack('"${listing.item.title}" is active again');
      case ListingAction.delete:
        await _deleteListing(listing);
    }
  }

  Future<void> _deleteListing(MyListing listing) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete listing?'),
        content: Text('"${listing.item.title}" will be removed from your profile.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: SwapColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final provider = maybeRead<ListingsProvider>(context);
    final int index;
    if (provider != null) {
      index = provider.removeMyListing(listing);
    } else {
      index = _fallbackListings.indexOf(listing);
      setState(() => _fallbackListings.remove(listing));
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Listing deleted'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              if (!mounted) return;
              if (provider != null) {
                provider.restoreMyListing(listing, index < 0 ? 0 : index);
              } else {
                setState(
                  () => _fallbackListings.insert(
                    index.clamp(0, _fallbackListings.length),
                    listing,
                  ),
                );
              }
            },
          ),
        ),
      );
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  // ---------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final user = maybeWatch<AuthProvider>(context)?.currentUser ?? _fallbackUser;
    final listings =
        maybeWatch<ListingsProvider>(context)?.myListings ?? _fallbackListings;
    final visible = _visibleListingsFor(listings);
    final counts = _countsFor(listings);

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        automaticallyImplyLeading: false,
        centerTitle: false,
        titleSpacing: 16,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                '@${user.username}',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: SwapColors.ink,
                ),
              ),
            ),
            if (user.isVerified) ...[
              const SizedBox(width: 4),
              const Icon(Icons.verified, size: 17, color: SwapColors.ink),
            ],
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Menu',
            icon: const Icon(Icons.menu_rounded),
            onPressed: () => _scaffoldKey.currentState?.openEndDrawer(),
          ),
          const SizedBox(width: 4),
        ],
      ),
      endDrawer: ProfileDrawer(
        user: user,
        onEditProfile: () => _fromDrawer(_openEditProfile),
        onSettings: () => _fromDrawer(() => _push(const SettingsPage())),
        onPrivacyPolicy: () => _fromDrawer(() => _push(LegalPage.privacy())),
        onTerms: () => _fromDrawer(() => _push(LegalPage.terms())),
        onHelp: () => _fromDrawer(() => _push(const HelpSupportPage())),
        onLogOut: () => _fromDrawer(_confirmLogOut),
      ),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ProfileHeader(user: user, onAvatarTap: _openEditProfile),
                  const SizedBox(height: 16),
                  ProfileStatsRow(
                    listedCount: counts[ListingStatus.active] ?? 0,
                    swapsCount: user.swapsCompleted,
                    rating: user.rating,
                    reviewsCount: user.reviewsCount,
                    escrowVerified: user.isVerified,
                    trustLevel: user.trustLevel,
                  ),
                  const SizedBox(height: 14),
                  _buildActionButtons(),
                  const SizedBox(height: 18),
                  ListingTabBar(
                    selected: _selectedTab,
                    counts: counts,
                    onChanged: (status) => setState(() => _selectedTab = status),
                  ),
                  const SizedBox(height: 18),
                  _buildSectionHeader(visible.length),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
          if (visible.isEmpty)
            SliverToBoxAdapter(
              child: ListingsEmptyState(
                status: _selectedTab,
                onCreateListing: _openCreateListing,
              ),
            )
          else
            SliverLayoutBuilder(
              builder: (context, constraints) {
                if (constraints.crossAxisExtent <= 0) {
                  return const SliverToBoxAdapter(child: SizedBox.shrink());
                }
                return SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  sliver: SliverGrid(
                    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 220,
                      mainAxisExtent: 290,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final listing = visible[index];
                        return MyListingCard(
                          key: ValueKey(listing.item.id),
                          listing: listing,
                          onTap: () => _push(ItemDetailsPage(item: listing.item)),
                          onAction: (action) => _onListingAction(listing, action),
                        );
                      },
                      childCount: visible.length,
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _openCreateListing,
              style: ElevatedButton.styleFrom(
                backgroundColor: SwapColors.ink,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.add_rounded, size: 20),
              label: const Text(
                'List New Item',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 48,
          height: 48,
          child: IconButton(
            tooltip: 'Saved Drafts',
            onPressed: () => _push(const SavedDraftsPage()),
            style: IconButton.styleFrom(
              backgroundColor: SwapColors.fill,
              foregroundColor: SwapColors.ink,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.folder_outlined, size: 20),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 48,
          height: 48,
          child: IconButton(
            tooltip: 'Share profile',
            onPressed: _shareProfile,
            style: IconButton.styleFrom(
              backgroundColor: SwapColors.fill,
              foregroundColor: SwapColors.ink,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.ios_share_rounded, size: 20),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(int shownCount) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Text.rich(
            TextSpan(
              text: _selectedTab.sectionTitle,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: SwapColors.ink,
              ),
              children: [
                TextSpan(
                  text: '  ($shownCount shown)',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w400,
                    color: SwapColors.muted,
                  ),
                ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => setState(() => _sortAlphabetically = !_sortAlphabetically),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Row(
              children: [
                Text(
                  _sortAlphabetically ? 'A – Z' : 'Recently Added',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: SwapColors.inkSoft,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.swap_vert_rounded, size: 16, color: SwapColors.inkSoft),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
