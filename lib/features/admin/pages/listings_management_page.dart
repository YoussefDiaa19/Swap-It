
import 'package:flutter/material.dart';
import '../../../core/theme/swap_colors.dart';
import '../../home/models/mock_swap_items.dart';
import '../../home/models/swap_item.dart';

// --------------------------------------------------
// LISTING STATUS
// --------------------------------------------------

enum _ListingStatus {
  pending('Pending'),
  approved('Approved'),
  rejected('Rejected');

  final String label;

  const _ListingStatus(this.label);
}

// --------------------------------------------------
// MANAGED LISTING MODEL
// --------------------------------------------------

class _ManagedListing {
  final String id;
  String title;
  final String imageUrl;
  String category;
  String condition;
  String price;
  String description;
  final String ownerName;
  _ListingStatus status;

  _ManagedListing({
    required this.id,
    required this.title,
    required this.imageUrl,
    required this.category,
    required this.condition,
    required this.price,
    required this.description,
    required this.ownerName,
    required this.status,
  });

  factory _ManagedListing.fromSwapItem(
    SwapItem item,
    _ListingStatus status,
  ) {
    return _ManagedListing(
      id: item.id,
      title: item.title,
      imageUrl: item.imageUrl,
      category: item.category,
      condition: item.condition,
      price: item.estimatedValue,
      description: item.description,
      ownerName: item.ownerName,
      status: status,
    );
  }
}

// --------------------------------------------------
// MOCK DATA
// --------------------------------------------------

List<_ManagedListing> _mockListings() {
  return [
    for (int i = 0; i < mockSwapItems.length; i++)
      _ManagedListing.fromSwapItem(
        mockSwapItems[i],
        i == 2
            ? _ListingStatus.rejected
            : i == 3
                ? _ListingStatus.approved
                : _ListingStatus.pending,
      ),
  ];
}

// --------------------------------------------------
// MAIN PAGE
// --------------------------------------------------

class ListingsManagementPage extends StatefulWidget {
  const ListingsManagementPage({super.key});

  @override
  State<ListingsManagementPage> createState() =>
      _ListingsManagementPageState();
}

class _ListingsManagementPageState
    extends State<ListingsManagementPage> {
  final List<_ManagedListing> _listings = _mockListings();

  final GlobalKey _inspectorKey = GlobalKey();

  String _query = '';
  String? _categoryFilter;
  _ListingStatus? _statusFilter;

  _ManagedListing? _selected;

  List<String> get _categories {
    return _listings.map((e) => e.category).toSet().toList();
  }

  List<_ManagedListing> get _visibleListings {
    final q = _query.trim().toLowerCase();

    return _listings.where((listing) {
      final matchesQuery =
          listing.title.toLowerCase().contains(q) ||
          listing.ownerName.toLowerCase().contains(q) ||
          listing.id.toLowerCase().contains(q);

      final matchesCategory =
          _categoryFilter == null ||
          listing.category == _categoryFilter;

      final matchesStatus =
          _statusFilter == null ||
          listing.status == _statusFilter;

      return matchesQuery && matchesCategory && matchesStatus;
    }).toList();
  }

  int get _pendingCount => _listings
      .where((e) => e.status == _ListingStatus.pending)
      .length;

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message)),
      );
  }

  void _inspect(_ManagedListing listing) {
    FocusScope.of(context).unfocus();

    setState(() {
      _selected = listing;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final target = _inspectorKey.currentContext;

      if (target != null) {
        Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _updateStatus(
    _ManagedListing listing,
    _ListingStatus status,
  ) {
    if (listing.status == status) {
      _snack('${listing.title} is already ${status.label}');
      return;
    }

    setState(() {
      listing.status = status;
    });

    _snack('${listing.title} is now ${status.label}');
  }

  Future<void> _deleteListing(
    _ManagedListing listing,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete listing?'),
        content: Text(
          'Are you sure you want to delete "${listing.title}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(
              foregroundColor: SwapColors.danger,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _listings.remove(listing);
      _selected = null;
    });

    _snack('Listing deleted successfully');
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visibleListings;

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        automaticallyImplyLeading: false,
        centerTitle: false,
        titleSpacing: 20,
        title: const Row(
          children: [
            Icon(
              Icons.swap_horiz_rounded,
              color: SwapColors.ink,
            ),
            SizedBox(width: 14),
            Text('SwapIt Admin'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            onPressed: () => _snack('No new notifications'),
            icon: const Badge(
              smallSize: 7,
              backgroundColor: SwapColors.ink,
              child: Icon(Icons.notifications_none_rounded),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // HEADER
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Listings Management',
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                      color: SwapColors.ink,
                      letterSpacing: -0.6,
                    ),
                  ),
                ),
                _Pill(
                  text: '$_pendingCount Pending',
                  background: const Color(0xFFFFF7ED),
                  foreground: SwapColors.warning,
                ),
              ],
            ),

            const SizedBox(height: 6),

            const Text(
              'Review, approve, and moderate marketplace listings.',
              style: TextStyle(
                fontSize: 13,
                color: SwapColors.muted,
              ),
            ),

            const SizedBox(height: 18),

            // SEARCH AND FILTERS
            _buildFilters(),

            const SizedBox(height: 16),

            // LISTINGS HEADER
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'All Listings',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: SwapColors.ink,
                    ),
                  ),
                ),
                Text(
                  '${visible.length} results',
                  style: const TextStyle(
                    fontSize: 12,
                    color: SwapColors.muted,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // LISTINGS
            if (visible.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 35),
                child: Text(
                  'No listings match your search.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: SwapColors.muted),
                ),
              ),

            for (final listing in visible)
              _ListingCard(
                listing: listing,
                isSelected: listing == _selected,
                onInspect: () => _inspect(listing),
              ),

            // DETAILS
            if (_selected != null)
              Padding(
                key: _inspectorKey,
                padding: const EdgeInsets.only(top: 8),
                child: _ListingInspector(
                  key: ValueKey(_selected!.id),
                  listing: _selected!,
                  onUpdateStatus: (status) =>
                      _updateStatus(_selected!, status),
                  onDelete: () =>
                      _deleteListing(_selected!),
                  onSave: () => setState(() {}),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilters() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          TextField(
            onChanged: (value) {
              setState(() => _query = value);
            },
            style: const TextStyle(
              fontSize: 14,
              color: SwapColors.ink,
            ),
            decoration: InputDecoration(
              hintText: 'Search listings or sellers...',
              hintStyle: const TextStyle(
                fontSize: 13,
                color: SwapColors.muted,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                size: 20,
                color: SwapColors.inkSoft,
              ),
              filled: true,
              fillColor: SwapColors.fill,
              isDense: true,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(
                  color: SwapColors.border,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(
                  color: SwapColors.ink,
                ),
              ),
            ),
          ),

          const SizedBox(height: 10),

          Row(
            children: [
              Expanded(
                child: _FilterMenu(
                  name: 'Category',
                  selected: _categoryFilter,
                  options: _categories,
                  onSelected: (value) {
                    setState(() => _categoryFilter = value);
                  },
                ),
              ),

              const SizedBox(width: 8),

              Expanded(
                child: _FilterMenu(
                  name: 'Status',
                  selected: _statusFilter?.label,
                  options: [
                    for (final s in _ListingStatus.values)
                      s.label,
                  ],
                  onSelected: (value) {
                    setState(() {
                      _statusFilter = value == null
                          ? null
                          : _ListingStatus.values.firstWhere(
                              (s) => s.label == value,
                            );
                    });
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------
// LISTING CARD
// --------------------------------------------------

class _ListingCard extends StatelessWidget {
  final _ManagedListing listing;
  final bool isSelected;
  final VoidCallback onInspect;

  const _ListingCard({
    required this.listing,
    required this.isSelected,
    required this.onInspect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(11),
      decoration: _cardDecoration(highlighted: isSelected),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: Image.network(
              listing.imageUrl,
              width: 76,
              height: 82,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                width: 76,
                height: 82,
                color: SwapColors.fill,
                child: const Icon(Icons.image_not_supported),
              ),
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  listing.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: SwapColors.ink,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  listing.ownerName,
                  style: const TextStyle(
                    fontSize: 11,
                    color: SwapColors.muted,
                  ),
                ),

                const SizedBox(height: 5),

                Row(
                  children: [
                    Text(
                      listing.price,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: SwapColors.ink,
                      ),
                    ),

                    const SizedBox(width: 8),

                    Expanded(
                      child: Text(
                        listing.category,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: SwapColors.muted,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 7),

                Row(
                  children: [
                    _StatusPill(status: listing.status),
                    const Spacer(),
                    TextButton(
                      onPressed: onInspect,
                      style: TextButton.styleFrom(
                        foregroundColor: SwapColors.ink,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize:
                            MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text(
                        'Inspect',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------
// LISTING INSPECTOR
// --------------------------------------------------

class _ListingInspector extends StatefulWidget {
  final _ManagedListing listing;
  final ValueChanged<_ListingStatus> onUpdateStatus;
  final VoidCallback onDelete;
  final VoidCallback onSave;

  const _ListingInspector({
    super.key,
    required this.listing,
    required this.onUpdateStatus,
    required this.onDelete,
    required this.onSave,
  });

  @override
  State<_ListingInspector> createState() =>
      _ListingInspectorState();
}

class _ListingInspectorState extends State<_ListingInspector> {
  late final TextEditingController _titleController;
  late final TextEditingController _priceController;
  late final TextEditingController _descriptionController;

  late String _category;
  late String _condition;

  @override
  void initState() {
    super.initState();

    final listing = widget.listing;

    _titleController = TextEditingController(
      text: listing.title,
    );

    _priceController = TextEditingController(
      text: listing.price,
    );

    _descriptionController = TextEditingController(
      text: listing.description,
    );

    _category = listing.category;
    _condition = listing.condition;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final listing = widget.listing;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Listing Inspector',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: SwapColors.ink,
                  ),
                ),
              ),
              _StatusPill(status: listing.status),
            ],
          ),

          const SizedBox(height: 14),

          Text(
            'LISTING ID: ${listing.id}',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: SwapColors.muted,
            ),
          ),

          const SizedBox(height: 12),

          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.network(
              listing.imageUrl,
              height: 160,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                height: 160,
                color: SwapColors.fill,
                child: const Icon(Icons.image_not_supported),
              ),
            ),
          ),

          const SizedBox(height: 16),

          _fieldLabel('Title'),

          TextField(
            controller: _titleController,
            decoration: _inputDecoration(),
          ),

          const SizedBox(height: 14),

          _fieldLabel('Category'),

          DropdownButtonFormField<String>(
            initialValue: _category,
            decoration: _inputDecoration(),
            items: [
              for (final category in [
                'Electronics',
                'Fashion',
                'Photography',
                'Books',
                'Home',
                'Other',
              ])
                DropdownMenuItem(
                  value: category,
                  child: Text(category),
                ),
            ],
            onChanged: (value) {
              if (value != null) {
                setState(() => _category = value);
              }
            },
          ),

          const SizedBox(height: 14),

          _fieldLabel('Condition'),

          DropdownButtonFormField<String>(
            initialValue: _condition,
            decoration: _inputDecoration(),
            items: [
              for (final condition in [
                'MINT',
                'LIKE NEW',
                'EXCELLENT',
                'GOOD',
                'FAIR',
              ])
                DropdownMenuItem(
                  value: condition,
                  child: Text(condition),
                ),
            ],
            onChanged: (value) {
              if (value != null) {
                setState(() => _condition = value);
              }
            },
          ),

          const SizedBox(height: 14),

          _fieldLabel('Asking Price'),

          TextField(
            controller: _priceController,
            decoration: _inputDecoration(),
          ),

          const SizedBox(height: 14),

          _fieldLabel('Description'),

          TextField(
            controller: _descriptionController,
            maxLines: 4,
            decoration: _inputDecoration(),
          ),

          const SizedBox(height: 10),

          Text(
            'Seller: ${listing.ownerName}',
            style: const TextStyle(
              fontSize: 12,
              color: SwapColors.muted,
            ),
          ),

          const SizedBox(height: 18),

          // APPROVE
          SizedBox(
            height: 46,
            child: ElevatedButton(
              onPressed: () => widget.onUpdateStatus(
                _ListingStatus.approved,
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
              child: const Text(
                'Approve Listing',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),

          const SizedBox(height: 9),

          // REJECT
          SizedBox(
            height: 46,
            child: OutlinedButton(
              onPressed: () => widget.onUpdateStatus(
                _ListingStatus.rejected,
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: SwapColors.ink,
                side: const BorderSide(
                  color: SwapColors.border,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
              child: const Text('Reject Listing'),
            ),
          ),

          const SizedBox(height: 9),

          // SAVE CHANGES
          SizedBox(
            height: 44,
            child: ElevatedButton(
              onPressed: () {
                if (_titleController.text.trim().isEmpty ||
                    _priceController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Title and price are required.',
                      ),
                    ),
                  );
                  return;
                }

                setState(() {
                  listing.title = _titleController.text.trim();
                  listing.category = _category;
                  listing.condition = _condition;
                  listing.price = _priceController.text.trim();
                  listing.description =
                      _descriptionController.text.trim();
                });

                widget.onSave();

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Changes saved successfully.'),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: SwapColors.fill,
                foregroundColor: SwapColors.ink,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
              child: const Text('Save Changes'),
            ),
          ),

          const SizedBox(height: 9),

          // DELETE
          SizedBox(
            height: 44,
            child: ElevatedButton(
              onPressed: widget.onDelete,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFEE2E2),
                foregroundColor: SwapColors.danger,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
              child: const Text('Delete Listing'),
            ),
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------
// REUSABLE WIDGETS
// --------------------------------------------------

class _StatusPill extends StatelessWidget {
  final _ListingStatus status;

  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (status) {
      _ListingStatus.pending => (
          const Color(0xFFFFF7ED),
          SwapColors.warning,
        ),
      _ListingStatus.approved => (
          SwapColors.ink,
          Colors.white,
        ),
      _ListingStatus.rejected => (
          const Color(0xFFFEE2E2),
          SwapColors.danger,
        ),
    };

    return _Pill(
      text: status.label,
      background: background,
      foreground: foreground,
    );
  }
}

class _Pill extends StatelessWidget {
  final String text;
  final Color background;
  final Color foreground;

  const _Pill({
    required this.text,
    this.background = SwapColors.fill,
    this.foreground = SwapColors.ink,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: foreground,
        ),
      ),
    );
  }
}

class _FilterMenu extends StatelessWidget {
  final String name;
  final String? selected;
  final List<String> options;
  final ValueChanged<String?> onSelected;

  const _FilterMenu({
    required this.name,
    required this.selected,
    required this.options,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Filter by $name',
      position: PopupMenuPosition.under,
      onSelected: (value) {
        onSelected(value == 'All' ? null : value);
      },
      itemBuilder: (_) => [
        const PopupMenuItem(
          value: 'All',
          child: Text('All'),
        ),
        for (final option in options)
          PopupMenuItem(
            value: option,
            child: Text(option),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: SwapColors.fill,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: SwapColors.border,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '$name: ${selected ?? 'All'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: SwapColors.ink,
                ),
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: SwapColors.muted,
            ),
          ],
        ),
      ),
    );
  }
}

// --------------------------------------------------
// FIELD HELPERS
// --------------------------------------------------

Widget _fieldLabel(String label) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      label,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: SwapColors.ink,
      ),
    ),
  );
}

InputDecoration _inputDecoration() {
  return InputDecoration(
    filled: true,
    fillColor: SwapColors.fill,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(
      horizontal: 12,
      vertical: 12,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(
        color: SwapColors.border,
      ),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(
        color: SwapColors.ink,
      ),
    ),
  );
}

BoxDecoration _cardDecoration({bool highlighted = false}) {
  return BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(12),
    border: Border.all(
      color: highlighted ? SwapColors.ink : SwapColors.border,
      width: highlighted ? 1.5 : 1,
    ),
  );
}
