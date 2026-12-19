import 'dart:async';

import 'package:flutter/material.dart';
import '../../../core/config/supabase_config.dart';
import '../../../core/theme/swap_colors.dart';
import 'listings_management_page.dart';
import 'reports_page.dart';
import 'user_management_page.dart';
import 'broadcast_notification_page.dart';

/// Admin "Dashboard & Statistics" page (tab 0 of [AdminNavWrapper]).
///
/// Shows platform totals (users, listings, swaps) for a selectable period,
/// a per-category breakdown of listings (active vs. pending approval) and
/// quick-action shortcuts into the other admin sections.
///
/// All numbers come from [_mockStats] for now; once the backend is
/// connected, replace that map with a repository call that returns the same
/// [_PeriodStats] shape.
///
/// [onOpenTab] lets the quick actions switch the bottom-nav tab in
/// [AdminNavWrapper] (1 = Users, 2 = Listings, 3 = Reports, 4 = Broadcast).
/// If it is not provided, the section is pushed as a normal page instead.
class AdminDashboardPage extends StatefulWidget {
  final ValueChanged<int>? onOpenTab;

  const AdminDashboardPage({super.key, this.onOpenTab});

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

// ---------------------------------------------------------------------------
// Data
// ---------------------------------------------------------------------------

enum _StatsPeriod { last30Days, last7Days, allTime }

extension on _StatsPeriod {
  String get label => switch (this) {
        _StatsPeriod.last30Days => '30 Days',
        _StatsPeriod.last7Days => '7 Days',
        _StatsPeriod.allTime => 'All Time',
      };
}

class _CategoryStat {
  final String name;
  final int active;
  final int pending;

  const _CategoryStat(this.name, {required this.active, required this.pending});

  int get total => active + pending;
}

class _PeriodStats {
  final int totalUsers;
  final double? usersGrowth;
  final double? listingsGrowth;
  final int totalSwaps;
  final int completedSwaps;
  final double? swapsGrowth;
  final int pendingVerifications;
  final int openReports;
  final List<_CategoryStat> categories;

  const _PeriodStats({
    required this.totalUsers,
    required this.usersGrowth,
    required this.listingsGrowth,
    required this.totalSwaps,
    required this.completedSwaps,
    required this.swapsGrowth,
    required this.pendingVerifications,
    required this.openReports,
    required this.categories,
  });

  int get activeListings => categories.fold(0, (sum, c) => sum + c.active);
  int get pendingListings => categories.fold(0, (sum, c) => sum + c.pending);
  int get totalListings => activeListings + pendingListings;
}

/// Pending counts are the *current* approval queue, so they are the same
/// in every period; the other numbers change with the selected period.
const Map<_StatsPeriod, _PeriodStats> _mockStats = {
  _StatsPeriod.last30Days: _PeriodStats(
    totalUsers: 24892,
    usersGrowth: 12.4,
    listingsGrowth: 8.1,
    totalSwaps: 9314,
    completedSwaps: 8180,
    swapsGrowth: 15.6,
    pendingVerifications: 42,
    openReports: 12,
    categories: [
      _CategoryStat('Electronics & Cameras', active: 4090, pending: 190),
      _CategoryStat('Fashion & Footwear', active: 3655, pending: 185),
      _CategoryStat('Audio & Music', active: 2495, pending: 115),
      _CategoryStat('Home & Furniture', active: 2085, pending: 105),
      _CategoryStat('Collectibles', active: 1620, pending: 80),
    ],
  ),
  _StatsPeriod.last7Days: _PeriodStats(
    totalUsers: 6105,
    usersGrowth: 3.2,
    listingsGrowth: 2.3,
    totalSwaps: 2276,
    completedSwaps: 1941,
    swapsGrowth: 4.7,
    pendingVerifications: 42,
    openReports: 12,
    categories: [
      _CategoryStat('Electronics & Cameras', active: 1020, pending: 190),
      _CategoryStat('Fashion & Footwear', active: 905, pending: 185),
      _CategoryStat('Audio & Music', active: 610, pending: 115),
      _CategoryStat('Home & Furniture', active: 498, pending: 105),
      _CategoryStat('Collectibles', active: 377, pending: 80),
    ],
  ),
  _StatsPeriod.allTime: _PeriodStats(
    totalUsers: 118430,
    usersGrowth: null,
    listingsGrowth: null,
    totalSwaps: 61872,
    completedSwaps: 55904,
    swapsGrowth: null,
    pendingVerifications: 42,
    openReports: 12,
    categories: [
      _CategoryStat('Electronics & Cameras', active: 21340, pending: 190),
      _CategoryStat('Fashion & Footwear', active: 19615, pending: 185),
      _CategoryStat('Audio & Music', active: 12870, pending: 115),
      _CategoryStat('Home & Furniture', active: 10945, pending: 105),
      _CategoryStat('Collectibles', active: 8412, pending: 80),
    ],
  ),
};

/// 24892 -> "24,892"
String _fmt(int value) {
  final digits = value.abs().toString();
  final buffer = StringBuffer(value < 0 ? '-' : '');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

/// "Updated just now", "Updated 5 min ago", "Updated 2h ago".
String _updatedLabel(DateTime time) {
  final diff = DateTime.now().difference(time);
  if (diff.inMinutes < 1) return 'Updated just now';
  if (diff.inMinutes < 60) return 'Updated ${diff.inMinutes} min ago';
  if (diff.inHours < 24) return 'Updated ${diff.inHours}h ago';
  return 'Updated ${diff.inDays}d ago';
}

// Tab indexes in AdminNavWrapper.
const int _usersTab = 1;
const int _listingsTab = 2;
const int _reportsTab = 3;
const int _broadcastTab = 4;

// ---------------------------------------------------------------------------
// Page
// ---------------------------------------------------------------------------

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  _StatsPeriod _period = _StatsPeriod.last30Days;
  DateTime _lastUpdated = DateTime.now();
  bool _refreshing = false;
  Timer? _ticker;
  Map<_StatsPeriod, _PeriodStats>? _liveStats;

  @override
  void initState() {
    super.initState();
    // Re-render every minute so "Updated x min ago" stays current.
    _ticker = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
    if (SupabaseConfig.isInitialized) {
      _loadFromSupabase();
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  _PeriodStats get _stats {
    if (_liveStats != null) return _liveStats![_period]!;
    if (SupabaseConfig.isInitialized) {
      return const _PeriodStats(
        totalUsers: 0,
        usersGrowth: null,
        listingsGrowth: null,
        totalSwaps: 0,
        completedSwaps: 0,
        swapsGrowth: null,
        pendingVerifications: 0,
        openReports: 0,
        categories: [],
      );
    }
    return _mockStats[_period]!;
  }

  Future<void> _loadFromSupabase() async {
    final client = SupabaseConfig.clientOrNull;
    if (client == null) return;
    try {
      final profiles = await client
          .from('profiles')
          .select('id, created_at, is_verified, account_status') as List<dynamic>;
      final listings = await client
          .from('listings')
          .select('id, category, moderation_status, created_at') as List<dynamic>;
      final chats = await client
          .from('chats')
          .select('id, active_offer, created_at') as List<dynamic>;
      final reports = await client
          .from('reports')
          .select('id')
          .eq('status', 'pending') as List<dynamic>;

      final now = DateTime.now();
      final pendingVerifications = profiles
          .where((p) => (p as Map<String, dynamic>)['account_status'] == 'pending')
          .length;
      final openReports = reports.length;

      _PeriodStats computeForDays(int? days) {
        final cutoff = days == null ? null : now.subtract(Duration(days: days));
        bool inPeriod(dynamic dtRaw) {
          if (cutoff == null) return true;
          final dt = DateTime.tryParse(dtRaw?.toString() ?? '');
          return dt == null || dt.isAfter(cutoff);
        }

        final periodUsers = profiles
            .where((p) => inPeriod((p as Map<String, dynamic>)['created_at']))
            .length;
        final periodChats = chats
            .where((c) => inPeriod((c as Map<String, dynamic>)['created_at']))
            .toList();
        final completedSwaps = periodChats.where((c) {
          final offer =
              (c as Map<String, dynamic>)['active_offer'] as Map<String, dynamic>?;
          return offer?['status'] == 'accepted';
        }).length;

        final catCounts = <String, ({int active, int pending})>{};
        for (final raw in listings) {
          final l = raw as Map<String, dynamic>;
          final mod = l['moderation_status'] as String? ?? 'approved';
          final isPending = mod == 'pending';
          if (!isPending && !inPeriod(l['created_at'])) continue;
          final cat = (l['category'] as String? ?? 'Other').trim();
          final prev = catCounts[cat] ?? (active: 0, pending: 0);
          catCounts[cat] = (
            active: prev.active + (mod == 'approved' ? 1 : 0),
            pending: prev.pending + (isPending ? 1 : 0),
          );
        }

        final catStats = catCounts.entries
            .map(
              (e) => _CategoryStat(
                e.key,
                active: e.value.active,
                pending: e.value.pending,
              ),
            )
            .toList()
          ..sort((a, b) => b.total.compareTo(a.total));

        return _PeriodStats(
          totalUsers: periodUsers,
          usersGrowth: null,
          listingsGrowth: null,
          totalSwaps: periodChats.length,
          completedSwaps: completedSwaps,
          swapsGrowth: null,
          pendingVerifications: pendingVerifications,
          openReports: openReports,
          categories: catStats,
        );
      }

      if (!mounted) return;
      setState(() {
        _liveStats = {
          _StatsPeriod.last30Days: computeForDays(30),
          _StatsPeriod.last7Days: computeForDays(7),
          _StatsPeriod.allTime: computeForDays(null),
        };
        _lastUpdated = DateTime.now();
      });
    } catch (e) {
      debugPrint('Admin dashboard Supabase load skipped: $e');
    }
  }

  Future<void> _refresh() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    if (SupabaseConfig.isInitialized) {
      await _loadFromSupabase();
    } else {
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    if (!mounted) return;
    setState(() {
      _refreshing = false;
      _lastUpdated = DateTime.now();
    });
  }

  void _openSection(int tabIndex) {
    final onOpenTab = widget.onOpenTab;
    if (onOpenTab != null) {
      onOpenTab(tabIndex);
      return;
    }
    final (String title, Widget page) = switch (tabIndex) {
      _usersTab => ('User Management', const UserManagementPage()),
      _listingsTab => ('Listings Management', const ListingsManagementPage()),
      _reportsTab => ('Reports', const ReportsPage()),
      _ => ('Broadcast', const BroadcastNotificationPage()),
    };
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(
            backgroundColor: Colors.white,
            title: Text(title),
          ),
          body: page,
        ),
      ),
    );
  }

  void _showAlerts() {
    final stats = _stats;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (ctx) {
        Widget alert(IconData icon, String title, String subtitle, int tab) {
          return ListTile(
            leading: _IconBox(icon: icon),
            title: Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: SwapColors.ink,
              ),
            ),
            subtitle: Text(
              subtitle,
              style: const TextStyle(fontSize: 12, color: SwapColors.muted),
            ),
            trailing: const Icon(Icons.chevron_right_rounded,
                color: SwapColors.subtle),
            onTap: () {
              Navigator.pop(ctx);
              _openSection(tab);
            },
          );
        }

        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text(
                  'Needs your attention',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: SwapColors.ink,
                  ),
                ),
              ),
              alert(
                Icons.inventory_2_outlined,
                '${_fmt(stats.pendingListings)} listings awaiting approval',
                'Review the approval queue',
                _listingsTab,
              ),
              alert(
                Icons.badge_outlined,
                '${stats.pendingVerifications} ID verifications pending',
                'Verify new traders',
                _usersTab,
              ),
              alert(
                Icons.flag_outlined,
                '${stats.openReports} open reports',
                'Resolve user-submitted reports',
                _reportsTab,
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final stats = _stats;
    final growthCaption =
        _period == _StatsPeriod.allTime ? 'since launch' : 'vs. prior period';

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            _AdminHeader(
              alertCount: 3,
              onAlertsTap: _showAlerts,
            ),
            Expanded(
              child: RefreshIndicator(
                color: SwapColors.ink,
                onRefresh: _refresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  children: [
                    // ---- Title ----
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Admin Dashboard',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: SwapColors.muted,
                                ),
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'Dashboard & Statistics',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: SwapColors.ink,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _updatedLabel(_lastUpdated),
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: SwapColors.subtle,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _CircleButton(
                          tooltip: 'Refresh statistics',
                          onTap: _refresh,
                          child: _refreshing
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: SwapColors.ink,
                                  ),
                                )
                              : const Icon(Icons.refresh_rounded,
                                  size: 20, color: SwapColors.ink),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // ---- Period selector ----
                    Row(
                      children: [
                        for (final period in _StatsPeriod.values) ...[
                          _PeriodChip(
                            label: period.label,
                            selected: period == _period,
                            onTap: () => setState(() => _period = period),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ],
                    ),
                    const SizedBox(height: 16),

                    // ---- Stat cards ----
                    _StatCard(
                      label: 'Total Users',
                      value: _fmt(stats.totalUsers),
                      growth: stats.usersGrowth,
                      footer: Text(
                        growthCaption,
                        style: const TextStyle(
                            fontSize: 11, color: SwapColors.muted),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _StatCard(
                      label: 'Total Listings',
                      value: _fmt(stats.totalListings),
                      growth: stats.listingsGrowth,
                      footer: Row(
                        children: [
                          const Icon(Icons.circle,
                              size: 7, color: SwapColors.ink),
                          const SizedBox(width: 5),
                          Text(
                            'Active: ${_fmt(stats.activeListings)}',
                            style: const TextStyle(
                                fontSize: 11, color: SwapColors.muted),
                          ),
                          const Spacer(),
                          const Icon(Icons.schedule_rounded,
                              size: 12, color: SwapColors.warning),
                          const SizedBox(width: 4),
                          Text(
                            'Pending: ${_fmt(stats.pendingListings)}',
                            style: const TextStyle(
                                fontSize: 11, color: SwapColors.muted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _StatCard(
                      label: 'Total Swaps & Offers',
                      value: _fmt(stats.totalSwaps),
                      growth: stats.swapsGrowth,
                      footer: Row(
                        children: [
                          Expanded(
                            child: _ProgressBar(
                              fraction: stats.totalSwaps == 0
                                  ? 0
                                  : stats.completedSwaps / stats.totalSwaps,
                              color: SwapColors.success,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Completed: ${_fmt(stats.completedSwaps)}',
                            style: const TextStyle(
                                fontSize: 11, color: SwapColors.muted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),

                    // ---- Listings by category ----
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Listings by Category',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: SwapColors.ink,
                            ),
                          ),
                        ),
                        Text(
                          '${_fmt(stats.totalListings)} total',
                          style: const TextStyle(
                              fontSize: 11, color: SwapColors.muted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _CategoryBreakdown(
                      categories: stats.categories,
                      totalListings: stats.totalListings,
                    ),
                    const SizedBox(height: 22),

                    // ---- Quick actions ----
                    const Text(
                      'Quick Actions',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: SwapColors.ink,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _QuickActionTile(
                      icon: Icons.people_outline_rounded,
                      title: 'User Management',
                      subtitle:
                          '${stats.pendingVerifications} pending ID verifications',
                      onTap: () => _openSection(_usersTab),
                    ),
                    const SizedBox(height: 10),
                    _QuickActionTile(
                      icon: Icons.inventory_2_outlined,
                      title: 'Listings Management',
                      subtitle:
                          '${_fmt(stats.pendingListings)} items in approval queue',
                      onTap: () => _openSection(_listingsTab),
                    ),
                    const SizedBox(height: 10),
                    _QuickActionTile(
                      icon: Icons.campaign_outlined,
                      title: 'Broadcast Notifications',
                      subtitle: 'Send platform-wide alerts',
                      onTap: () => _openSection(_broadcastTab),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Widgets
// ---------------------------------------------------------------------------

/// "⇄ SwapIt Admin" bar pinned at the top of the page.
class _AdminHeader extends StatelessWidget {
  final int alertCount;
  final VoidCallback onAlertsTap;

  const _AdminHeader({required this.alertCount, required this.onAlertsTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
      child: Row(
        children: [
          const Icon(Icons.swap_horiz_rounded, size: 22, color: SwapColors.ink),
          const SizedBox(width: 6),
          const Text(
            'SwapIt Admin',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: SwapColors.ink,
            ),
          ),
          const Spacer(),
          IconButton(
            tooltip: 'Alerts',
            onPressed: onAlertsTap,
            icon: Badge(
              isLabelVisible: alertCount > 0,
              backgroundColor: SwapColors.danger,
              smallSize: 8,
              child: const Icon(Icons.notifications_none_rounded,
                  color: SwapColors.ink),
            ),
          ),
        ],
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  final String tooltip;
  final VoidCallback onTap;
  final Widget child;

  const _CircleButton({
    required this.tooltip,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(
          side: BorderSide(color: SwapColors.border),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(width: 38, height: 38, child: Center(child: child)),
        ),
      ),
    );
  }
}

class _PeriodChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _PeriodChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? SwapColors.ink : SwapColors.fill,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : SwapColors.inkSoft,
            ),
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final double? growth;
  final Widget footer;

  const _StatCard({
    required this.label,
    required this.value,
    required this.growth,
    required this.footer,
  });

  @override
  Widget build(BuildContext context) {
    final growth = this.growth;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: SwapColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: SwapColors.muted,
                  ),
                ),
              ),
              if (growth != null) _GrowthChip(growth: growth),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: SwapColors.ink,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: SwapColors.border),
          const SizedBox(height: 10),
          footer,
        ],
      ),
    );
  }
}

class _GrowthChip extends StatelessWidget {
  final double growth;

  const _GrowthChip({required this.growth});

  @override
  Widget build(BuildContext context) {
    final positive = growth >= 0;
    final color = positive ? SwapColors.success : SwapColors.danger;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: SwapColors.fill,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            positive ? Icons.trending_up_rounded : Icons.trending_down_rounded,
            size: 13,
            color: color,
          ),
          const SizedBox(width: 3),
          Text(
            '${positive ? '+' : ''}${growth.toStringAsFixed(1)}%',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  final double fraction;
  final Color color;

  const _ProgressBar({required this.fraction, this.color = SwapColors.ink});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: LinearProgressIndicator(
        value: fraction.clamp(0.0, 1.0),
        minHeight: 5,
        color: color,
        backgroundColor: SwapColors.fill,
      ),
    );
  }
}

class _CategoryBreakdown extends StatelessWidget {
  final List<_CategoryStat> categories;
  final int totalListings;

  const _CategoryBreakdown({
    required this.categories,
    required this.totalListings,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: SwapColors.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < categories.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: SwapColors.border),
            _CategoryRow(
              category: categories[i],
              share: totalListings == 0
                  ? 0
                  : categories[i].total / totalListings,
            ),
          ],
        ],
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  final _CategoryStat category;
  final double share;

  const _CategoryRow({required this.category, required this.share});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  category.name,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: SwapColors.ink,
                  ),
                ),
              ),
              Text(
                _fmt(category.total),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: SwapColors.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _ProgressBar(fraction: share),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                'Active: ${_fmt(category.active)}',
                style: const TextStyle(fontSize: 11, color: SwapColors.muted),
              ),
              const Spacer(),
              Text(
                'Pending: ${_fmt(category.pending)}',
                style: const TextStyle(fontSize: 11, color: SwapColors.muted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _IconBox extends StatelessWidget {
  final IconData icon;

  const _IconBox({required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: SwapColors.fill,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, size: 20, color: SwapColors.ink),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _QuickActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: SwapColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              _IconBox(icon: icon),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: SwapColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                          fontSize: 11, color: SwapColors.muted),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: SwapColors.subtle),
            ],
          ),
        ),
      ),
    );
  }
}
