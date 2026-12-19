import 'package:flutter/material.dart';
import '../../../core/config/supabase_config.dart';
import '../../../core/theme/swap_colors.dart';
import '../../home/models/mock_swap_items.dart';
import '../../home/widgets/swap_item_image.dart';

enum _ReportType {
  listing('Reported Listings'),
  message('Reported Messages');

  final String tabLabel;

  const _ReportType(this.tabLabel);
}

/// One report waiting for an admin decision.
class _Report {
  final String id;
  final String? reportedUserId;
  final _ReportType type;
  final String reason;
  final bool isSevere; // red reason badge instead of grey
  final String reportedHandle;
  final String reporterHandle;
  final String timeAgo;

  /// Listing title, or where the messages were sent.
  final String subject;

  /// One-line explanation shown on the card.
  final String summary;

  /// Longer explanation shown in the inspector.
  final String details;

  // Listing reports only
  final String? estimatedValue;
  final String imageUrl;

  // Message reports only
  final List<String> messages;

  const _Report({
    required this.id,
    this.reportedUserId,
    required this.type,
    required this.reason,
    this.isSevere = false,
    required this.reportedHandle,
    required this.reporterHandle,
    required this.timeAgo,
    required this.subject,
    required this.summary,
    required this.details,
    this.estimatedValue,
    this.imageUrl = '',
    this.messages = const [],
  });
}

// TODO(supabase): load pending rows from a `reports` table instead.
List<_Report> _mockReports() => [
      const _Report(
        id: 'REP-4092',
        type: _ReportType.listing,
        reason: 'Counterfeit / Fake',
        isSevere: true,
        reportedHandle: '@kicks_vault99',
        reporterHandle: '@marcus_v',
        timeAgo: '14m ago',
        subject: 'Archive 2004 Distressed Leather Jacket',
        summary:
            'Stitching and interior care tag do not match authentic seasonal production.',
        details:
            'Listing claims deadstock 2004 runway provenance, but close-up collar label shows modern font kerning and synthetic lining. 3 users flagged this item within 2 hours.',
        estimatedValue: r'$420 est.',
      ),
      _Report(
        id: 'REP-4088',
        type: _ReportType.listing,
        reason: 'Scam / Suspicious',
        reportedHandle: '@metro_drops',
        reporterHandle: '@elena_r',
        timeAgo: '1h ago',
        subject: 'Leica M6 TTL 35mm Film Body',
        summary:
            'Seller requested off-platform wire transfer before shipping swap item.',
        details:
            'The reporter says the owner refused escrow and asked for a wire transfer before shipping the camera.',
        estimatedValue: r'$2,900 est.',
        imageUrl: mockSwapItems.first.imageUrl,
      ),
      const _Report(
        id: 'REP-4085',
        type: _ReportType.message,
        reason: 'Harassment',
        isSevere: true,
        reportedHandle: '@trade_king7',
        reporterHandle: '@maya_r',
        timeAgo: '2h ago',
        subject: 'Chat with @maya_r',
        summary: 'Abusive messages after a swap offer was declined.',
        details:
            'The reporter declined the offer once. The reported user kept sending hostile messages afterwards.',
        messages: [
          'You are wasting my time, just accept it.',
          'Nobody else will ever trade with you.',
        ],
      ),
      const _Report(
        id: 'REP-4079',
        type: _ReportType.message,
        reason: 'Spam',
        reportedHandle: '@quick_flips',
        reporterHandle: '@sora_t',
        timeAgo: '5h ago',
        subject: 'Chat with @sora_t',
        summary: 'Sent the same promotional text several times.',
        details:
            'The reported user is promoting another marketplace and never made a swap offer.',
        messages: [
          'Better deals on my other page, message me there!',
          'Better deals on my other page, message me there!',
        ],
      ),
    ];

/// Admin "Reports & Moderation" tab.
///
/// Lists reported listings and reported chat messages. Tapping a report opens
/// it in the [_ReportInspector] below, where the admin can suspend or delete
/// the reported user, or dismiss the report. All state is local for now.
class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  final _inspectorKey = GlobalKey();
  late final List<_Report> _reports =
      SupabaseConfig.isInitialized ? [] : _mockReports();

  _ReportType _tab = _ReportType.listing;
  String? _selectedId;

  @override
  void initState() {
    super.initState();
    if (SupabaseConfig.isInitialized) {
      _loadReportsFromSupabase();
    }
  }

  Future<void> _loadReportsFromSupabase() async {
    final client = SupabaseConfig.clientOrNull;
    if (client == null) return;
    try {
      final rows = await client
          .from('reports')
          .select('*, listings(estimated_value, image_url)')
          .eq('status', 'pending')
          .order('created_at', ascending: false) as List<dynamic>;

      final loaded = <_Report>[];
      for (final raw in rows) {
        final r = raw as Map<String, dynamic>;
        final listing = r['listings'] as Map<String, dynamic>?;
        final type = (r['report_type'] as String?) == 'message'
            ? _ReportType.message
            : _ReportType.listing;
        final msgList = (r['reported_messages'] as List<dynamic>? ?? const [])
            .map((e) => e.toString())
            .toList();
        final reason = r['reason'] as String? ?? 'Reported';
        final detailsText = (r['details'] as String?)?.isNotEmpty == true
            ? r['details'] as String
            : reason;
        loaded.add(
          _Report(
            id: r['id'].toString(),
            reportedUserId: r['reported_user_id']?.toString(),
            type: type,
            reason: reason,
            isSevere: r['is_severe'] as bool? ?? false,
            reportedHandle: r['reported_handle'] as String? ?? '@user',
            reporterHandle: r['reporter_id']?.toString().substring(0, 6) ?? 'user',
            timeAgo: 'Recent',
            subject: r['subject'] as String? ?? reason,
            summary: detailsText,
            details: detailsText,
            estimatedValue: listing?['estimated_value'] as String?,
            imageUrl: listing?['image_url'] as String? ?? '',
            messages: msgList,
          ),
        );
      }

      if (!mounted) return;
      setState(() {
        _reports
          ..clear()
          ..addAll(loaded);
      });
    } catch (e) {
      debugPrint('Admin load reports skipped: $e');
    }
  }

  List<_Report> get _visibleReports =>
      _reports.where((r) => r.type == _tab).toList();

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Selects [report] and scrolls down to the inspector card.
  void _inspect(_Report report) {
    setState(() => _selectedId = report.id);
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

  Future<bool> _confirm({
    required String title,
    required String body,
    required String action,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: SwapColors.danger),
            child: Text(action),
          ),
        ],
      ),
    );
    return confirmed == true && mounted;
  }

  Future<void> _dismiss(_Report report) async {
    final client = SupabaseConfig.clientOrNull;
    if (client != null) {
      try {
        await client.from('reports').update({'status': 'dismissed'}).eq('id', report.id);
      } catch (e) {
        if (mounted) _snack('Could not dismiss report: $e');
        return;
      }
    }
    if (!mounted) return;
    setState(() => _reports.remove(report));
    _snack('Report ${report.id} dismissed');
  }

  Future<void> _suspendUser(_Report report) async {
    final confirmed = await _confirm(
      title: 'Suspend user?',
      body: '${report.reportedHandle} will not be able to list or swap items. '
          'This also resolves report ${report.id}.',
      action: 'Suspend',
    );
    if (!confirmed) return;

    final client = SupabaseConfig.clientOrNull;
    if (client != null) {
      try {
        final cleanHandle = report.reportedHandle.replaceFirst('@', '');
        if (report.reportedUserId != null) {
          await client
              .from('profiles')
              .update({'account_status': 'suspended'})
              .eq('id', report.reportedUserId!);
        } else if (cleanHandle.isNotEmpty) {
          await client
              .from('profiles')
              .update({'account_status': 'suspended'})
              .ilike('username', cleanHandle);
        }
        await client.from('reports').update({'status': 'resolved'}).eq('id', report.id);
      } catch (e) {
        if (mounted) _snack('Suspend failed: $e');
        return;
      }
    }

    if (!mounted) return;
    setState(() => _reports.remove(report));
    _snack('${report.reportedHandle} was suspended');
  }

  Future<void> _deleteUser(_Report report) async {
    final confirmed = await _confirm(
      title: 'Delete user?',
      body: '${report.reportedHandle} will be permanently removed, and all '
          'reports about them will be closed.',
      action: 'Delete',
    );
    if (!confirmed) return;

    final client = SupabaseConfig.clientOrNull;
    if (client != null) {
      try {
        final cleanHandle = report.reportedHandle.replaceFirst('@', '');
        final targetId = report.reportedUserId ??
            (await client
                    .from('profiles')
                    .select('id')
                    .ilike('username', cleanHandle)
                    .maybeSingle())?['id']
                ?.toString();
        if (targetId != null) {
          await client.from('listings').delete().eq('owner_id', targetId);
          await client.from('profiles').delete().eq('id', targetId);
        }
        await client.from('reports').update({'status': 'resolved'}).eq('id', report.id);
      } catch (e) {
        if (mounted) _snack('Delete failed: $e');
        return;
      }
    }

    if (!mounted) return;
    setState(
      () => _reports
          .removeWhere((r) => r.reportedHandle == report.reportedHandle),
    );
    _snack('${report.reportedHandle} was deleted');
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visibleReports;
    // Falls back to the first report after a tab switch or a resolved report.
    final selected = visible.isEmpty
        ? null
        : visible.firstWhere(
            (r) => r.id == _selectedId,
            orElse: () => visible.first,
          );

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
            tooltip: 'Refresh Reports',
            onPressed: _loadReportsFromSupabase,
            icon: Badge(
              smallSize: 7,
              isLabelVisible: _reports.isNotEmpty,
              backgroundColor: SwapColors.danger,
              child: const Icon(Icons.refresh_rounded),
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
                    'Reports & Moderation',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: SwapColors.ink,
                      letterSpacing: -0.6,
                      height: 1.2,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _Pill(
                  text: '${_reports.length} Pending',
                  background: SwapColors.ink,
                  foreground: Colors.white,
                ),
              ],
            ),
            const SizedBox(height: 14),
            _buildTabs(),
            const SizedBox(height: 14),
            if (visible.isEmpty) _buildEmptyState(),
            for (final report in visible)
              _ReportCard(
                report: report,
                isSelected: report == selected,
                onTap: () => _inspect(report),
              ),
            if (selected != null)
              Padding(
                key: _inspectorKey,
                padding: const EdgeInsets.only(top: 4),
                child: _ReportInspector(
                  report: selected,
                  onSuspend: () => _suspendUser(selected),
                  onDismiss: () => _dismiss(selected),
                  onDelete: () => _deleteUser(selected),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabs() {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: SwapColors.border,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          for (final type in _ReportType.values)
            Expanded(
              child: Semantics(
                selected: type == _tab,
                button: true,
                child: Material(
                  color: type == _tab ? SwapColors.ink : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => setState(() => _tab = type),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 10,
                      ),
                      child: Text(
                        type.tabLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: type == _tab ? Colors.white : SwapColors.muted,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      decoration: _cardDecoration(),
      child: const Column(
        children: [
          Icon(Icons.task_alt_rounded, size: 36, color: SwapColors.subtle),
          SizedBox(height: 10),
          Text(
            'All caught up',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: SwapColors.ink,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'There are no pending reports here.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: SwapColors.muted),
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

class _Pill extends StatelessWidget {
  final String text;
  final Color background;
  final Color foreground;

  const _Pill({
    required this.text,
    required this.background,
    required this.foreground,
  });

  /// Red for severe reasons, grey for the rest.
  factory _Pill.reason(_Report report) => _Pill(
        text: report.reason,
        background:
            report.isSevere ? const Color(0xFFFEE2E2) : SwapColors.border,
        foreground: report.isSevere ? SwapColors.danger : SwapColors.ink,
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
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

class _ReportCard extends StatelessWidget {
  final _Report report;
  final bool isSelected;
  final VoidCallback onTap;

  const _ReportCard({
    required this.report,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: _cardDecoration(highlighted: isSelected),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: _Pill.reason(report),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    report.timeAgo,
                    style:
                        const TextStyle(fontSize: 12, color: SwapColors.muted),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Reported: ${report.reportedHandle}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: SwapColors.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'By: ${report.reporterHandle}',
                    style:
                        const TextStyle(fontSize: 12, color: SwapColors.muted),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: SwapColors.fill,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      report.subject,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: SwapColors.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      report.summary,
                      style: const TextStyle(
                        fontSize: 12,
                        color: SwapColors.muted,
                        height: 1.35,
                      ),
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

/// Full details of the selected report plus the moderation buttons.
class _ReportInspector extends StatelessWidget {
  final _Report report;
  final VoidCallback onSuspend;
  final VoidCallback onDismiss;
  final VoidCallback onDelete;

  const _ReportInspector({
    required this.report,
    required this.onSuspend,
    required this.onDismiss,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'REPORT INSPECTOR • ${report.id}',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: SwapColors.muted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      report.reportedHandle,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: SwapColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _Pill.reason(report),
            ],
          ),
          const Divider(height: 24),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: SwapColors.fill,
              borderRadius: BorderRadius.circular(8),
            ),
            child: report.type == _ReportType.listing
                ? _buildListing()
                : _buildMessages(),
          ),
          const SizedBox(height: 12),
          Text(
            report.details,
            style: const TextStyle(
              fontSize: 13.5,
              color: SwapColors.inkSoft,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onSuspend,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: SwapColors.ink,
                    side: const BorderSide(color: SwapColors.ink),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    shape: shape,
                  ),
                  child: const Text('Suspend User'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextButton(
                  onPressed: onDismiss,
                  style: TextButton.styleFrom(
                    backgroundColor: SwapColors.fill,
                    foregroundColor: SwapColors.ink,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    shape: shape,
                  ),
                  child: const Text('Dismiss Report'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          OutlinedButton(
            onPressed: onDelete,
            style: OutlinedButton.styleFrom(
              foregroundColor: SwapColors.danger,
              side: const BorderSide(color: SwapColors.danger),
              shape: shape,
            ),
            child: const Text('Delete User'),
          ),
        ],
      ),
    );
  }

  Widget _buildListing() {
    return Row(
      children: [
        SwapItemImage(
          imageUrl: report.imageUrl,
          width: 54,
          height: 54,
          borderRadius: BorderRadius.circular(8),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                report.subject,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: SwapColors.ink,
                ),
              ),
              if (report.estimatedValue != null) ...[
                const SizedBox(height: 2),
                Text(
                  report.estimatedValue!,
                  style:
                      const TextStyle(fontSize: 12, color: SwapColors.inkSoft),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// The reported chat messages, shown as bubbles.
  Widget _buildMessages() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          report.subject,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: SwapColors.muted,
          ),
        ),
        for (final message in report.messages)
          Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: SwapColors.border),
            ),
            child: Text(
              message,
              style: const TextStyle(fontSize: 13, color: SwapColors.ink),
            ),
          ),
      ],
    );
  }
}
