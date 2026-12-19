import 'package:flutter/material.dart';
import '../../core/config/supabase_config.dart';
import '../../core/data/egypt_locations.dart';
import '../../core/services/push_notification_service.dart';
import '../../core/state/auth_provider.dart';
import '../../core/state/listings_provider.dart';
import '../../core/state/provider_ext.dart';
import '../../core/widgets/main_nav_wrapper.dart';
import '../auth/sign_in_page.dart';
import 'item_details_page.dart';
import 'models/mock_swap_items.dart';
import 'models/swap_item.dart';
import 'widgets/category_selector.dart';
import 'widgets/guest_banner.dart';
import 'widgets/home_header.dart';
import 'widgets/item_card.dart';
import 'widgets/search_filter_bar.dart';
import 'widgets/section_header.dart';

enum _HomeSortOption { newest, titleAZ }

/// Home Screen connected to [ListingsProvider], [AuthProvider], and [PushNotificationService].
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final List<SwapItem> _fallbackItems = SupabaseConfig.isInitialized
      ? []
      : List.from(mockSwapItems);
  String _selectedCategory = 'All';
  String _searchQuery = '';
  String _selectedCondition = 'All';
  String? _filterCity;
  String? _filterArea;
  bool _onlyCashOffset = false;
  _HomeSortOption _sortOption = _HomeSortOption.newest;

  int get _activeFilterCount {
    int count = 0;
    if (_selectedCondition != 'All') count++;
    if (_filterCity != null) count++;
    if (_onlyCashOffset) count++;
    if (_sortOption != _HomeSortOption.newest) count++;
    return count;
  }

  void _resetFilters() {
    setState(() {
      _selectedCondition = 'All';
      _filterCity = null;
      _filterArea = null;
      _onlyCashOffset = false;
      _sortOption = _HomeSortOption.newest;
    });
  }

  void _onCategorySelected(String category) {
    setState(() {
      _selectedCategory = category;
    });
  }

  void _onSearchChanged(String query) {
    setState(() {
      _searchQuery = query.toLowerCase();
    });
  }

  Future<bool> _ensureSignedIn() async {
    final auth = maybeRead<AuthProvider>(context);
    if (auth == null || !auth.isGuest) return true;
    final ok = await showSignInSheet(context);
    return ok == true && mounted && !auth.isGuest;
  }

  Future<void> _toggleFavorite(String itemId) async {
    if (!await _ensureSignedIn()) return;
    if (!mounted) return;
    final listings = maybeRead<ListingsProvider>(context);
    if (listings != null) {
      await listings.toggleFavorite(itemId);
      return;
    }
    setState(() {
      final index = _fallbackItems.indexWhere((i) => i.id == itemId);
      if (index != -1) {
        final current = _fallbackItems[index];
        _fallbackItems[index] =
            current.copyWith(isFavorite: !current.isFavorite);
      }
    });
  }

  void _navigateToDetails(SwapItem item) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ItemDetailsPage(item: item),
      ),
    );
  }

  Future<void> _openFilterSheet() async {
    String tempCond = _selectedCondition;
    String? tempCity = _filterCity;
    String? tempArea = _filterArea;
    bool tempCash = _onlyCashOffset;
    _HomeSortOption tempSort = _sortOption;

    const conditions = ['All', 'MINT', 'LIKE NEW', 'EXCELLENT', 'GOOD', 'FAIR'];

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final areas = tempCity == null
              ? const <String>[]
              : (egyptCitiesAndAreas[tempCity] ?? const <String>[]);
          return SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE5E7EB),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Filter & Sort',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF111827),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          setSheetState(() {
                            tempCond = 'All';
                            tempCity = null;
                            tempArea = null;
                            tempCash = false;
                            tempSort = _HomeSortOption.newest;
                          });
                        },
                        child: const Text('Reset'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Location (Egypt)',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF374151),
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String?>(
                    initialValue: tempCity,
                    isExpanded: true,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: const Color(0xFFF3F4F6),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('All Cities'),
                      ),
                      ...egyptCities.map(
                        (c) => DropdownMenuItem<String?>(
                          value: c,
                          child: Text(c),
                        ),
                      ),
                    ],
                    onChanged: (city) {
                      setSheetState(() {
                        tempCity = city;
                        tempArea = null;
                      });
                    },
                  ),
                  if (tempCity != null) ...[
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String?>(
                      key: ValueKey('filter_area_$tempCity'),
                      initialValue: tempArea,
                      isExpanded: true,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFFF3F4F6),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      items: [
                        DropdownMenuItem<String?>(
                          value: null,
                          child: Text('All areas in $tempCity'),
                        ),
                        ...areas.map(
                          (a) => DropdownMenuItem<String?>(
                            value: a,
                            child: Text(a),
                          ),
                        ),
                      ],
                      onChanged: (area) =>
                          setSheetState(() => tempArea = area),
                    ),
                  ],
                  const SizedBox(height: 14),
                  const Text(
                    'Condition',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF374151),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: conditions.map((c) {
                      final selected = tempCond == c;
                      return ChoiceChip(
                        label: Text(c),
                        selected: selected,
                        selectedColor: const Color(0xFF111827),
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: selected
                              ? Colors.white
                              : const Color(0xFF374151),
                        ),
                        onSelected: (_) => setSheetState(() => tempCond = c),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Cash offset open only',
                      style:
                          TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    value: tempCash,
                    onChanged: (v) => setSheetState(() => tempCash = v),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Sort By',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF374151),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Newest'),
                        selected: tempSort == _HomeSortOption.newest,
                        selectedColor: const Color(0xFF111827),
                        labelStyle: TextStyle(
                          color: tempSort == _HomeSortOption.newest
                              ? Colors.white
                              : const Color(0xFF374151),
                        ),
                        onSelected: (_) => setSheetState(
                          () => tempSort = _HomeSortOption.newest,
                        ),
                      ),
                      ChoiceChip(
                        label: const Text('Title A–Z'),
                        selected: tempSort == _HomeSortOption.titleAZ,
                        selectedColor: const Color(0xFF111827),
                        labelStyle: TextStyle(
                          color: tempSort == _HomeSortOption.titleAZ
                              ? Colors.white
                              : const Color(0xFF374151),
                        ),
                        onSelected: (_) => setSheetState(
                          () => tempSort = _HomeSortOption.titleAZ,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF111827),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        setState(() {
                          _selectedCondition = tempCond;
                          _filterCity = tempCity;
                          _filterArea = tempArea;
                          _onlyCashOffset = tempCash;
                          _sortOption = tempSort;
                        });
                      },
                      child: const Text(
                        'Apply Filters',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openNotificationsSheet() async {
    final pushService = maybeRead<PushNotificationService>(context);
    await pushService?.refreshNotifications();
    if (!mounted) return;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final items = pushService?.notifications ?? const <AppNotificationItem>[];
        return SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.72,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE5E7EB),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Notifications',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF111827),
                        ),
                      ),
                      if (items.isNotEmpty)
                        TextButton(
                          onPressed: () {
                            pushService?.markAllAsRead();
                            Navigator.pop(ctx);
                          },
                          child: const Text('Mark all read'),
                        ),
                    ],
                  ),
                  const Divider(height: 16),
                  if (items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 36),
                      child: Column(
                        children: [
                          Icon(
                            Icons.notifications_none_rounded,
                            size: 36,
                            color: Color(0xFF9CA3AF),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'No notifications yet.\nAdmin announcements & chat alerts will appear here.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: Color(0xFF6B7280),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (_, i) {
                          final n = items[i];
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(vertical: 4),
                            leading: CircleAvatar(
                              backgroundColor: n.isRead
                                  ? const Color(0xFFF3F4F6)
                                  : const Color(0xFF111827),
                              foregroundColor: n.isRead
                                  ? const Color(0xFF6B7280)
                                  : Colors.white,
                              child: Icon(
                                n.type == 'message'
                                    ? Icons.chat_bubble_outline_rounded
                                    : Icons.campaign_outlined,
                                size: 18,
                              ),
                            ),
                            title: Text(
                              n.title,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: n.isRead
                                    ? FontWeight.w600
                                    : FontWeight.w800,
                              ),
                            ),
                            subtitle: Text(
                              n.body,
                              style: const TextStyle(fontSize: 12.5),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  List<SwapItem> _filter(List<SwapItem> source) {
    final result = source.where((item) {
      final matchesCategory = _selectedCategory == 'All' ||
          item.category.toLowerCase() == _selectedCategory.toLowerCase();
      final matchesQuery = _searchQuery.isEmpty ||
          item.title.toLowerCase().contains(_searchQuery) ||
          item.description.toLowerCase().contains(_searchQuery) ||
          item.wishlistSummary.toLowerCase().contains(_searchQuery) ||
          item.location.toLowerCase().contains(_searchQuery);
      final matchesCondition = _selectedCondition == 'All' ||
          item.condition.toUpperCase() == _selectedCondition;
      final itemLoc = item.location.toLowerCase();
      final matchesLocation = _filterCity == null ||
          (_filterArea != null
              ? (itemLoc.contains(_filterArea!.toLowerCase()) &&
                  itemLoc.contains(_filterCity!.toLowerCase()))
              : itemLoc.contains(_filterCity!.toLowerCase()));
      final matchesCash = !_onlyCashOffset || item.cashOffsetAllowed;
      return matchesCategory &&
          matchesQuery &&
          matchesCondition &&
          matchesLocation &&
          matchesCash;
    }).toList();

    switch (_sortOption) {
      case _HomeSortOption.newest:
        break;
      case _HomeSortOption.titleAZ:
        result.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
    }

    return result;
  }

  @override
  Widget build(BuildContext context) {
    final listingsProvider = maybeWatch<ListingsProvider>(context);
    final authProvider = maybeWatch<AuthProvider>(context);
    final pushService = maybeWatch<PushNotificationService>(context);

    final allItems = listingsProvider?.feedItems ?? _fallbackItems;
    final filtered = _filter(allItems);
    final isGuest = authProvider?.isGuest ?? true;
    final avatarUrl = authProvider?.currentUser.avatarUrl;
    final unreadCount = pushService?.unreadCount ?? 0;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            await listingsProvider?.refreshFromSupabase();
            await pushService?.refreshNotifications();
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              // Top App Bar + Subheader row
              SliverToBoxAdapter(
                child: HomeHeader(
                  itemsCount: allItems.length,
                  avatarUrl: avatarUrl,
                  unreadCount: unreadCount,
                  onNotificationTap: _openNotificationsSheet,
                  onProfileAvatarTap: () async {
                    if (isGuest) {
                      await showSignInSheet(context);
                    } else {
                      MainNavWrapper.switchTab(
                        context,
                        MainNavWrapper.profileTab,
                      );
                    }
                  },
                ),
              ),

              // Dismissible Guest Banner (hidden once user signs in)
              if (isGuest)
                SliverToBoxAdapter(
                  child: GuestBanner(
                    onSignInTap: () async {
                      final signedIn = await showSignInSheet(context);
                      if (signedIn == true && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Welcome back!')),
                        );
                      }
                    },
                  ),
                ),

              // Search Filter Bar
              SliverToBoxAdapter(
                child: SearchFilterBar(
                  onChanged: _onSearchChanged,
                  onFilterTap: _openFilterSheet,
                  hasActiveFilters: _activeFilterCount > 0,
                  onResetFilters: _resetFilters,
                ),
              ),

              const SliverToBoxAdapter(
                child: SizedBox(height: 6),
              ),

              // Horizontal Category Selector
              SliverToBoxAdapter(
                child: CategorySelector(
                  selectedCategory: _selectedCategory,
                  onCategorySelected: _onCategorySelected,
                ),
              ),

              // "Recent Drops" Section Header
              SliverToBoxAdapter(
                child: SectionHeader(
                  title: 'Recent Drops',
                  subtitle: _filterArea ?? _filterCity ?? 'Explore',
                  filterCount: _activeFilterCount,
                  onFiltersTap: _openFilterSheet,
                  onResetFilters: _resetFilters,
                ),
              ),

            // 2-Column Grid of Item Cards
            if (filtered.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.all(32.0),
                    child: Text(
                      'No items found matching your filters.\nTry selecting "All" or a different category.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 13),
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.64,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final item = filtered[index];
                      return ItemCard(
                        item: item,
                        onTap: () => _navigateToDetails(item),
                        onFavoriteTap: () => _toggleFavorite(item.id),
                      );
                    },
                    childCount: filtered.length,
                  ),
                ),
              ),

              const SliverToBoxAdapter(
                child: SizedBox(height: 24),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
