import 'package:flutter/material.dart';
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
  final String name;
  final String handle;
  final String email;
  final String? avatarUrl;
  final String joined;
  final int swaps;
  final int activeSwaps;
  final List<(String title, String status)> listings;
  _AccountStatus status;

  _ManagedUser({
    required this.name,
    required this.handle,
    required this.email,
    this.avatarUrl,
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
  final _inspectorKey = GlobalKey();
  final List<_ManagedUser> _users = _mockUsers();

  String _query = '';
  _AccountStatus? _statusFilter; // null = All
  _SwapActivity? _activityFilter; // null = All
  late _ManagedUser? _selected = _users.first;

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

  /// Selects [user] and scrolls down to the inspector card.
  void _inspect(_ManagedUser user) {
    FocusScope.of(context).unfocus();
    setState(() => _selected = user);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _inspectorKey.currentContext;
      if (target == null) return;
      Scrollable.ensureVisible(
        target,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  // TODO(supabase): persist the new status on the `profiles` row.
  void _updateStatus(_ManagedUser user, _AccountStatus status) {
    if (user.status == status) {
      _snack('${user.handle} is already ${status.label.toLowerCase()}');
      return;
    }
    setState(() => user.status = status);
    _snack('${user.handle} is now ${status.label.toLowerCase()}');
  }

  // TODO(supabase): delete the account through a secure server function.
  Future<void> _deleteUser(_ManagedUser user) async {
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
            style: TextButton.styleFrom(foregroundColor: SwapColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _users.remove(user);
      _selected = null;
    });
    _snack('${user.handle} was deleted');
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visibleUsers;
    final selected = _selected;

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        automaticallyImplyLeading: false,
        centerTitle: false,
        titleSpacing: 20,
        title: const Row(
          children: [
            Icon(Icons.swap_horiz_rounded, color: SwapColors.ink),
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
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'User Management',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: SwapColors.ink,
                      letterSpacing: -0.6,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _Pill(text: '${_users.length} Total Users'),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Manage marketplace accounts, moderation status, and swap activity',
              style: TextStyle(
                fontSize: 13.5,
                color: SwapColors.muted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            _buildFilters(),
            const SizedBox(height: 16),
            if (visible.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Text(
                  'No users match your search.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: SwapColors.muted),
                ),
              ),
            for (final user in visible)
              _UserCard(
                user: user,
                isSelected: user == selected,
                onInspect: () => _inspect(user),
              ),
            if (selected != null)
              Padding(
                key: _inspectorKey,
                padding: const EdgeInsets.only(top: 4),
                child: _UserInspector(
                  // New user → fresh state, so the dropdown resets.
                  key: ValueKey(selected.handle),
                  user: selected,
                  onUpdateStatus: (status) => _updateStatus(selected, status),
                  onDelete: () => _deleteUser(selected),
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
            onChanged: (value) => setState(() => _query = value),
            style: const TextStyle(fontSize: 14, color: SwapColors.ink),
            decoration: InputDecoration(
              hintText: 'Search by name, @handle, or email...',
              hintStyle: const TextStyle(fontSize: 14, color: SwapColors.muted),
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
                borderSide: const BorderSide(color: SwapColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: SwapColors.ink),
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

BoxDecoration _cardDecoration({bool highlighted = false}) => BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
        color: highlighted ? SwapColors.ink : SwapColors.border,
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
    return PopupMenuButton<int>(
      tooltip: 'Filter by $name',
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
          color: SwapColors.fill,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: SwapColors.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '$name: ${selected ?? 'All'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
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

/// Small rounded label. Grey by default.
class _Pill extends StatelessWidget {
  final String text;
  final Color background;
  final Color foreground;
  final Color? borderColor;

  const _Pill({
    required this.text,
    this.background = SwapColors.fill,
    this.foreground = SwapColors.ink,
    this.borderColor = SwapColors.border,
  });

  /// Active = black, Suspended = red, Pending = grey.
  factory _Pill.status(_AccountStatus status) => switch (status) {
        _AccountStatus.active => _Pill(
            text: status.label,
            background: SwapColors.ink,
            foreground: Colors.white,
            borderColor: null,
          ),
        _AccountStatus.suspended => _Pill(
            text: status.label,
            background: const Color(0xFFFEE2E2),
            foreground: SwapColors.danger,
            borderColor: null,
          ),
        _AccountStatus.pending => _Pill(text: status.label),
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
        border: borderColor == null ? null : Border.all(color: borderColor!),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: foreground,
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: SwapColors.muted),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: SwapColors.ink,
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
    final count = user.listings.length;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: _cardDecoration(highlighted: isSelected),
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
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: SwapColors.ink,
                      ),
                    ),
                    Text(
                      user.handle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: SwapColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              _Pill.status(user.status),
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
                  backgroundColor: SwapColors.fill,
                  foregroundColor: SwapColors.ink,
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
    final user = widget.user;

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
                  'User Inspector',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: SwapColors.ink,
                  ),
                ),
              ),
              _Pill.status(user.status),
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
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: SwapColors.ink,
                      ),
                    ),
                    Text(
                      '${user.handle}\n${user.email}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: SwapColors.muted,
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
              _statBox('Joined', user.joined),
              const SizedBox(width: 8),
              _statBox('Listings', '${user.listings.length}'),
              const SizedBox(width: 8),
              _statBox('Swaps', '${user.swaps} / ${user.activeSwaps}'),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            'Account Status Control',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: SwapColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: SwapColors.fill,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: SwapColors.border),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<_AccountStatus>(
                value: _draftStatus,
                isExpanded: true,
                icon: const Icon(Icons.keyboard_arrow_down_rounded),
                style: const TextStyle(fontSize: 14, color: SwapColors.ink),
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
              style: ElevatedButton.styleFrom(backgroundColor: SwapColors.ink),
              child: const Text('Update Status'),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 44,
            child: OutlinedButton(
              onPressed: widget.onDelete,
              style: OutlinedButton.styleFrom(
                foregroundColor: SwapColors.danger,
                side: const BorderSide(color: SwapColors.danger),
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
              const Expanded(
                child: Text(
                  'User Listings',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: SwapColors.ink,
                  ),
                ),
              ),
              Text(
                '${user.listings.length} ${user.listings.length == 1 ? 'item' : 'items'}',
                style: const TextStyle(fontSize: 12, color: SwapColors.muted),
              ),
            ],
          ),
          for (final (title, status) in user.listings)
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: SwapColors.fill,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: SwapColors.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: SwapColors.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  status == 'Active'
                      ? _Pill.status(_AccountStatus.active)
                      : _Pill(text: status),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _statBox(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: SwapColors.fill,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: SwapColors.border),
        ),
        child: _LabeledValue(label, value),
      ),
    );
  }
}
