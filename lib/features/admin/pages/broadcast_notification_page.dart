import 'package:material_ui/material_ui.dart';
import '../../../core/theme/swap_colors.dart';

/// Admin "Broadcast Notification" page (tab 4 of [AdminNavWrapper]).
///
/// Lets an admin compose a platform-wide alert:
///  * pick the audience (with estimated reach),
///  * pick the notification type,
///  * write a title + message (with a live push-notification preview),
///  * choose delivery channels (push / in-app inbox / email),
///  * send now or schedule for later.
///
/// Sent and scheduled broadcasts appear under "Recent broadcasts"; scheduled
/// ones can be cancelled from their detail sheet.
///
/// Everything is local UI state for now. When the backend is connected,
/// replace [_sendBroadcast] with an API call and load [_history] from the
/// server.
class BroadcastNotificationPage extends StatefulWidget {
  const BroadcastNotificationPage({super.key});

  @override
  State<BroadcastNotificationPage> createState() =>
      _BroadcastNotificationPageState();
}

// ---------------------------------------------------------------------------
// Data
// ---------------------------------------------------------------------------

enum _Audience {
  allUsers('All users', 'Everyone with a SwapIt account', 24892),
  verifiedTraders('Verified traders', 'Users who passed ID verification', 15310),
  activeTraders('Active traders', 'Made or received an offer in 30 days', 9846),
  newUsers('New users', 'Joined in the last 7 days', 1284);

  final String label;
  final String description;
  final int reach;

  const _Audience(this.label, this.description, this.reach);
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
  push('Push', Icons.notifications_active_outlined),
  inApp('In-app inbox', Icons.inbox_outlined),
  email('Email', Icons.mail_outline_rounded);

  final String label;
  final IconData icon;

  const _Channel(this.label, this.icon);
}

class _BroadcastRecord {
  final String title;
  final String message;
  final _BroadcastType type;
  final _Audience audience;
  final Set<_Channel> channels;

  /// When it was sent, or when it is scheduled to go out.
  final DateTime time;
  final bool scheduled;

  /// Percentage of recipients who opened it (sent broadcasts only).
  final double? openRate;

  const _BroadcastRecord({
    required this.title,
    required this.message,
    required this.type,
    required this.audience,
    required this.channels,
    required this.time,
    required this.scheduled,
    this.openRate,
  });
}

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

String _relativeTime(DateTime time) {
  final diff = DateTime.now().difference(time);
  if (diff.isNegative) {
    final ahead = diff.abs();
    if (ahead.inMinutes < 60) return 'in ${ahead.inMinutes.clamp(1, 59)} min';
    if (ahead.inHours < 24) return 'in ${ahead.inHours}h';
    return 'in ${ahead.inDays}d';
  }
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  return '${diff.inDays}d ago';
}

// ---------------------------------------------------------------------------
// Page
// ---------------------------------------------------------------------------

class _BroadcastNotificationPageState extends State<BroadcastNotificationPage> {
  static const int _titleMax = 60;
  static const int _messageMax = 240;

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _messageController = TextEditingController();

  _Audience _audience = _Audience.allUsers;
  _BroadcastType _type = _BroadcastType.announcement;
  final Set<_Channel> _channels = {_Channel.push, _Channel.inApp};
  bool _scheduleLater = false;
  DateTime? _scheduledFor;
  bool _sending = false;

  late final List<_BroadcastRecord> _history = [
    _BroadcastRecord(
      title: 'Scheduled maintenance tonight',
      message:
          'SwapIt will be unavailable from 2:00 to 3:00 AM while we upgrade our servers.',
      type: _BroadcastType.maintenance,
      audience: _Audience.allUsers,
      channels: {_Channel.push, _Channel.inApp},
      time: DateTime.now().add(const Duration(hours: 5)),
      scheduled: true,
    ),
    _BroadcastRecord(
      title: 'Meet in safe public places',
      message:
          'Always complete swaps in busy public places and never share payment details in chat.',
      type: _BroadcastType.safety,
      audience: _Audience.activeTraders,
      channels: {_Channel.push, _Channel.inApp, _Channel.email},
      time: DateTime.now().subtract(const Duration(days: 2)),
      scheduled: false,
      openRate: 61.4,
    ),
    _BroadcastRecord(
      title: 'Welcome to SwapIt!',
      message:
          'Finish your profile and list your first item to start swapping today.',
      type: _BroadcastType.announcement,
      audience: _Audience.newUsers,
      channels: {_Channel.push, _Channel.inApp},
      time: DateTime.now().subtract(const Duration(days: 6)),
      scheduled: false,
      openRate: 48.9,
    ),
  ];

  @override
  void initState() {
    super.initState();
    // Rebuild so the live preview follows the text fields.
    _titleController.addListener(_onTextChanged);
    _messageController.addListener(_onTextChanged);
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

  /// "Dec 16, 10:05 PM". Formatted by hand so it does not depend on
  /// MaterialLocalizations.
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

  Future<void> _pickSchedule() async {
    final now = DateTime.now();
    final initial = _scheduledFor ?? now.add(const Duration(hours: 1));
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 90)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null || !mounted) return;
    final picked =
        DateTime(date.year, date.month, date.day, time.hour, time.minute);
    if (!picked.isAfter(DateTime.now())) {
      _snack('Pick a time in the future.');
      return;
    }
    setState(() => _scheduledFor = picked);
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_channels.isEmpty) {
      _snack('Choose at least one delivery channel.');
      return;
    }
    if (_scheduleLater) {
      final when = _scheduledFor;
      if (when == null) {
        _snack('Pick a date and time for the broadcast.');
        return;
      }
      if (!when.isAfter(DateTime.now())) {
        _snack('The scheduled time has passed. Pick a new one.');
        return;
      }
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_scheduleLater ? 'Schedule broadcast?' : 'Send broadcast?'),
        content: Text(
          '"${_titleController.text.trim()}" will be sent to '
          '${_fmt(_audience.reach)} ${_audience.label.toLowerCase()} via '
          '${_channels.map((c) => c.label.toLowerCase()).join(', ')}'
          '${_scheduleLater ? ' on ${_formatDateTime(_scheduledFor!)}' : ' right now'}.'
          '${_scheduleLater ? '' : '\n\nThis cannot be undone.'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: SwapColors.ink),
            child: Text(_scheduleLater ? 'Schedule' : 'Send'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _sendBroadcast();
  }

  Future<void> _sendBroadcast() async {
    setState(() => _sending = true);
    // Simulated request until the backend is connected.
    await Future<void>.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;

    final record = _BroadcastRecord(
      title: _titleController.text.trim(),
      message: _messageController.text.trim(),
      type: _type,
      audience: _audience,
      channels: Set.of(_channels),
      time: _scheduleLater ? _scheduledFor! : DateTime.now(),
      scheduled: _scheduleLater,
    );
    final wasScheduled = _scheduleLater;

    // Cleared outside setState: the controller listeners call setState too.
    _titleController.clear();
    _messageController.clear();
    setState(() {
      _sending = false;
      _history.insert(0, record);
      _scheduleLater = false;
      _scheduledFor = null;
    });
    _formKey.currentState?.reset();

    _snack(wasScheduled
        ? 'Broadcast scheduled for ${_formatDateTime(record.time)}'
        : 'Broadcast sent to ${_fmt(record.audience.reach)} users');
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
                  _StatusPill(scheduled: record.scheduled),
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
                '${record.audience.label} · ${_fmt(record.audience.reach)}',
              ),
              _DetailRow(
                'Channels',
                record.channels.map((c) => c.label).join(', '),
              ),
              _DetailRow(
                record.scheduled ? 'Scheduled for' : 'Sent',
                _formatDateTime(record.time),
              ),
              if (record.openRate != null)
                _DetailRow(
                    'Open rate', '${record.openRate!.toStringAsFixed(1)}%'),
              if (record.scheduled) ...[
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: SwapColors.danger,
                      side: const BorderSide(color: SwapColors.border),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      Navigator.pop(ctx);
                      setState(() => _history.remove(record));
                      _snack('Scheduled broadcast cancelled');
                    },
                    child: const Text(
                      'Cancel scheduled broadcast',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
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
            const _AdminHeader(),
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
                      // ---- Title ----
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
                        'Send platform-wide alerts to SwapIt users',
                        style: TextStyle(fontSize: 13, color: SwapColors.muted),
                      ),
                      const SizedBox(height: 20),

                      // ---- Audience ----
                      const _SectionTitle('Audience'),
                      for (final audience in _Audience.values) ...[
                        _AudienceTile(
                          audience: audience,
                          selected: audience == _audience,
                          onTap: () => setState(() => _audience = audience),
                        ),
                        const SizedBox(height: 8),
                      ],
                      const SizedBox(height: 12),

                      // ---- Type ----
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

                      // ---- Content ----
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
                            'Write what users should know...'),
                        validator: (value) {
                          final text = value?.trim() ?? '';
                          if (text.isEmpty) return 'Enter a message';
                          if (text.length < 10) return 'Message is too short';
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),

                      // ---- Channels ----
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
                                fontSize: 12, color: SwapColors.danger),
                          ),
                        ),
                      const SizedBox(height: 20),

                      // ---- Timing ----
                      const _SectionTitle('When'),
                      Row(
                        children: [
                          Expanded(
                            child: _SegmentButton(
                              label: 'Send now',
                              selected: !_scheduleLater,
                              onTap: () =>
                                  setState(() => _scheduleLater = false),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _SegmentButton(
                              label: 'Schedule',
                              selected: _scheduleLater,
                              onTap: () {
                                setState(() => _scheduleLater = true);
                                if (_scheduledFor == null) _pickSchedule();
                              },
                            ),
                          ),
                        ],
                      ),
                      if (_scheduleLater) ...[
                        const SizedBox(height: 10),
                        Material(
                          color: SwapColors.fill,
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: _pickSchedule,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 14),
                              child: Row(
                                children: [
                                  const Icon(Icons.event_outlined,
                                      size: 20, color: SwapColors.ink),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      _scheduledFor == null
                                          ? 'Pick date & time'
                                          : _formatDateTime(_scheduledFor!),
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: _scheduledFor == null
                                            ? SwapColors.subtle
                                            : SwapColors.ink,
                                      ),
                                    ),
                                  ),
                                  const Text(
                                    'Change',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: SwapColors.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),

                      // ---- Preview ----
                      const _SectionTitle('Preview'),
                      _NotificationPreview(
                        type: _type,
                        title: title.isEmpty ? 'Notification title' : title,
                        message: message.isEmpty
                            ? 'Your message will appear here.'
                            : message,
                        isPlaceholder: title.isEmpty && message.isEmpty,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.groups_outlined,
                              size: 15, color: SwapColors.muted),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Estimated reach: ${_fmt(_audience.reach)} users',
                              style: const TextStyle(
                                  fontSize: 12, color: SwapColors.muted),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // ---- Send ----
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
                              : Icon(
                                  _scheduleLater
                                      ? Icons.schedule_send_outlined
                                      : Icons.send_rounded,
                                  size: 18,
                                ),
                          label: Text(
                            _sending
                                ? 'Sending...'
                                : _scheduleLater
                                    ? 'Schedule Broadcast'
                                    : 'Send Broadcast',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),

                      // ---- History ----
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
                                fontSize: 11, color: SwapColors.muted),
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
                                  fontSize: 13, color: SwapColors.muted),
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

// ---------------------------------------------------------------------------
// Widgets
// ---------------------------------------------------------------------------

/// "⇄ SwapIt Admin" bar pinned at the top of the page.
class _AdminHeader extends StatelessWidget {
  const _AdminHeader();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Row(
        children: [
          Icon(Icons.swap_horiz_rounded, size: 22, color: SwapColors.ink),
          SizedBox(width: 6),
          Text(
            'SwapIt Admin',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: SwapColors.ink,
            ),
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

class _AudienceTile extends StatelessWidget {
  final _Audience audience;
  final bool selected;
  final VoidCallback onTap;

  const _AudienceTile({
    required this.audience,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected ? SwapColors.ink : SwapColors.border,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 20,
                color: selected ? SwapColors.ink : SwapColors.subtle,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      audience.label,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: SwapColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      audience.description,
                      style: const TextStyle(
                          fontSize: 11, color: SwapColors.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _fmt(audience.reach),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: SwapColors.ink,
                ),
              ),
            ],
          ),
        ),
      ),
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
    required this.onTap,
    this.showCheck = false,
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

class _SegmentButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? SwapColors.ink : SwapColors.fill,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : SwapColors.inkSoft,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Mimics how the push notification will look on a phone lock screen.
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
            child: const Icon(Icons.swap_horiz_rounded,
                size: 20, color: Colors.white),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'SwapIt',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: SwapColors.muted,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(type.icon, size: 12, color: SwapColors.muted),
                    const SizedBox(width: 3),
                    Text(
                      type.label,
                      style: const TextStyle(
                          fontSize: 11, color: SwapColors.muted),
                    ),
                    const Spacer(),
                    const Text(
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
  final bool scheduled;

  const _StatusPill({required this.scheduled});

  @override
  Widget build(BuildContext context) {
    final color = scheduled ? SwapColors.warning : SwapColors.success;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        scheduled ? 'Scheduled' : 'Sent',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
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
    final details = [
      record.audience.label,
      '${_fmt(record.audience.reach)} users',
      if (record.openRate != null)
        '${record.openRate!.toStringAsFixed(0)}% opened',
    ].join(' · ');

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
                          fontSize: 11, color: SwapColors.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _StatusPill(scheduled: record.scheduled),
                  const SizedBox(height: 4),
                  Text(
                    timeLabel,
                    style: const TextStyle(
                        fontSize: 11, color: SwapColors.subtle),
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
