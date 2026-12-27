import 'package:flutter/material.dart';
import '../../../core/config/supabase_config.dart';
import '../../../core/state/listings_provider.dart';
import '../../../core/state/provider_ext.dart';
import '../../../core/theme/swap_colors.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../home/models/mock_swap_items.dart';
import '../../home/models/swap_item.dart';
import '../../home/widgets/swap_item_image.dart';

enum _ListingStatus {
  pending('Pending'),
  approved('Approved'),
  rejected('Rejected');

  final String label;

  const _ListingStatus(this.label);
}

class _ManagedListing {
  SwapItem item;
  _ListingStatus status;

  _ManagedListing({
    required this.item,
    required this.status,
  });

  String get id => item.id;
  String get title => item.title;
  String get category => item.category;
  String get condition => item.condition;
  String get ownerName => item.ownerName;
}

List<_ManagedListing> _mockListings() {
  return [
    for (int i = 0; i < mockSwapItems.length; i++)
      _ManagedListing(
        item: mockSwapItems[i],
        status: i == 2
            ? _ListingStatus.rejected
            : i == 3
                ? _ListingStatus.approved
                : _ListingStatus.pending,
      ),
  ];
}

/// Admin Listings Management tab (vertical listing cards -> tap for full detail page).
class ListingsManagementPage extends StatefulWidget {
  const ListingsManagementPage({super.key});

  @override
  State<ListingsManagementPage> createState() =>
      _ListingsManagementPageState();
}

class _ListingsManagementPageState extends State<ListingsManagementPage> {
  late final List<_ManagedListing> _listings =
      SupabaseConfig.isInitialized ? [] : _mockListings();

  String _query = '';
  String? _categoryFilter;
  _ListingStatus? _statusFilter;

  @override
  void initState() {
    super.initState();
    if (SupabaseConfig.isInitialized) {
      _loadFromSupabase();
    }
  }

  Future<void> _loadFromSupabase() async {
    final client = SupabaseConfig.clientOrNull;
    if (client == null) return;
    try {
      final rows = await client
          .from('listings')
          .select(
            '*, profiles!listings_owner_id_fkey(username, full_name, avatar_url, is_verified)',
          )
          .order('created_at', ascending: false) as List<dynamic>;

      final loaded = <_ManagedListing>[];
      for (final raw in rows) {
        final r = raw as Map<String, dynamic>;
        final modStatus = switch (r['moderation_status'] as String?) {
          'rejected' => _ListingStatus.rejected,
          'approved' => _ListingStatus.approved,
          _ => _ListingStatus.pending,
        };
        loaded.add(
          _ManagedListing(
            item: SwapItem.fromMap(r),
            status: modStatus,
          ),
        );
      }

      if (!mounted) return;
      setState(() {
        _listings
          ..clear()
          ..addAll(loaded);
      });
    } catch (e) {
      debugPrint('Admin listings load skipped: $e');
    }
  }

  List<String> get _categories =>
      _listings.map((e) => e.category).toSet().toList();

  List<_ManagedListing> get _visibleListings {
    final q = _query.trim().toLowerCase();
    return _listings.where((listing) {
      final matchesQuery = q.isEmpty ||
          listing.title.toLowerCase().contains(q) ||
          listing.ownerName.toLowerCase().contains(q) ||
          listing.item.ownerUsername.toLowerCase().contains(q) ||
          listing.id.toLowerCase().contains(q);
      final matchesCategory =
          _categoryFilter == null || listing.category == _categoryFilter;
      final matchesStatus =
          _statusFilter == null || listing.status == _statusFilter;
      return matchesQuery && matchesCategory && matchesStatus;
    }).toList();
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<bool> _updateStatus(
    _ManagedListing listing,
    _ListingStatus status,
  ) async {
    final listingsProvider = maybeRead<ListingsProvider>(context);
    final prev = listing.status;
    setState(() => listing.status = status);

    final client = SupabaseConfig.clientOrNull;
    if (client != null) {
      try {
        await client.from('listings').update({
          'moderation_status': status.name,
          'updated_at': DateTime.now().toIso8601String(),
        }).eq('id', listing.id);

        final ownerId = listing.item.ownerId;
        if (prev != status &&
            ownerId != null &&
            ownerId.isNotEmpty &&
            (status == _ListingStatus.approved ||
                status == _ListingStatus.rejected)) {
          final isApproved = status == _ListingStatus.approved;
          try {
            await client.from('user_notifications').insert({
              'user_id': ownerId,
              'title': isApproved
                  ? 'Listing Approved'
                  : 'Listing Not Approved',
              'body': isApproved
                  ? 'Your listing "${listing.title}" is now live on SwapIt!'
                  : 'Your listing "${listing.title}" was not approved by moderation.',
            });
          } catch (e) {
            debugPrint('Listing moderation notification skipped: $e');
          }
        }

        await listingsProvider?.refreshFromSupabase();
      } catch (e) {
        if (mounted) {
          setState(() => listing.status = prev);
          _snack('Failed to update status: $e');
        }
        return false;
      }
    }
    if (mounted) _snack('${listing.title} is now ${status.label}');
    return true;
  }

  Future<bool> _saveEdits(_ManagedListing listing, SwapItem updated) async {
    final listingsProvider = maybeRead<ListingsProvider>(context);
    setState(() => listing.item = updated);

    final client = SupabaseConfig.clientOrNull;
    if (client != null) {
      try {
        await client.from('listings').update({
          'title': updated.title,
          'estimated_value': updated.estimatedValue,
          'description': updated.description,
          'category': updated.category,
          'condition': updated.condition,
          'brand': updated.brand,
          'year_or_model': updated.yearOrModel,
          'updated_at': DateTime.now().toIso8601String(),
        }).eq('id', listing.id);
        await listingsProvider?.refreshFromSupabase();
      } catch (e) {
        if (mounted) _snack('Could not save changes: $e');
        return false;
      }
    }
    if (mounted) _snack('Changes saved successfully.');
    return true;
  }

  Future<bool> _deleteListing(_ManagedListing listing) async {
    final listingsProvider = maybeRead<ListingsProvider>(context);
    final client = SupabaseConfig.clientOrNull;
    if (client != null) {
      try {
        await client.from('listings').delete().eq('id', listing.id);
        await listingsProvider?.refreshFromSupabase();
      } catch (e) {
        if (mounted) _snack('Delete failed: $e');
        return false;
      }
    }
    if (!mounted) return true;
    setState(() => _listings.remove(listing));
    _snack('Listing deleted successfully');
    return true;
  }

  Future<void> _openDetailPage(_ManagedListing listing) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => _AdminListingDetailPage(
          listing: listing,
          onUpdateStatus: (status) => _updateStatus(listing, status),
          onSaveEdits: (updated) => _saveEdits(listing, updated),
          onDelete: () => _deleteListing(listing),
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    final visible = _visibleListings;
    final pendingCount =
        _listings.where((l) => l.status == _ListingStatus.pending).length;

    return Scaffold(
      backgroundColor: c.surfaceAlt,
      appBar: AppBar(
        backgroundColor: c.surface,
        automaticallyImplyLeading: false,
        centerTitle: false,
        titleSpacing: 20,
        title: Row(
          children: [
            Icon(Icons.swap_horiz_rounded, color: c.ink),
            const SizedBox(width: 14),
            const Text('SwapIt Admin'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh Listings',
            onPressed: _loadFromSupabase,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadFromSupabase,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Listings Management',
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                      color: c.ink,
                      letterSpacing: -0.6,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (pendingCount > 0) ...[
                  _Pill(
                    text: '$pendingCount Pending',
                    background: c.warningFill,
                    foreground: c.warning,
                  ),
                  const SizedBox(width: 6),
                ],
                _Pill(text: '${_listings.length} Total'),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Tap any listing to view full product details and moderate',
              style: TextStyle(fontSize: 13.5, color: c.muted),
            ),
            const SizedBox(height: 16),
            _buildFilters(c),
            const SizedBox(height: 16),
            if (visible.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 20),
                decoration: _cardDecoration(c),
                child: Column(
                  children: [
                    Icon(
                      Icons.inventory_2_outlined,
                      size: 36,
                      color: c.subtle,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _listings.isEmpty
                          ? 'No listings submitted yet.'
                          : 'No listings match the current filters.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: c.inkSoft,
                      ),
                    ),
                  ],
                ),
              )
            else
              for (final listing in visible)
                _ListingCard(
                  listing: listing,
                  onTap: () => _openDetailPage(listing),
                ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilters(SwapPalette c) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: _cardDecoration(c),
      child: Column(
        children: [
          TextField(
            onChanged: (value) => setState(() => _query = value),
            style: TextStyle(fontSize: 14, color: c.ink),
            decoration: InputDecoration(
              hintText: 'Search by title, owner or ID...',
              hintStyle: TextStyle(fontSize: 13.5, color: c.subtle),
              prefixIcon: Icon(
                Icons.search_rounded,
                size: 20,
                color: c.muted,
              ),
              filled: true,
              fillColor: c.fill,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _FilterDropdown<_ListingStatus?>(
                  tooltip: 'Filter by Listing Status',
                  value: _statusFilter,
                  label: _statusFilter?.label ?? 'Status: All',
                  items: const [null, ..._ListingStatus.values],
                  labelOf: (v) => v?.label ?? 'All',
                  onChanged: (v) => setState(() => _statusFilter = v),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _FilterDropdown<String?>(
                  tooltip: 'Filter by Category',
                  value: _categoryFilter,
                  label: _categoryFilter ?? 'Category: All',
                  items: [null, ..._categories],
                  labelOf: (v) => v ?? 'All',
                  onChanged: (v) => setState(() => _categoryFilter = v),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ListingCard extends StatelessWidget {
  final _ManagedListing listing;
  final VoidCallback onTap;

  const _ListingCard({
    required this.listing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    final item = listing.item;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: _cardDecoration(c),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SwapItemImage(
                  imageUrl: item.imageUrl,
                  width: 68,
                  height: 68,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: c.ink,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _StatusBadge(status: listing.status),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${item.category} · ${item.condition}'
                      '${item.estimatedValue != '-' ? ' · ${item.estimatedValue}' : ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: c.muted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'By ${item.ownerName} (${item.ownerUsername})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: c.inkSoft,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: c.subtle,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Full dedicated product view for Admin moderation with context-aware actions.
class _AdminListingDetailPage extends StatefulWidget {
  final _ManagedListing listing;
  final Future<bool> Function(_ListingStatus status) onUpdateStatus;
  final Future<bool> Function(SwapItem updated) onSaveEdits;
  final Future<bool> Function() onDelete;

  const _AdminListingDetailPage({
    required this.listing,
    required this.onUpdateStatus,
    required this.onSaveEdits,
    required this.onDelete,
  });

  @override
  State<_AdminListingDetailPage> createState() =>
      _AdminListingDetailPageState();
}

class _AdminListingDetailPageState extends State<_AdminListingDetailPage> {
  bool _busy = false;
  int _photoIndex = 0;

  Future<void> _changeStatus(_ListingStatus next) async {
    setState(() => _busy = true);
    await widget.onUpdateStatus(next);
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _confirmDelete() async {
    final c = context.swapColors;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete listing?'),
        content: Text(
          'Permanently delete "${widget.listing.title}" from SwapIt?',
        ),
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
    setState(() => _busy = true);
    final ok = await widget.onDelete();
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) Navigator.pop(context);
  }

  Future<void> _openEditSheet() async {
    final sheetPalette = context.swapColors;
    final item = widget.listing.item;
    final titleCtrl = TextEditingController(text: item.title);
    final brandCtrl = TextEditingController(text: item.brand);
    final valueCtrl = TextEditingController(text: item.estimatedValue);
    final yearCtrl = TextEditingController(text: item.yearOrModel);
    final descCtrl = TextEditingController(text: item.description);

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: sheetPalette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final sc = ctx.swapColors;
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            20 + MediaQuery.viewInsetsOf(ctx).bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Edit Listing Details',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: sc.ink,
                  ),
                ),
                const SizedBox(height: 14),
                _EditField(label: 'Title', controller: titleCtrl),
                const SizedBox(height: 10),
                _EditField(label: 'Brand', controller: brandCtrl),
                const SizedBox(height: 10),
                _EditField(label: 'Estimated Value', controller: valueCtrl),
                const SizedBox(height: 10),
                _EditField(label: 'Year / Model', controller: yearCtrl),
                const SizedBox(height: 10),
                _EditField(label: 'Description', controller: descCtrl, maxLines: 3),
                const SizedBox(height: 16),
                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: sc.ink,
                      foregroundColor: sc.onInk,
                    ),
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Save Changes'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (saved == true && mounted) {
      final updated = item.copyWith(
        title: titleCtrl.text.trim(),
        shortTitle: titleCtrl.text.trim().length > 15
            ? '${titleCtrl.text.trim().substring(0, 15)}...'
            : titleCtrl.text.trim(),
        brand: brandCtrl.text.trim().isEmpty ? '-' : brandCtrl.text.trim(),
        estimatedValue:
            valueCtrl.text.trim().isEmpty ? '-' : valueCtrl.text.trim(),
        yearOrModel: yearCtrl.text.trim().isEmpty ? '-' : yearCtrl.text.trim(),
        description: descCtrl.text.trim(),
      );
      await widget.onSaveEdits(updated);
      if (mounted) setState(() {});
    }

    titleCtrl.dispose();
    brandCtrl.dispose();
    valueCtrl.dispose();
    yearCtrl.dispose();
    descCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    final item = widget.listing.item;
    final status = widget.listing.status;
    final photos = item.additionalImages.isNotEmpty
        ? item.additionalImages
        : [if (item.imageUrl.isNotEmpty) item.imageUrl];

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.background,
        title: const Text('Listing Review'),
        actions: [
          IconButton(
            tooltip: 'Edit Listing',
            icon: const Icon(Icons.edit_outlined),
            onPressed: _busy ? null : _openEditSheet,
          ),
          IconButton(
            tooltip: 'Delete Listing',
            icon: Icon(Icons.delete_outline_rounded, color: c.danger),
            onPressed: _busy ? null : _confirmDelete,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          // Product photo showcase
          Container(
            height: 270,
            decoration: BoxDecoration(
              color: const Color(0xFF18181B),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: c.border, width: 0.6),
            ),
            child: Stack(
              children: [
                if (photos.isEmpty)
                  const Center(
                    child: Icon(
                      Icons.image_not_supported_outlined,
                      color: Colors.white54,
                      size: 48,
                    ),
                  )
                else
                  PageView.builder(
                    itemCount: photos.length,
                    onPageChanged: (i) => setState(() => _photoIndex = i),
                    itemBuilder: (_, i) => Padding(
                      padding: const EdgeInsets.all(14),
                      child: SwapItemImage(
                        imageUrl: photos[i],
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                Positioned(
                  top: 12,
                  left: 12,
                  child: _StatusBadge(status: status),
                ),
                if (item.featureBadge != null && item.featureBadge!.isNotEmpty)
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: c.surface.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        item.featureBadge!,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: c.ink,
                        ),
                      ),
                    ),
                  ),
                if (photos.length > 1)
                  Positioned(
                    bottom: 10,
                    left: 0,
                    right: 0,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (int i = 0; i < photos.length; i++)
                          Container(
                            width: _photoIndex == i ? 16 : 6,
                            height: 6,
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            decoration: BoxDecoration(
                              color: _photoIndex == i
                                  ? Colors.white
                                  : Colors.white38,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Title & condition
          Text(
            item.title,
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: c.ink,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _SpecChip(label: 'Condition', value: item.condition),
              _SpecChip(label: 'Category', value: item.category),
              _SpecChip(label: 'Brand', value: item.brand),
              _SpecChip(label: 'Est. Value', value: item.estimatedValue),
              _SpecChip(label: 'Year / Model', value: item.yearOrModel),
              if (item.location.isNotEmpty)
                _SpecChip(label: 'Location', value: item.location),
            ],
          ),
          const SizedBox(height: 18),

          Text(
            'Description',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: c.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            item.description.isEmpty ? 'No description provided.' : item.description,
            style: TextStyle(
              fontSize: 13.5,
              color: c.inkSoft,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 18),

          Text(
            'Looking to Swap For',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: c.ink,
            ),
          ),
          const SizedBox(height: 8),
          if (item.priorities.isEmpty)
            Text(
              item.wishlistSummary.isEmpty
                  ? 'Open to swap offers'
                  : item.wishlistSummary,
              style: TextStyle(fontSize: 13, color: c.muted),
            )
          else
            for (final p in item.priorities)
              Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: c.fill,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${p.rank}. ${p.title}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: c.ink,
                  ),
                ),
              ),
          const SizedBox(height: 16),

          // Owner box
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: c.fill,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: c.border),
            ),
            child: Row(
              children: [
                UserAvatar(imageUrl: item.ownerAvatarUrl, size: 42),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.ownerName,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: c.ink,
                        ),
                      ),
                      Text(
                        item.ownerUsername,
                        style: TextStyle(
                          fontSize: 12,
                          color: c.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  item.cashOffsetAllowed ? 'Cash offset OK' : 'No cash offset',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: c.inkSoft,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: BoxDecoration(
          color: c.surface,
          border: Border(top: BorderSide(color: c.border)),
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              // Only show valid state-transition buttons for current status:
              if (status != _ListingStatus.rejected)
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: c.danger,
                      side: BorderSide(color: c.border),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed:
                        _busy ? null : () => _changeStatus(_ListingStatus.rejected),
                    child: Text(
                      status == _ListingStatus.approved
                          ? 'Unpublish / Reject'
                          : 'Reject Listing',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              if (status == _ListingStatus.pending) const SizedBox(width: 10),
              if (status != _ListingStatus.approved)
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: c.ink,
                      foregroundColor: c.onInk,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed:
                        _busy ? null : () => _changeStatus(_ListingStatus.approved),
                    child: const Text(
                      'Approve Listing',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SpecChip extends StatelessWidget {
  final String label;
  final String value;

  const _SpecChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: c.fill,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: c.border),
      ),
      child: Text(
        '$label: $value',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: c.ink,
        ),
      ),
    );
  }
}

class _EditField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final int maxLines;

  const _EditField({
    required this.label,
    required this.controller,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: c.muted,
          ),
        ),
        const SizedBox(height: 5),
        TextField(
          controller: controller,
          maxLines: maxLines,
          style: TextStyle(fontSize: 14, color: c.ink),
          decoration: InputDecoration(
            filled: true,
            fillColor: c.fill,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final _ListingStatus status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    final (Color bg, Color fg) = switch (status) {
      _ListingStatus.approved => (c.successFill, c.success),
      _ListingStatus.pending => (c.warningFill, c.warning),
      _ListingStatus.rejected => (c.dangerFill, c.danger),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status.label,
        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String text;
  final Color? background;
  final Color? foreground;

  const _Pill({
    required this.text,
    this.background,
    this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background ?? c.surface,
        borderRadius: BorderRadius.circular(999),
        border: background == null ? Border.all(color: c.border) : null,
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: foreground ?? c.ink,
        ),
      ),
    );
  }
}

class _FilterDropdown<T> extends StatelessWidget {
  final String tooltip;
  final T value;
  final String label;
  final List<T> items;
  final String Function(T) labelOf;
  final ValueChanged<T> onChanged;

  const _FilterDropdown({
    required this.tooltip,
    required this.value,
    required this.label,
    required this.items,
    required this.labelOf,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    return PopupMenuButton<T>(
      tooltip: tooltip,
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: c.border),
      ),
      onSelected: onChanged,
      itemBuilder: (_) => [
        for (final item in items)
          PopupMenuItem<T>(
            value: item,
            child: Row(
              children: [
                if (item == value)
                  Icon(Icons.check_rounded, size: 16, color: c.ink)
                else
                  const SizedBox(width: 16),
                const SizedBox(width: 8),
                Text(labelOf(item), style: const TextStyle(fontSize: 13.5)),
              ],
            ),
          ),
      ],
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: c.fill,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: c.ink,
                ),
              ),
            ),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: c.muted,
            ),
          ],
        ),
      ),
    );
  }
}

BoxDecoration _cardDecoration(SwapPalette c) {
  return BoxDecoration(
    color: c.surface,
    borderRadius: BorderRadius.circular(14),
    border: Border.all(color: c.border),
  );
}
