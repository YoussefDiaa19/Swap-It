import 'package:flutter/material.dart';
import '../../../core/config/supabase_config.dart';
import '../../../core/theme/swap_colors.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../home/models/mock_swap_items.dart';

enum _AccountStatus {
  active('Active'),
  suspended('Suspended'),
  pending('Pending');

  final String label;

  const _AccountStatus(this.label);
}

enum _SwapActivity {
  withActive('Active swaps'),
  withoutActive('No active swaps');

  final String label;

  const _SwapActivity(this.label);
}

/// An account as the admin sees it. [status] is the only editable field.
class _ManagedUser {
  final String? id;
  final String name;
  final String handle;
  final String email;
  final String? avatarUrl;
  final String location;
  final String bio;
  final String joined;
  final int swaps;
  final int activeSwaps;
  final List<(String title, String status)> listings;
  _AccountStatus status;

  _ManagedUser({
    this.id,
    required this.name,
    required this.handle,
    required this.email,
    this.avatarUrl,
    this.location = '',
    this.bio = '',
    required this.joined,
    required this.swaps,
    required this.activeSwaps,
    required this.listings,
    required this.status,
  });
}

// TODO(supabase): load from the `profiles` table instead.
List<_ManagedUser> _mockUsers() => [
      _ManagedUser(
        name: 'Marcus Chen',
        handle: '@marcus_c',
        email: 'marcus.chen@swapit.io',
        avatarUrl: mockSwapItems.first.ownerAvatarUrl,
        joined: 'Mar 2024',
        swaps: 12,
        activeSwaps: 3,
        status: _AccountStatus.active,
        listings: const [
          ("Arc'teryx Beta LT Jacket", 'Active'),
          ('Leica M6 0.72x Black Chrome', 'Active'),
          ('Sony WH-1000XM5', 'Active'),
          ('Braun ET66 Calculator', 'Swapped'),
        ],
      ),
      _ManagedUser(
        name: 'Elena Vance',
        handle: '@elena_v',
        email: 'elena.vance@swapit.io',
        joined: 'Jan 2024',
        swaps: 18,
        activeSwaps: 2,
        status: _AccountStatus.active,
        listings: const [
          ('Margiela Tabi Boots', 'Active'),
          ('Acne Studios Scarf', 'Active'),
          ('Lemaire Croissant Bag', 'Active'),
          ('Vintage Silk Blouse', 'Active'),
          ('Our Legacy Camion Boots', 'Swapped'),
          ('Jil Sander Tote', 'Swapped'),
          ('Wool Wrap Coat', 'Swapped'),
        ],
      ),
      _ManagedUser(
        name: 'Devon Brooks',
        handle: '@devon_k',
        email: 'devon.brooks@swapit.io',
        joined: 'Aug 2025',
        swaps: 3,
        activeSwaps: 0,
        status: _AccountStatus.suspended,
        listings: const [
          ('Gaming Headset', 'Hidden'),
          ('Mechanical Keyboard', 'Hidden'),
        ],
      ),
      _ManagedUser(
        name: 'Sora Takahashi',
        handle: '@sora_t',
        email: 'sora.takahashi@swapit.io',
        joined: 'Dec 2026',
        swaps: 0,
        activeSwaps: 0,
        status: _AccountStatus.pending,
        listings: const [('Porter Tanker Crossbody', 'Pending')],
      ),
      _ManagedUser(
        name: 'Maya Lin',
        handle: '@maya_r',
        email: 'maya.lin@swapit.io',
        joined: 'Jun 2024',
        swaps: 8,
        activeSwaps: 1,
        status: _AccountStatus.active,
        listings: const [
          ('Kindle Paperwhite', 'Active'),
          ('Ceramic Pour-Over Set', 'Active'),
          ('Monstera Print', 'Active'),
          ('Film Photography Book', 'Active'),
          ('Desk Lamp', 'Swapped'),
        ],
      ),
    ];

/// Admin "User Management" tab.
///
/// Search and filter accounts, then tap "Inspect" to open a user in the
/// [_UserInspector] below the list, where the admin can change the account
/// status or delete the account. All changes are local mock state for now.
class UserManagementPage extends StatefulWidget {
  const UserManagementPage({super.key});

  @override
  State<UserManagementPage> createState() => _UserManagementPageState();
}

class _UserManagementPageState extends State<UserManagementPage> {
  late final List<_ManagedUser> _users =
      SupabaseConfig.isInitialized ? [] : _mockUsers();

  String _query = '';
  _AccountStatus? _statusFilter; // null = All
  _SwapActivity? _activityFilter; // null = All
  _ManagedUser? _selected;

  @override
  void initState() {
    super.initState();
    if (SupabaseConfig.isInitialized) {
      _loadUsersFromSupabase();
    }
  }

  Future<void> _loadUsersFromSupabase() async {
    final client = SupabaseConfig.clientOrNull;
    if (client == null) return;
    try {
      final profileRows = await client
          .from('profiles')
          .select()
          .order('created_at', ascending: false) as List<dynamic>;
      final listingRows = await client
          .from('listings')
          .select('owner_id, title, listing_status, moderation_status') as List<dynamic>;

      final listingsByOwner = <String, List<(String, String)>>{};
      for (final raw in listingRows) {
        final l = raw as Map<String, dynamic>;
        final ownerId = l['owner_id']?.toString() ?? '';
        final title = l['title'] as String? ?? 'Item';
        final st = l['moderation_status'] == 'rejected'
            ? 'Hidden'
            : (l['listing_status'] == 'swapped' ? 'Swapped' : 'Active');
        listingsByOwner.putIfAbsent(ownerId, () => []).add((title, st));
      }

      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
      ];

      final loaded = <_ManagedUser>[];
      for (final raw in profileRows) {
        final p = raw as Map<String, dynamic>;
        final uid = p['id'].toString();
        final username = p['username'] as String? ?? 'user';
        final dt = DateTime.tryParse(p['created_at'] as String? ?? '');
        final joined = dt != null ? '${months[dt.month - 1]} ${dt.year}' : '2026';
        final accStatus = switch (p['account_status'] as String?) {
          'suspended' => _AccountStatus.suspended,
          'pending' => _AccountStatus.pending,
          _ => _AccountStatus.active,
        };
        final userListings = listingsByOwner[uid] ?? const [];
        loaded.add(
          _ManagedUser(
            id: uid,
            name: (p['full_name'] as String?)?.isNotEmpty == true
                ? p['full_name'] as String
                : username,
            handle: username.startsWith('@') ? username : '@$username',
            email: p['email'] as String? ?? '',
            avatarUrl: p['avatar_url'] as String?,
            location: p['location'] as String? ?? '',
            bio: p['bio'] as String? ?? '',
            joined: joined,
            swaps: p['swaps_completed'] as int? ?? 0,
            activeSwaps: userListings.where((l) => l.$2 == 'Active').length,
            listings: userListings,
            status: accStatus,
          ),
        );
      }

      if (!mounted) return;
      setState(() {
        _users
          ..clear()
          ..addAll(loaded);
        _selected = _users.isNotEmpty ? _users.first : null;
      });
    } catch (e) {
      debugPrint('Admin load users error: $e');
    }
  }

  List<_ManagedUser> get _visibleUsers {
    final q = _query.trim().toLowerCase();
    return _users.where((u) {
      final matchesQuery = q.isEmpty ||
          u.name.toLowerCase().contains(q) ||
          u.handle.toLowerCase().contains(q) ||
          u.email.toLowerCase().contains(q);
      final matchesStatus = _statusFilter == null || u.status == _statusFilter;
      final matchesActivity = _activityFilter == null ||
          (u.activeSwaps > 0) == (_activityFilter == _SwapActivity.withActive);
      return matchesQuery && matchesStatus && matchesActivity;
    }).toList();
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Opens the User Inspector modal sheet directly on top of the screen.
  Future<void> _inspect(_ManagedUser user) async {
    final sheetPalette = context.swapColors;
    FocusScope.of(context).unfocus();
    setState(() => _selected = user);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: sheetPalette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          final sc = sheetCtx.swapColors;
          return DraggableScrollableSheet(
            initialChildSize: 0.78,
            minChildSize: 0.5,
            maxChildSize: 0.94,
            expand: false,
            builder: (_, scrollController) => SingleChildScrollView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              child: Column(
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: sc.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  _UserInspector(
                    key: ValueKey(user.handle),
                    user: user,
                    onUpdateStatus: (status) async {
                      await _updateStatus(user, status);
                      if (sheetCtx.mounted) setSheetState(() {});
                    },
                    onDelete: () async {
                      final deleted = await _deleteUser(user);
                      if (deleted && sheetCtx.mounted) {
                        Navigator.pop(sheetCtx);
                      }
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _updateStatus(_ManagedUser user, _AccountStatus status) async {
    if (user.status == status) {
      _snack('${user.handle} is already ${status.label.toLowerCase()}');
      return;
    }
    final prev = user.status;
    setState(() => user.status = status);

    final client = SupabaseConfig.clientOrNull;
    if (client != null && user.id != null) {
      try {
        await client.from('profiles').update({
          'account_status': status.name,
          'updated_at': DateTime.now().toIso8601String(),
        }).eq('id', user.id!);
      } catch (e) {
        if (!mounted) return;
        setState(() => user.status = prev);
        _snack('Failed to update status: $e');
        return;
      }
    }
    if (mounted) _snack('${user.handle} is now ${status.label.toLowerCase()}');
  }

  Future<bool> _deleteUser(_ManagedUser user) async {
    final c = context.swapColors;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete account?'),
        content: Text(
          '${user.name} (${user.handle}) and their listings will be '
          'permanently removed.',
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
    if (confirmed != true || !mounted) return false;

    final client = SupabaseConfig.clientOrNull;
    if (client != null && user.id != null) {
      try {
        await client.from('listings').delete().eq('owner_id', user.id!);
        await client.from('profiles').delete().eq('id', user.id!);
      } catch (e) {
        _snack('Delete failed: $e');
        return false;
      }
    }

    if (!mounted) return true;
    setState(() {
      _users.remove(user);
      _selected = null;
    });
    _snack('${user.handle} was deleted');
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    final visible = _visibleUsers;
    final selected = _selected;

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
            tooltip: 'Refresh Users',
            onPressed: _loadUsersFromSupabase,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'User Management',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: c.ink,
                      letterSpacing: -0.6,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _Pill(text: '${_users.length} Total Users'),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Manage marketplace accounts, moderation status, and swap activity',
              style: TextStyle(
                fontSize: 13.5,
                color: c.muted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            _buildFilters(c),
            const SizedBox(height: 16),
            if (visible.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Text(
                  'No users match your search.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: c.muted),
                ),
              ),
            for (final user in visible)
              _UserCard(
                user: user,
                isSelected: user == selected,
                onInspect: () => _inspect(user),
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
              hintText: 'Search by name, @handle, or email...',
              hintStyle: TextStyle(fontSize: 14, color: c.muted),
              prefixIcon: Icon(
                Icons.search_rounded,
                size: 20,
                color: c.inkSoft,
              ),
              filled: true,
              fillColor: c.fill,
              isDense: true,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: c.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: c.ink),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _FilterMenu(
                  name: 'Account Status',
                  selected: _statusFilter?.label,
                  options: [for (final s in _AccountStatus.values) s.label],
                  onSelected: (i) => setState(
                    () => _statusFilter =
                        i == null ? null : _AccountStatus.values[i],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _FilterMenu(
                  name: 'Swap Activity',
                  selected: _activityFilter?.label,
                  options: [for (final a in _SwapActivity.values) a.label],
                  onSelected: (i) => setState(
                    () => _activityFilter =
                        i == null ? null : _SwapActivity.values[i],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

BoxDecoration _cardDecoration(SwapPalette c, {bool highlighted = false}) =>
    BoxDecoration(
      color: c.surface,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
        color: highlighted ? c.ink : c.border,
        width: highlighted ? 1.5 : 1,
      ),
    );

/// "Account Status: All ⌄" button. Reports the option index, or null for All.
class _FilterMenu extends StatelessWidget {
  final String name;
  final String? selected;
  final List<String> options;
  final ValueChanged<int?> onSelected;

  const _FilterMenu({
    required this.name,
    required this.selected,
    required this.options,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    return PopupMenuButton<int>(
      tooltip: 'Filter by $name',
      color: c.surface,
      position: PopupMenuPosition.under,
      // PopupMenuButton ignores null values, so -1 stands for "All".
      onSelected: (i) => onSelected(i == -1 ? null : i),
      itemBuilder: (_) => [
        const PopupMenuItem(value: -1, child: Text('All')),
        for (int i = 0; i < options.length; i++)
          PopupMenuItem(value: i, child: Text(options[i])),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: c.fill,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: c.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '$name: ${selected ?? 'All'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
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

/// Small rounded label. Neutral fill by default.
class _Pill extends StatelessWidget {
  final String text;
  final Color? background;
  final Color? foreground;
  final bool hasBorder;

  const _Pill({
    required this.text,
    this.background,
    this.foreground,
    this.hasBorder = true,
  });

  /// Active = ink, Suspended = red, Pending = neutral.
  factory _Pill.status(SwapPalette c, _AccountStatus status) => switch (status) {
        _AccountStatus.active => _Pill(
            text: status.label,
            background: c.ink,
            foreground: c.onInk,
            hasBorder: false,
          ),
        _AccountStatus.suspended => _Pill(
            text: status.label,
            background: c.dangerFill,
            foreground: c.danger,
            hasBorder: false,
          ),
        _AccountStatus.pending => _Pill(text: status.label),
      };

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background ?? c.fill,
        borderRadius: BorderRadius.circular(20),
        border: hasBorder ? Border.all(color: c.border) : null,
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: foreground ?? c.ink,
        ),
      ),
    );
  }
}

/// Small caption with a bold value underneath.
class _LabeledValue extends StatelessWidget {
  final String label;
  final String value;

  const _LabeledValue(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 11, color: c.muted),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: c.ink,
          ),
        ),
      ],
    );
  }
}

class _UserCard extends StatelessWidget {
  final _ManagedUser user;
  final bool isSelected;
  final VoidCallback onInspect;

  const _UserCard({
    required this.user,
    required this.isSelected,
    required this.onInspect,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    final count = user.listings.length;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: _cardDecoration(c, highlighted: isSelected),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: c.ink,
                      ),
                    ),
                    Text(
                      user.handle,
                      style: TextStyle(
                        fontSize: 12,
                        color: c.muted,
                      ),
                    ),
                  ],
                ),
              ),
              _Pill.status(c, user.status),
            ],
          ),
          const Divider(height: 18),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 16,
                  runSpacing: 6,
                  children: [
                    _LabeledValue(
                      'Listings',
                      '$count ${count == 1 ? 'listing' : 'listings'}',
                    ),
                    _LabeledValue(
                      'Swaps',
                      '${user.swaps} swaps / ${user.activeSwaps} active',
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: onInspect,
                style: TextButton.styleFrom(
                  backgroundColor: c.fill,
                  foregroundColor: c.ink,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text('Inspect', style: TextStyle(fontSize: 12.5)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Details and moderation controls for the selected user.
class _UserInspector extends StatefulWidget {
  final _ManagedUser user;
  final ValueChanged<_AccountStatus> onUpdateStatus;
  final VoidCallback onDelete;

  const _UserInspector({
    super.key,
    required this.user,
    required this.onUpdateStatus,
    required this.onDelete,
  });

  @override
  State<_UserInspector> createState() => _UserInspectorState();
}

class _UserInspectorState extends State<_UserInspector> {
  /// Picked in the dropdown; only applied when "Update Status" is tapped.
  late _AccountStatus _draftStatus = widget.user.status;

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    final user = widget.user;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(c),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'User Inspector',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: c.ink,
                  ),
                ),
              ),
              _Pill.status(c, user.status),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              UserAvatar(imageUrl: user.avatarUrl, size: 50),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: c.ink,
                      ),
                    ),
                    Text(
                      '${user.handle}\n${user.email}',
                      style: TextStyle(
                        fontSize: 12,
                        color: c.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _statBox(c, 'Joined', user.joined),
              const SizedBox(width: 8),
              _statBox(c, 'Listings', '${user.listings.length}'),
              const SizedBox(width: 8),
              _statBox(c, 'Swaps', '${user.swaps} / ${user.activeSwaps}'),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: c.fill,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 15,
                      color: c.muted,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        user.location.isEmpty ? 'No location set' : user.location,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: c.ink,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Bio',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: c.muted,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  user.bio.isEmpty ? 'No bio provided.' : user.bio,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: c.inkSoft,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          if (user.listings.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              'User Listings',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: c.ink,
              ),
            ),
            const SizedBox(height: 6),
            for (final l in user.listings)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        l.$1,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12.5, color: c.ink),
                      ),
                    ),
                    Text(
                      l.$2,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: c.muted,
                      ),
                    ),
                  ],
                ),
              ),
          ],
          const SizedBox(height: 16),
          Text(
            'Account Status Control',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: c.ink,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: c.fill,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: c.border),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<_AccountStatus>(
                value: _draftStatus,
                isExpanded: true,
                dropdownColor: c.surface,
                icon: const Icon(Icons.keyboard_arrow_down_rounded),
                style: TextStyle(fontSize: 14, color: c.ink),
                items: [
                  for (final status in _AccountStatus.values)
                    DropdownMenuItem(value: status, child: Text(status.label)),
                ],
                onChanged: (status) => setState(() => _draftStatus = status!),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 44,
            child: ElevatedButton(
              onPressed: () => widget.onUpdateStatus(_draftStatus),
              style: ElevatedButton.styleFrom(
                backgroundColor: c.ink,
                foregroundColor: c.onInk,
              ),
              child: const Text('Update Status'),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 44,
            child: OutlinedButton(
              onPressed: widget.onDelete,
              style: OutlinedButton.styleFrom(
                foregroundColor: c.danger,
                side: BorderSide(color: c.danger),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text('Delete Account'),
            ),
          ),
          const Divider(height: 32),
          Row(
            children: [
              Expanded(
                child: Text(
                  'User Listings',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: c.ink,
                  ),
                ),
              ),
              Text(
                '${user.listings.length} ${user.listings.length == 1 ? 'item' : 'items'}',
                style: TextStyle(fontSize: 12, color: c.muted),
              ),
            ],
          ),
          for (final (title, status) in user.listings)
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: c.fill,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: c.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: c.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  status == 'Active'
                      ? _Pill.status(c, _AccountStatus.active)
                      : _Pill(text: status),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _statBox(SwapPalette c, String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: c.fill,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: c.border),
        ),
        child: _LabeledValue(label, value),
      ),
    );
  }
}
