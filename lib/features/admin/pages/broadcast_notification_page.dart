import 'package:flutter/material.dart';
import '../../../core/config/supabase_config.dart';
import '../../../core/services/push_notification_service.dart';
import '../../../core/state/provider_ext.dart';
import '../../../core/theme/swap_colors.dart';

/// Admin "Broadcast Notification" page (tab 4 of [AdminNavWrapper]).
///
/// Sends immediate platform-wide alerts to all registered SwapIt users over
/// real Push & In-App Inbox channels backed by `broadcast_notifications` and
/// `user_notifications` in Supabase.
class BroadcastNotificationPage extends StatefulWidget {
  const BroadcastNotificationPage({super.key});

  @override
  State<BroadcastNotificationPage> createState() =>
      _BroadcastNotificationPageState();
}

enum _BroadcastType {
  announcement('Announcement', Icons.campaign_outlined),
  maintenance('Maintenance', Icons.build_outlined),
  safety('Safety alert', Icons.shield_outlined),
  promotion('Promotion', Icons.local_offer_outlined);

  final String label;
  final IconData icon;

  const _BroadcastType(this.label, this.icon);
}

enum _Channel {
  push('Push Notification', Icons.notifications_active_outlined),
  inApp('In-app inbox', Icons.inbox_outlined);

  final String label;
  final IconData icon;

  const _Channel(this.label, this.icon);
}

class _BroadcastRecord {
  final String? id;
  final String title;
  final String message;
  final _BroadcastType type;
  final int recipientCount;
  final Set<_Channel> channels;
  final DateTime time;

  const _BroadcastRecord({
    this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.recipientCount,
    required this.channels,
    required this.time,
  });
}

String _fmt(int value) {
  final digits = value.abs().toString();
  final buffer = StringBuffer(value < 0 ? '-' : '');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

String _relativeTime(DateTime time) {
  final diff = DateTime.now().difference(time);
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  return '${diff.inDays}d ago';
}

class _BroadcastNotificationPageState extends State<BroadcastNotificationPage> {
  static const int _titleMax = 60;
  static const int _messageMax = 240;

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _messageController = TextEditingController();

  _BroadcastType _type = _BroadcastType.announcement;
  final Set<_Channel> _channels = {_Channel.push, _Channel.inApp};
  bool _sending = false;
  int _allUsersCount = 0;

  late final List<_BroadcastRecord> _history = SupabaseConfig.isInitialized
      ? []
      : [
          _BroadcastRecord(
            title: 'Meet in safe public places',
            message:
                'Always complete swaps in busy public places and never share payment details in chat.',
            type: _BroadcastType.safety,
            recipientCount: 5,
            channels: const {_Channel.push, _Channel.inApp},
            time: DateTime.now().subtract(const Duration(days: 2)),
          ),
        ];

  @override
  void initState() {
    super.initState();
    _titleController.addListener(_onTextChanged);
    _messageController.addListener(_onTextChanged);
    if (SupabaseConfig.isInitialized) {
      _loadBroadcastsFromSupabase();
    } else {
      _allUsersCount = 5;
    }
  }

  Future<void> _loadBroadcastsFromSupabase() async {
    final client = SupabaseConfig.clientOrNull;
    if (client == null) return;
    try {
      final profileRows = await client.from('profiles').select('id') as List<dynamic>;
      final rows = await client
          .from('broadcast_notifications')
          .select()
          .eq('is_cancelled', false)
          .order('created_at', ascending: false)
          .limit(30) as List<dynamic>;

      final count = profileRows.length;
      final loaded = <_BroadcastRecord>[];
      for (final raw in rows) {
        final r = raw as Map<String, dynamic>;
        final typeStr = r['broadcast_type'] as String? ?? 'announcement';
        final bType = _BroadcastType.values.firstWhere(
          (t) => t.name == typeStr,
          orElse: () => _BroadcastType.announcement,
        );
        final rawCh = (r['channels'] as List<dynamic>? ?? const ['push'])
            .map((e) => e.toString())
            .toSet();
        final chSet = <_Channel>{};
        if (rawCh.contains('push')) chSet.add(_Channel.push);
        if (rawCh.contains('inApp') || rawCh.contains('in_app')) {
          chSet.add(_Channel.inApp);
        }
        if (chSet.isEmpty) chSet.add(_Channel.push);

        loaded.add(
          _BroadcastRecord(
            id: r['id'].toString(),
            title: r['title'] as String? ?? '',
            message: r['message'] as String? ?? '',
            type: bType,
            recipientCount: count,
            channels: chSet,
            time: DateTime.tryParse(r['created_at']?.toString() ?? '') ??
                DateTime.now(),
          ),
        );
      }

      if (!mounted) return;
      setState(() {
        _allUsersCount = count;
        _history
          ..clear()
          ..addAll(loaded);
      });
    } catch (e) {
      debugPrint('Broadcast history load skipped: $e');
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  void _onTextChanged() => setState(() {});

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _formatDateTime(DateTime time) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final hour12 = time.hour % 12 == 0 ? 12 : time.hour % 12;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.hour < 12 ? 'AM' : 'PM';
    return '${months[time.month - 1]} ${time.day}, $hour12:$minute $period';
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_channels.isEmpty) {
      _snack('Choose at least one delivery channel.');
      return;
    }

    final reachText =
        '${_fmt(_allUsersCount)} registered user${_allUsersCount == 1 ? '' : 's'}';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Send broadcast?'),
        content: Text('Deliver "${_titleController.text.trim()}" to $reachText?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Send'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _sendBroadcast();
  }

  Future<void> _sendBroadcast() async {
    setState(() => _sending = true);

    final title = _titleController.text.trim();
    final message = _messageController.text.trim();
    String? insertedId;
    int actualRecipientCount = _allUsersCount;

    final client = SupabaseConfig.clientOrNull;
    if (client != null) {
      try {
        final channelKeys = _channels.map((c) {
          return switch (c) {
            _Channel.push => 'push',
            _Channel.inApp => 'in_app',
          };
        }).toList();

        final row = await client
            .from('broadcast_notifications')
            .insert({
              if (client.auth.currentUser?.id != null)
                'admin_id': client.auth.currentUser!.id,
              'title': title,
              'message': message,
              'broadcast_type': _type.name,
              'audience': 'all_users',
              'channels': channelKeys,
              'is_scheduled': false,
            })
            .select('id')
            .single();
        insertedId = row['id']?.toString();

        final profiles = await client.from('profiles').select('id') as List<dynamic>;
        final targetIds = profiles
            .map((raw) => (raw as Map<String, dynamic>)['id']?.toString())
            .whereType<String>()
            .toList();

        actualRecipientCount = targetIds.length;
        if (targetIds.isNotEmpty) {
          final payload = targetIds
              .map(
                (uid) => {
                  'user_id': uid,
                  'broadcast_id': ?insertedId,
                  'title': title,
                  'body': message,
                },
              )
              .toList();
          await client.from('user_notifications').insert(payload);
        }

        if (mounted) {
          await maybeRead<PushNotificationService>(context)?.showLocalNotification(
            id: insertedId != null ? 'bc_$insertedId' : null,
            title: title,
            body: message,
            type: 'broadcast',
          );
        }
      } catch (e) {
        if (!mounted) return;
        setState(() => _sending = false);
        _snack('Broadcast failed: $e');
        return;
      }
    } else {
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }

    if (!mounted) return;

    final record = _BroadcastRecord(
      id: insertedId,
      title: title,
      message: message,
      type: _type,
      recipientCount: actualRecipientCount,
      channels: Set.of(_channels),
      time: DateTime.now(),
    );

    _titleController.clear();
    _messageController.clear();
    setState(() {
      _sending = false;
      _allUsersCount = actualRecipientCount;
      _history.insert(0, record);
    });
    _formKey.currentState?.reset();

    _snack('Broadcast sent to ${_fmt(actualRecipientCount)} user(s)');
  }

  void _openRecord(_BroadcastRecord record) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _IconBox(icon: record.type.icon),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      record.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: SwapColors.ink,
                      ),
                    ),
                  ),
                  const _StatusPill(),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                record.message,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.4,
                  color: SwapColors.inkSoft,
                ),
              ),
              const SizedBox(height: 16),
              _DetailRow('Type', record.type.label),
              _DetailRow(
                'Audience',
                'All users · ${_fmt(record.recipientCount)}',
              ),
              _DetailRow(
                'Channels',
                record.channels.map((c) => c.label).join(', '),
              ),
              _DetailRow('Sent', _formatDateTime(record.time)),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: color),
        );
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: SwapColors.subtle, fontSize: 14),
      filled: true,
      fillColor: SwapColors.fill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      counterStyle: const TextStyle(fontSize: 11, color: SwapColors.subtle),
      border: border(Colors.transparent),
      enabledBorder: border(Colors.transparent),
      focusedBorder: border(SwapColors.ink),
      errorBorder: border(SwapColors.danger),
      focusedErrorBorder: border(SwapColors.danger),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = _titleController.text.trim();
    final message = _messageController.text.trim();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            _AdminHeader(onRefresh: _loadBroadcastsFromSupabase),
            Expanded(
              child: GestureDetector(
                onTap: () => FocusScope.of(context).unfocus(),
                child: Form(
                  key: _formKey,
                  child: ListView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                    children: [
                      const Text(
                        'Broadcast Notification',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: SwapColors.ink,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Send real-time alerts to all SwapIt users',
                        style: TextStyle(fontSize: 13, color: SwapColors.muted),
                      ),
                      const SizedBox(height: 18),

                      // Audience card (All Users with real live user count)
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: SwapColors.fill,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: SwapColors.border),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.groups_outlined,
                              size: 22,
                              color: SwapColors.ink,
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'All Users',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: SwapColors.ink,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Delivered to everyone with a SwapIt account',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: SwapColors.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              _fmt(_allUsersCount),
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: SwapColors.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      const _SectionTitle('Type'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final type in _BroadcastType.values)
                            _SelectChip(
                              icon: type.icon,
                              label: type.label,
                              selected: type == _type,
                              onTap: () => setState(() => _type = type),
                            ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      const _SectionTitle('Title'),
                      TextFormField(
                        controller: _titleController,
                        maxLength: _titleMax,
                        textInputAction: TextInputAction.next,
                        textCapitalization: TextCapitalization.sentences,
                        decoration:
                            _inputDecoration('e.g. New swap categories are live'),
                        validator: (value) {
                          final text = value?.trim() ?? '';
                          if (text.isEmpty) return 'Enter a title';
                          if (text.length < 4) return 'Title is too short';
                          return null;
                        },
                      ),
                      const SizedBox(height: 8),
                      const _SectionTitle('Message'),
                      TextFormField(
                        controller: _messageController,
                        maxLength: _messageMax,
                        minLines: 4,
                        maxLines: 6,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: _inputDecoration(
                          'Write what users should know...',
                        ),
                        validator: (value) {
                          final text = value?.trim() ?? '';
                          if (text.isEmpty) return 'Enter a message';
                          if (text.length < 10) return 'Message is too short';
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),

                      const _SectionTitle('Delivery channels'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final channel in _Channel.values)
                            _SelectChip(
                              icon: channel.icon,
                              label: channel.label,
                              selected: _channels.contains(channel),
                              showCheck: true,
                              onTap: () => setState(() {
                                if (!_channels.remove(channel)) {
                                  _channels.add(channel);
                                }
                              }),
                            ),
                        ],
                      ),
                      if (_channels.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(top: 6),
                          child: Text(
                            'Choose at least one channel',
                            style: TextStyle(
                              fontSize: 12,
                              color: SwapColors.danger,
                            ),
                          ),
                        ),
                      const SizedBox(height: 20),

                      const _SectionTitle('Preview'),
                      _NotificationPreview(
                        type: _type,
                        title: title.isEmpty ? 'Notification title' : title,
                        message: message.isEmpty
                            ? 'Your message will appear here.'
                            : message,
                        isPlaceholder: title.isEmpty && message.isEmpty,
                      ),
                      const SizedBox(height: 18),

                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: SwapColors.ink,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor:
                                SwapColors.ink.withValues(alpha: 0.6),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: _sending ? null : _submit,
                          icon: _sending
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.send_rounded, size: 18),
                          label: Text(
                            _sending ? 'Sending...' : 'Send Broadcast',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),

                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Recent broadcasts',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: SwapColors.ink,
                              ),
                            ),
                          ),
                          Text(
                            '${_history.length} total',
                            style: const TextStyle(
                              fontSize: 11,
                              color: SwapColors.muted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (_history.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Center(
                            child: Text(
                              'No broadcasts yet',
                              style: TextStyle(
                                fontSize: 13,
                                color: SwapColors.muted,
                              ),
                            ),
                          ),
                        )
                      else
                        for (final record in _history) ...[
                          _HistoryTile(
                            record: record,
                            timeLabel: _relativeTime(record.time),
                            onTap: () => _openRecord(record),
                          ),
                          const SizedBox(height: 8),
                        ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminHeader extends StatelessWidget {
  final VoidCallback onRefresh;

  const _AdminHeader({required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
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
            tooltip: 'Refresh Broadcasts',
            icon: const Icon(Icons.refresh_rounded, size: 20),
            onPressed: onRefresh,
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: SwapColors.inkSoft,
        ),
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

class _SelectChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final bool showCheck;
  final VoidCallback onTap;

  const _SelectChip({
    required this.icon,
    required this.label,
    required this.selected,
    this.showCheck = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? Colors.white : SwapColors.inkSoft;
    return Material(
      color: selected ? SwapColors.ink : SwapColors.fill,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                showCheck && selected ? Icons.check_rounded : icon,
                size: 16,
                color: foreground,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: foreground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotificationPreview extends StatelessWidget {
  final _BroadcastType type;
  final String title;
  final String message;
  final bool isPlaceholder;

  const _NotificationPreview({
    required this.type,
    required this.title,
    required this.message,
    required this.isPlaceholder,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: SwapColors.fill,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: SwapColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: SwapColors.ink,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(type.icon, size: 19, color: Colors.white),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Text(
                      'SwapIt',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: SwapColors.muted,
                      ),
                    ),
                    Spacer(),
                    Text(
                      'now',
                      style: TextStyle(fontSize: 11, color: SwapColors.subtle),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: isPlaceholder ? SwapColors.subtle : SwapColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.35,
                    color:
                        isPlaceholder ? SwapColors.subtle : SwapColors.inkSoft,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: SwapColors.success.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Text(
        'Sent',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: SwapColors.success,
        ),
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  final _BroadcastRecord record;
  final String timeLabel;
  final VoidCallback onTap;

  const _HistoryTile({
    required this.record,
    required this.timeLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final details =
        'All users · ${_fmt(record.recipientCount)} user${record.recipientCount == 1 ? '' : 's'}';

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
              _IconBox(icon: record.type.icon),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: SwapColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      details,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: SwapColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const _StatusPill(),
                  const SizedBox(height: 4),
                  Text(
                    timeLabel,
                    style: const TextStyle(
                      fontSize: 11,
                      color: SwapColors.subtle,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: SwapColors.muted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: SwapColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
