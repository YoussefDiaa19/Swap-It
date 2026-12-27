import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/config/supabase_config.dart';
import '../../core/state/auth_provider.dart';
import '../../core/state/chat_provider.dart';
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
import 'widgets/listings_empty_state.dart';
import 'widgets/my_listing_card.dart';
import 'widgets/profile_drawer.dart';
import 'widgets/profile_header.dart';
import 'widgets/profile_stats_row.dart';

/// "My Profile" tab.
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
  bool _sortAlphabetically = false;

  UserProfile get _currentUser =>
      maybeRead<AuthProvider>(context)?.currentUser ?? _fallbackUser;

  // ---------------------------------------------------------------- data

  List<MyListing> _visibleListingsFor(List<MyListing> source) {
    final list = source.where((l) => l.status == ListingStatus.active).toList();
    if (_sortAlphabetically) {
      list.sort((a, b) =>
          a.item.title.toLowerCase().compareTo(b.item.title.toLowerCase()));
    } else {
      list.sort((a, b) => b.addedAt.compareTo(a.addedAt));
    }
    return list;
  }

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
    final c = context.swapColors;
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
            style: TextButton.styleFrom(foregroundColor: c.danger),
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
          tradePartner: 'Completed swap',
        );
        _showSnack('"${listing.item.title}" marked as swapped');
      case ListingAction.relist:
        _replaceListing(listing, ListingStatus.active);
        _showSnack('"${listing.item.title}" is active again');
      case ListingAction.delete:
        await _deleteListing(listing);
    }
  }

  Future<void> _deleteListing(MyListing listing) async {
    final c = context.swapColors;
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
            style: TextButton.styleFrom(foregroundColor: c.danger),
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
    final c = context.swapColors;
    final user = maybeWatch<AuthProvider>(context)?.currentUser ?? _fallbackUser;
    final listings =
        maybeWatch<ListingsProvider>(context)?.myListings ?? _fallbackListings;
    final chatProvider = maybeWatch<ChatProvider>(context);
    final completedSwaps = chatProvider != null
        ? chatProvider.completedSwapsCount
        : user.swapsCompleted;
    final visible = _visibleListingsFor(listings);

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.background,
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
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: c.ink,
                ),
              ),
            ),
            if (user.isVerified) ...[
              const SizedBox(width: 4),
              Icon(Icons.verified, size: 17, color: c.ink),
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
        swapsCompleted: completedSwaps,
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
                    listedCount: visible.length,
                    swapsCount: completedSwaps,
                  ),
                  const SizedBox(height: 14),
                  _buildActionButtons(c),
                  const SizedBox(height: 18),
                  _buildSectionHeader(c, visible.length),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
          if (visible.isEmpty)
            SliverToBoxAdapter(
              child: ListingsEmptyState(
                status: ListingStatus.active,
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

  Widget _buildActionButtons(SwapPalette c) {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _openCreateListing,
              style: ElevatedButton.styleFrom(
                backgroundColor: c.ink,
                foregroundColor: c.onInk,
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
              backgroundColor: c.fill,
              foregroundColor: c.ink,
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
              backgroundColor: c.fill,
              foregroundColor: c.ink,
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

  Widget _buildSectionHeader(SwapPalette c, int shownCount) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Text.rich(
            TextSpan(
              text: 'My Listed Items',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: c.ink,
              ),
              children: [
                TextSpan(
                  text: '  ($shownCount shown)',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w400,
                    color: c.muted,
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
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: c.inkSoft,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.swap_vert_rounded, size: 16, color: c.inkSoft),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
