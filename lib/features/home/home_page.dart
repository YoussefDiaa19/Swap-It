import 'package:flutter/material.dart';
import '../../core/config/supabase_config.dart';
import '../../core/data/egypt_locations.dart';
import '../../core/state/auth_provider.dart';
import '../../core/state/listings_provider.dart';
import '../../core/state/provider_ext.dart';
import '../../core/theme/swap_colors.dart';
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

/// Home Screen connected to [ListingsProvider] and [AuthProvider].
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // Only show mock items in offline widget tests where Supabase is not initialized.
  final List<SwapItem> _fallbackItems = SupabaseConfig.isInitialized
      ? []
      : List.from(mockSwapItems);
  // Active search, category, location, condition, and sort state.
  String _selectedCategory = 'All';
  String _searchQuery = '';
  String _selectedCondition = 'All';
  String? _filterCity;
  String? _filterArea;
  bool _onlyCashOffset = false;
  _HomeSortOption _sortOption = _HomeSortOption.newest;

  // Counts how many optional filters are currently active (drives badge dot & Filters (N)).
  int get _activeFilterCount {
    int count = 0;
    if (_selectedCondition != 'All') count++;
    if (_filterCity != null) count++;
    if (_onlyCashOffset) count++;
    if (_sortOption != _HomeSortOption.newest) count++;
    return count;
  }

  /// Clears all optional filters and redraws the Home grid immediately.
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

  /// Prompts guests to sign in before performing account actions like saving favorites.
  Future<bool> _ensureSignedIn() async {
    final auth = maybeRead<AuthProvider>(context);
    if (auth == null || !auth.isGuest) return true;
    final ok = await showSignInSheet(context);
    return ok == true && mounted && !auth.isGuest;
  }

  Future<void> _toggleFavorite(String itemId) async {
    // Stop and ask for sign-in if the user is browsing as a guest.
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

  /// Opens the bottom sheet where users choose Egypt location, condition, cash offset, and sort.
  Future<void> _openFilterSheet() async {
    // Store temporary copies so changes only affect Home after tapping "Apply Filters".
    String tempCond = _selectedCondition;
    String? tempCity = _filterCity;
    String? tempArea = _filterArea;
    bool tempCash = _onlyCashOffset;
    _HomeSortOption tempSort = _sortOption;

    const conditions = ['All', 'MINT', 'LIKE NEW', 'EXCELLENT', 'GOOD', 'FAIR'];

    final sheetPalette = context.swapColors;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: sheetPalette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      // StatefulBuilder provides setSheetState so dropdowns & chips redraw inside the popup.
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final c = ctx.swapColors;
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
                        color: c.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Filter & Sort',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: c.ink,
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
                  Text(
                    'Location (Egypt)',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: c.inkSoft,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String?>(
                    initialValue: tempCity,
                    isExpanded: true,
                    dropdownColor: c.surface,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: c.fill,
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
                        (city) => DropdownMenuItem<String?>(
                          value: city,
                          child: Text(city),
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
                      dropdownColor: c.surface,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: c.fill,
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
                  Text(
                    'Condition',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: c.inkSoft,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: conditions.map((cond) {
                      final selected = tempCond == cond;
                      return ChoiceChip(
                        label: Text(cond),
                        selected: selected,
                        showCheckmark: false,
                        backgroundColor: c.fill,
                        selectedColor: c.ink,
                        side: BorderSide(color: selected ? c.ink : c.border),
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: selected ? c.onInk : c.inkSoft,
                        ),
                        onSelected: (_) => setSheetState(() => tempCond = cond),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      'Cash offset open only',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: c.ink,
                      ),
                    ),
                    value: tempCash,
                    onChanged: (v) => setSheetState(() => tempCash = v),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Sort By',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: c.inkSoft,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Newest'),
                        selected: tempSort == _HomeSortOption.newest,
                        showCheckmark: false,
                        backgroundColor: c.fill,
                        selectedColor: c.ink,
                        side: BorderSide(
                          color: tempSort == _HomeSortOption.newest
                              ? c.ink
                              : c.border,
                        ),
                        labelStyle: TextStyle(
                          color: tempSort == _HomeSortOption.newest
                              ? c.onInk
                              : c.inkSoft,
                        ),
                        onSelected: (_) => setSheetState(
                          () => tempSort = _HomeSortOption.newest,
                        ),
                      ),
                      ChoiceChip(
                        label: const Text('Title A–Z'),
                        selected: tempSort == _HomeSortOption.titleAZ,
                        showCheckmark: false,
                        backgroundColor: c.fill,
                        selectedColor: c.ink,
                        side: BorderSide(
                          color: tempSort == _HomeSortOption.titleAZ
                              ? c.ink
                              : c.border,
                        ),
                        labelStyle: TextStyle(
                          color: tempSort == _HomeSortOption.titleAZ
                              ? c.onInk
                              : c.inkSoft,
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
                        backgroundColor: c.ink,
                        foregroundColor: c.onInk,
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

  /// Filters all loaded items locally across category, search text, condition,
  /// Egypt city/area, and cash-offset allowance, then applies sorting.
  List<SwapItem> _filter(List<SwapItem> source) {
    final result = source.where((item) {
      // 1. Category chip match
      final matchesCategory = _selectedCategory == 'All' ||
          item.category.toLowerCase() == _selectedCategory.toLowerCase();
      // 2. Search query match across title, description, wishlist, and location
      final matchesQuery = _searchQuery.isEmpty ||
          item.title.toLowerCase().contains(_searchQuery) ||
          item.description.toLowerCase().contains(_searchQuery) ||
          item.wishlistSummary.toLowerCase().contains(_searchQuery) ||
          item.location.toLowerCase().contains(_searchQuery);
      // 3. Item condition match
      final matchesCondition = _selectedCondition == 'All' ||
          item.condition.toUpperCase() == _selectedCondition;
      // 4. Egypt governorate & optional district match
      final itemLoc = item.location.toLowerCase();
      final matchesLocation = _filterCity == null ||
          (_filterArea != null
              ? (itemLoc.contains(_filterArea!.toLowerCase()) &&
                  itemLoc.contains(_filterCity!.toLowerCase()))
              : itemLoc.contains(_filterCity!.toLowerCase()));
      // 5. Cash-offset open match
      final matchesCash = !_onlyCashOffset || item.cashOffsetAllowed;
      return matchesCategory &&
          matchesQuery &&
          matchesCondition &&
          matchesLocation &&
          matchesCash;
    }).toList();

    switch (_sortOption) {
      case _HomeSortOption.newest:
        break; // Keep backend newest-first order
      case _HomeSortOption.titleAZ:
        result.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
    }

    return result;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    // Watch ListingsProvider & AuthProvider so Home updates live on likes, fetches, or sign-in.
    final listingsProvider = maybeWatch<ListingsProvider>(context);
    final authProvider = maybeWatch<AuthProvider>(context);

    final allItems = listingsProvider?.feedItems ?? _fallbackItems;
    final filtered = _filter(allItems);
    final isGuest = authProvider?.isGuest ?? true;
    final avatarUrl = authProvider?.currentUser.avatarUrl;

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        // Pull down anywhere on Home to re-fetch fresh listings from Supabase.
        child: RefreshIndicator(
          onRefresh: () async {
            await listingsProvider?.refreshFromSupabase();
          },
          // CustomScrollView lets the header, search bar, chips, and 2-col grid scroll smoothly together.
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

            // Handle all 4 UI states cleanly: Loading -> Error+Retry -> Empty -> 2-Column Grid.
            if (listingsProvider?.isLoading == true && allItems.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.all(32.0),
                    child: CircularProgressIndicator(), // 1. Loading spinner
                  ),
                ),
              )
            else if (listingsProvider?.errorMessage != null && allItems.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          listingsProvider!.errorMessage!, // 2. Show error message if fetch failed
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: c.danger,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: listingsProvider.refreshFromSupabase,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else if (filtered.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32.0),
                    child: Text(
                      'No items found matching your filters.\nTry selecting "All" or a different category.', // 3. No filter matches
                      textAlign: TextAlign.center,
                      style: TextStyle(color: c.subtle, fontSize: 13),
                    ),
                  ),
                ),
              )
            else
              // 4. 2-column scrollable grid of ItemCard widgets.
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
