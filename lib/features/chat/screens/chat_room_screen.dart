import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/services/push_notification_service.dart';
import '../../../core/state/auth_provider.dart';
import '../../../core/state/blocked_users_store.dart';
import '../../../core/state/chat_provider.dart';
import '../../../core/state/listings_provider.dart';
import '../../../core/state/provider_ext.dart';
import '../../../core/theme/swap_colors.dart';
import '../../../core/widgets/photo_picker_sheet.dart';
import '../../../core/widgets/report_sheet.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../create_listing/create_listing_page.dart';
import '../../home/models/swap_item.dart';
import '../../home/widgets/swap_item_image.dart';
import '../../profile/models/my_listing.dart';
import '../models/chat_models.dart';

class ChatRoomScreen extends StatefulWidget {
  final ChatConversation conversation;

  const ChatRoomScreen({super.key, required this.conversation});

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  late ChatConversation _conversation;
  ChatProvider? _chatProvider;
  bool _isReportingMode = false;
  final Set<String> _selectedMessageIds = {};
  int _lastMessageCount = 0;

  bool get _isBlocked => BlockedUsersStore.instance.isBlocked(_conversation.handle);

  @override
  void initState() {
    super.initState();
    _conversation = widget.conversation;
    _lastMessageCount = _conversation.messages.length;
    BlockedUsersStore.instance.addListener(_onBlockedChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final provider = maybeRead<ChatProvider>(context);
    if (_chatProvider != provider) {
      _chatProvider = provider;
      final cid = _conversation.id;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _chatProvider?.setActiveChat(cid);
        }
      });
    }
  }

  @override
  void dispose() {
    if (_chatProvider?.activeChatId == _conversation.id) {
      _chatProvider?.setActiveChat(null);
    }
    BlockedUsersStore.instance.removeListener(_onBlockedChanged);
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onBlockedChanged() {
    if (mounted) setState(() {});
  }

  // Turn on message checkboxes mode so user can pick specific messages to report.
  void _enterReportMode() {
    setState(() {
      _isReportingMode = true;
      _selectedMessageIds.clear();
    });
  }

  void _exitReportMode() {
    setState(() {
      _isReportingMode = false;
      _selectedMessageIds.clear();
    });
  }

  void _toggleMessageSelection(String messageId) {
    setState(() {
      if (_selectedMessageIds.contains(messageId)) {
        _selectedMessageIds.remove(messageId);
      } else {
        _selectedMessageIds.add(messageId);
      }
    });
  }

  /// Opens Report Sheet for the checked messages and saves them + the reason to Supabase.
  Future<void> _submitSelectedMessageReport() async {
    final count = _selectedMessageIds.length;
    if (count == 0) return;

    final listings = maybeRead<ListingsProvider>(context);
    // Collect the exact message texts that were checked so Admin can review them.
    final selectedTexts = _conversation.messages
        .where((m) => _selectedMessageIds.contains(m.id))
        .map((m) => m.text)
        .toList();

    final submission = await showReportSheet(
      context,
      title: 'Report Messages',
      subtitle:
          'Why are you reporting ${count == 1 ? 'this message' : 'these $count messages'} from ${_conversation.handle}?',
      reasons: const [
        'Harassment or abusive language',
        'Scam or suspicious off-platform payment',
        'Spam or unsolicited links',
        'Inappropriate content',
        'Impersonation or fake profile',
        'Other',
      ],
      successMessage:
          'Messages reported successfully. Our safety team will review them.',
    );

    if (submission != null && mounted) {
      final rLower = submission.reason.toLowerCase();
      final severe = rLower.contains('harassment') ||
          rLower.contains('scam') ||
          rLower.contains('impersonation');
      await listings?.submitReport(
        reportType: 'message',
        chatId: _conversation.id,
        reportedUserId: _conversation.otherUserId,
        reportedHandle: _conversation.handle,
        reason: submission.reason,
        subject: 'Chat with ${_conversation.handle}',
        details: submission.details,
        isSevere: severe,
        reportedMessages: selectedTexts,
      );
      if (mounted) _exitReportMode();
    }
  }

  Future<void> _confirmBlockUser() async {
    final c = context.swapColors;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Block ${_conversation.displayName}?'),
        content: Text(
          'You will no longer be able to send or receive messages with ${_conversation.handle} in this chat.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: c.danger),
            child: const Text('Block'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      _exitReportMode();
      BlockedUsersStore.instance.blockUser(
        handle: _conversation.handle,
        displayName: _conversation.displayName,
        avatarUrl: _conversation.avatarUrl,
      );
    }
  }

  void _sendMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;
    _messageController.clear();

    final chatProvider = maybeRead<ChatProvider>(context);
    final auth = maybeRead<AuthProvider>(context);
    final pushService = maybeRead<PushNotificationService>(context);

    if (chatProvider != null) {
      chatProvider.sendMessage(
        conversation: _conversation,
        text: text,
        senderName: auth?.currentUser.fullName,
        pushService: pushService,
      );
      _scrollToBottom();
      return;
    }

    final nowLabel = formatChatTimestamp(DateTime.now());
    final newMsg = ChatMessage(
      id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
      text: text,
      timeLabel: nowLabel,
      isMe: true,
      isRead: false,
    );

    setState(() {
      _conversation = _conversation.copyWith(
        lastMessage: text,
        timeLabel: nowLabel,
        messages: [..._conversation.messages, newMsg],
      );
    });
    _scrollToBottom();
  }

  Future<void> _attachAndSendPhoto() async {
    final path = await showPhotoSourceSheet(context);
    if (path == null || !mounted) return;
    final chatProvider = maybeRead<ChatProvider>(context);
    final auth = maybeRead<AuthProvider>(context);
    final pushService = maybeRead<PushNotificationService>(context);
    final uploadedUrl = await chatProvider?.uploadChatAttachment(path);
    final text = uploadedUrl != null && uploadedUrl.isNotEmpty
        ? '[Photo] $uploadedUrl'
        : '[Photo attached]';

    if (!mounted) return;
    if (chatProvider != null) {
      await chatProvider.sendMessage(
        conversation: _conversation,
        text: text,
        displayLastMessage: 'Sent a photo',
        senderName: auth?.currentUser.fullName,
        pushService: pushService,
      );
      _scrollToBottom();
      return;
    }

    final nowLabel = formatChatTimestamp(DateTime.now());
    final newMsg = ChatMessage(
      id: 'img_${DateTime.now().millisecondsSinceEpoch}',
      text: text,
      timeLabel: nowLabel,
      isMe: true,
      isRead: false,
    );
    setState(() {
      _conversation = _conversation.copyWith(
        lastMessage: 'Sent a photo',
        timeLabel: nowLabel,
        messages: [..._conversation.messages, newMsg],
      );
    });
    _scrollToBottom();
  }

  ({String title, String condition}) _resolveTargetItem() {
    final listings = maybeRead<ListingsProvider>(context);
    final listingId = _conversation.listingId;
    if (listingId != null && listingId.isNotEmpty) {
      final item = listings?.findById(listingId);
      if (item != null) {
        return (title: item.title, condition: item.condition);
      }
    }
    final active = _conversation.activeOffer;
    final currentUid = maybeRead<AuthProvider>(context)?.currentUserId;
    if (active != null) {
      final isMine = active.isSentBy(currentUid);
      return (
        title: isMine ? active.requestingTitle : active.offeringTitle,
        condition: isMine ? active.requestingSubtitle : active.offeringSubtitle,
      );
    }
    for (final msg in _conversation.messages.reversed) {
      final offer = msg.offer;
      if (msg.type == MessageType.swapProposal && offer != null) {
        final isMine = offer.isSentBy(currentUid);
        return (
          title: isMine ? offer.requestingTitle : offer.offeringTitle,
          condition:
              isMine ? offer.requestingSubtitle : offer.offeringSubtitle,
        );
      }
    }
    final parts = _conversation.swapPairLabel.split('⇄');
    final fallbackTitle = parts.last.trim();
    return (
      title: fallbackTitle.isEmpty ? 'Listed Item' : fallbackTitle,
      condition: 'Listed Condition',
    );
  }

  Future<void> _openProposeOfferSheet() async {
    final listingsProvider = maybeRead<ListingsProvider>(context);
    final allOwned = listingsProvider?.myListings ?? const <MyListing>[];
    final approvedOwned = allOwned
        .where(
          (l) =>
              l.status == ListingStatus.active &&
              l.moderationStatus == 'approved',
        )
        .map((l) => l.item)
        .toList();
    final pendingCount =
        allOwned.where((l) => l.moderationStatus == 'pending').length;
    final target = _resolveTargetItem();

    final sheetPalette = context.swapColors;
    final result = await showModalBottomSheet<({SwapItem item, String cashTopUp})>(
      context: context,
      isScrollControlled: true,
      backgroundColor: sheetPalette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _ChatOfferSheet(
        otherHandle: _conversation.handle,
        swapPairLabel: target.title,
        activeOwned: approvedOwned,
        pendingCount: pendingCount,
        onCreateListing: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CreateListingPage()),
          );
        },
      ),
    );
    if (!mounted || result == null) return;
    _sendSwapProposalOffer(result.item, cashTopUp: result.cashTopUp);
  }

  Future<void> _sendSwapProposalOffer(
    SwapItem offeredItem, {
    String? cashTopUp,
  }) async {
    final auth = maybeRead<AuthProvider>(context);
    final chatProvider = maybeRead<ChatProvider>(context);
    final pushService = maybeRead<PushNotificationService>(context);
    final target = _resolveTargetItem();
    final targetTitle = target.title;
    final targetCond = target.condition;
    final cleanCash = cashTopUp?.trim() ?? '';

    final offer = SwapOffer(
      id: 'offer_${DateTime.now().millisecondsSinceEpoch}',
      proposedByUserId: auth?.currentUserId,
      isProposedByMeLocal: true,
      offeringTitle: offeredItem.title,
      offeringSubtitle: offeredItem.condition,
      requestingTitle: targetTitle,
      requestingSubtitle: targetCond,
      cashOffsetText: cleanCash.isNotEmpty
          ? '+ $cleanCash EGP cash top-up'
          : (offeredItem.cashOffsetAllowed
              ? 'Cash offset open for trade balance'
              : null),
    );

    final proposalText =
        'Proposed swapping ${offer.offeringTitle} for $targetTitle';

    if (chatProvider != null) {
      await chatProvider.sendMessage(
        conversation: _conversation,
        text: proposalText,
        messageType: 'swap_proposal',
        offer: offer,
        senderName: auth?.currentUser.fullName,
        pushService: pushService,
      );
      _scrollToBottom();
      return;
    }

    final nowLabel = formatChatTimestamp(DateTime.now());
    final proposalMsg = ChatMessage(
      id: 'prop_${DateTime.now().millisecondsSinceEpoch}',
      text: proposalText,
      timeLabel: nowLabel,
      isMe: true,
      offer: offer,
      type: MessageType.swapProposal,
    );

    setState(() {
      _conversation = _conversation.copyWith(
        activeOffer: offer,
        statusBadge: 'Offer Pending',
        swapPairLabel: '${offer.offeringTitle} ⇄ $targetTitle',
        lastMessage: proposalText,
        timeLabel: nowLabel,
        isPendingOffer: true,
        messages: [..._conversation.messages, proposalMsg],
      );
    });
    _scrollToBottom();
  }

  void _updateOfferStatus(SwapOfferStatus status) {
    final currentOffer = _conversation.activeOffer;
    if (currentOffer == null) return;

    final auth = maybeRead<AuthProvider>(context);
    final pushService = maybeRead<PushNotificationService>(context);
    final chatProvider = maybeRead<ChatProvider>(context);

    if (chatProvider != null) {
      chatProvider.respondToOffer(
        conversation: _conversation,
        status: status,
        senderName: auth?.currentUser.fullName,
        pushService: pushService,
      );
      _scrollToBottom();
      return;
    }

    final updatedOffer = currentOffer.copyWith(status: status);
    final updatedMessages = _conversation.messages.map((m) {
      if (m.type == MessageType.swapProposal && m.offer != null) {
        return ChatMessage(
          id: m.id,
          text: m.text,
          timeLabel: m.timeLabel,
          isMe: m.isMe,
          isRead: m.isRead,
          type: m.type,
          offer: m.offer!.copyWith(status: status),
        );
      }
      return m;
    }).toList();

    final statusLabel = switch (status) {
      SwapOfferStatus.accepted => 'Accepted the swap proposal offer.',
      SwapOfferStatus.declined => 'Declined the swap proposal offer.',
      SwapOfferStatus.withdrawn => 'Withdrew the swap proposal offer.',
      SwapOfferStatus.pending => 'Updated the swap proposal offer.',
    };

    final nowLabel = formatChatTimestamp(DateTime.now());
    final sysMsg = ChatMessage(
      id: 'sys_${DateTime.now().millisecondsSinceEpoch}',
      text: statusLabel,
      timeLabel: nowLabel,
      isMe: true,
    );

    setState(() {
      _conversation = _conversation.copyWith(
        activeOffer: status == SwapOfferStatus.withdrawn ? null : updatedOffer,
        clearActiveOffer: status == SwapOfferStatus.withdrawn,
        statusBadge: status == SwapOfferStatus.accepted
            ? 'Swap Accepted'
            : (status == SwapOfferStatus.declined
                ? 'Offer Declined'
                : 'Inquiry'),
        isPendingOffer: false,
        isCompleted: status == SwapOfferStatus.accepted,
        lastMessage: statusLabel,
        timeLabel: nowLabel,
        messages: [...updatedMessages, sysMsg],
      );
    });
    _scrollToBottom();
  }

  void _scrollToBottom({bool immediate = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      if (_scrollController.offset <= 0) return;
      if (immediate) {
        _scrollController.jumpTo(0);
      } else {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    final liveConv = maybeWatch<ChatProvider>(context)?.findById(_conversation.id);
    if (liveConv != null) {
      _conversation = liveConv;
    }
    final currentMsgCount = _conversation.messages.length;
    if (currentMsgCount > _lastMessageCount) {
      _lastMessageCount = currentMsgCount;
      _scrollToBottom();
    } else if (currentMsgCount < _lastMessageCount) {
      _lastMessageCount = currentMsgCount;
    }
    final currentUid = maybeWatch<AuthProvider>(context)?.currentUserId;
    final isBlocked = _isBlocked;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.pop(context, _conversation);
        }
      },
      child: Scaffold(
        backgroundColor: isBlocked ? c.fill : c.background,
        appBar: AppBar(
          backgroundColor: isBlocked ? c.surfaceAlt : c.surface,
          foregroundColor: c.ink,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context, _conversation),
          ),
          titleSpacing: 0,
          title: Row(
            children: [
              Opacity(
                opacity: isBlocked ? 0.55 : 1.0,
                child: UserAvatar(
                  imageUrl: _conversation.avatarUrl,
                  size: 34,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _conversation.handle,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: isBlocked ? c.muted : c.ink,
                      ),
                    ),
                    if (isBlocked)
                      Text(
                        'Blocked',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: c.muted,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            if (!isBlocked && !_isReportingMode)
              IconButton(
                tooltip: 'Propose Swap Offer',
                onPressed: _openProposeOfferSheet,
                style: IconButton.styleFrom(
                  backgroundColor: c.fill,
                  foregroundColor: c.ink,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.swap_horiz, size: 20),
              ),
            PopupMenuButton<String>(
              tooltip: 'Chat options',
              icon: const Icon(Icons.more_vert_rounded),
              color: c.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: c.border),
              ),
              onSelected: (value) {
                if (value == 'report') {
                  _enterReportMode();
                } else if (value == 'block') {
                  _confirmBlockUser();
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem<String>(
                  value: 'report',
                  child: Row(
                    children: [
                      Icon(
                        Icons.flag_outlined,
                        size: 18,
                        color: c.ink,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Report Messages',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: c.ink,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!isBlocked)
                  PopupMenuItem<String>(
                    value: 'block',
                    child: Row(
                      children: [
                        Icon(
                          Icons.block_rounded,
                          size: 18,
                          color: c.danger,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Block',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: c.danger,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 4),
          ],
        ),
        body: Column(
          children: [
            // When blocked: freeze all taps/scrolling, dim opacity, and apply greyscale filter.
            Expanded(
              child: AbsorbPointer(
                absorbing: isBlocked,
                child: Opacity(
                  opacity: isBlocked ? 0.52 : 1.0,
                  child: ColorFiltered(
                    colorFilter: isBlocked
                        ? const ColorFilter.matrix(<double>[
                            0.2126, 0.7152, 0.0722, 0, 0,
                            0.2126, 0.7152, 0.0722, 0, 0,
                            0.2126, 0.7152, 0.0722, 0, 0,
                            0, 0, 0, 1, 0,
                          ])
                        : const ColorFilter.mode(
                            Colors.transparent,
                            BlendMode.dst,
                          ),
                    child: Column(
                      children: [
                        Expanded(
                          child: ListView.builder(
                            controller: _scrollController,
                            reverse: true,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            itemCount: _conversation.messages.length + 1,
                            itemBuilder: (context, index) {
                              if (index == _conversation.messages.length) {
                                return Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 10),
                                  child: Center(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: c.fill,
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        'Today',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: c.muted,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }
                              final msgIndex =
                                  _conversation.messages.length - 1 - index;
                              final msg = _conversation.messages[msgIndex];
                              return _MessageRow(
                                message: msg,
                                currentUserId: currentUid,
                                isReportingMode: _isReportingMode,
                                isSelected:
                                    _selectedMessageIds.contains(msg.id),
                                onToggleSelect: () =>
                                    _toggleMessageSelection(msg.id),
                                onAcceptOffer: () => _updateOfferStatus(
                                  SwapOfferStatus.accepted,
                                ),
                                onDeclineOffer: () => _updateOfferStatus(
                                  SwapOfferStatus.declined,
                                ),
                                onWithdrawOffer: () => _updateOfferStatus(
                                  SwapOfferStatus.withdrawn,
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Bottom bar switches dynamically: Blocked notice OR Report Cancel/Submit OR Normal keyboard.
            if (isBlocked)
              _buildBlockedBar(c)
            else if (_isReportingMode)
              _buildReportSelectionBar(c)
            else
              _buildInputBar(c),
          ],
        ),
      ),
    );
  }

  Widget _buildBlockedBar(SwapPalette c) {
    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          color: c.surfaceAlt,
          border: Border(top: BorderSide(color: c.border)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.block_rounded,
              size: 18,
              color: c.muted,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'You have blocked that person. To unblock, go to Settings > Blocked Accounts.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: c.inkSoft,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReportSelectionBar(SwapPalette c) {
    final count = _selectedMessageIds.length;
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        decoration: BoxDecoration(
          color: c.surface,
          border: Border(top: BorderSide(color: c.border)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              count == 0
                  ? 'Select messages from ${_conversation.handle} to report'
                  : '$count ${count == 1 ? 'message' : 'messages'} selected',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: c.muted,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: OutlinedButton(
                      onPressed: _exitReportMode,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: c.ink,
                        side: BorderSide(color: c.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: ElevatedButton(
                      onPressed:
                          count > 0 ? _submitSelectedMessageReport : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: c.danger,
                        disabledBackgroundColor: c.border,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Report',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputBar(SwapPalette c) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: c.surface,
          border: Border(top: BorderSide(color: c.border)),
        ),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Propose Swap Offer',
              icon: Icon(Icons.add, color: c.ink),
              onPressed: _openProposeOfferSheet,
            ),
            IconButton(
              tooltip: 'Attach Photo',
              icon: Icon(
                Icons.photo_camera_outlined,
                color: c.ink,
              ),
              onPressed: _attachAndSendPhoto,
            ),
            Expanded(
              child: TextField(
                controller: _messageController,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _sendMessage(),
                style: TextStyle(fontSize: 14, color: c.ink),
                decoration: InputDecoration(
                  hintText: 'Message ${_conversation.handle}...',
                  hintStyle: TextStyle(
                    fontSize: 13.5,
                    color: c.subtle,
                  ),
                  filled: true,
                  fillColor: c.fill,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            CircleAvatar(
              radius: 20,
              backgroundColor: c.ink,
              child: IconButton(
                icon: Icon(
                  Icons.arrow_upward,
                  size: 18,
                  color: c.onInk,
                ),
                onPressed: _sendMessage,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageRow extends StatelessWidget {
  final ChatMessage message;
  final String? currentUserId;
  final bool isReportingMode;
  final bool isSelected;
  final VoidCallback onToggleSelect;
  final VoidCallback onAcceptOffer;
  final VoidCallback onDeclineOffer;
  final VoidCallback onWithdrawOffer;

  const _MessageRow({
    required this.message,
    this.currentUserId,
    required this.isReportingMode,
    required this.isSelected,
    required this.onToggleSelect,
    required this.onAcceptOffer,
    required this.onDeclineOffer,
    required this.onWithdrawOffer,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    if (message.type == MessageType.escrowNotice) {
      return const SizedBox.shrink();
    }

    if (message.type == MessageType.swapProposal && message.offer != null) {
      final card = _SwapOfferCard(
        offer: message.offer!,
        currentUserId: currentUserId,
        onAccept: onAcceptOffer,
        onDecline: onDeclineOffer,
        onWithdraw: onWithdrawOffer,
      );
      if (isReportingMode && !message.isMe) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: InkWell(
            onTap: onToggleSelect,
            borderRadius: BorderRadius.circular(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Checkbox(
                  value: isSelected,
                  onChanged: (_) => onToggleSelect(),
                  activeColor: c.ink,
                  checkColor: c.onInk,
                ),
                Expanded(child: card),
              ],
            ),
          ),
        );
      }
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: card,
      );
    }

    // Only show selection checkboxes on messages sent by the OTHER user (!isMe).
    final isMe = message.isMe;
    final showCheckbox = isReportingMode && !isMe;
    final isPhotoMessage = message.text.startsWith('[Photo] ');
    final photoPath =
        isPhotoMessage ? message.text.substring('[Photo] '.length).trim() : '';

    final bubbleColumn = Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Column(
        crossAxisAlignment:
            isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width *
                  (showCheckbox ? 0.65 : 0.74),
            ),
            padding: isPhotoMessage
                ? const EdgeInsets.all(6)
                : const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isMe ? c.ink : c.fill,
              borderRadius: BorderRadius.circular(14),
              border: isSelected
                  ? Border.all(color: c.ink, width: 1.4)
                  : null,
            ),
            child: isPhotoMessage
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SwapItemImage(
                      imageUrl: photoPath,
                      width: 210,
                      height: 170,
                      fit: BoxFit.cover,
                    ),
                  )
                : Text(
                    message.text,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: isMe ? c.onInk : c.ink,
                    ),
                  ),
          ),
          if (message.timeLabel.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              message.timeLabel,
              style: TextStyle(fontSize: 11, color: c.subtle),
            ),
          ],
        ],
      ),
    );

    if (!showCheckbox) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: bubbleColumn,
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onToggleSelect,
        borderRadius: BorderRadius.circular(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Checkbox(
              value: isSelected,
              onChanged: (_) => onToggleSelect(),
              activeColor: c.ink,
              checkColor: c.onInk,
            ),
            Flexible(child: bubbleColumn),
          ],
        ),
      ),
    );
  }
}

class _SwapOfferCard extends StatelessWidget {
  final SwapOffer offer;
  final String? currentUserId;
  final VoidCallback onAccept;
  final VoidCallback onDecline;
  final VoidCallback onWithdraw;

  const _SwapOfferCard({
    required this.offer,
    this.currentUserId,
    required this.onAccept,
    required this.onDecline,
    required this.onWithdraw,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    final badgeText = switch (offer.status) {
      SwapOfferStatus.pending => 'PENDING',
      SwapOfferStatus.accepted => 'ACCEPTED',
      SwapOfferStatus.declined => 'DECLINED',
      SwapOfferStatus.withdrawn => 'WITHDRAWN',
    };
    final canRespond = offer.canRespond(currentUserId);
    final canWithdraw = offer.canWithdraw(currentUserId);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.borderStrong),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.swap_horiz, size: 18, color: c.ink),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'SWAP PROPOSAL OFFER',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: c.ink,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: c.fill,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: c.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '${offer.offeringTitle} (${offer.offeringSubtitle})  →  ${offer.requestingTitle} (${offer.requestingSubtitle})',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: c.ink,
            ),
          ),
          if (offer.cashOffsetText != null) ...[
            const SizedBox(height: 6),
            Text(
              offer.cashOffsetText!,
              style: TextStyle(fontSize: 12, color: c.inkSoft),
            ),
          ],
          if (canRespond) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onDecline,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: c.ink,
                      side: BorderSide(color: c.border),
                    ),
                    child: const Text('Decline'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: onAccept,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: c.ink,
                      foregroundColor: c.onInk,
                    ),
                    child: const Text('Accept Swap'),
                  ),
                ),
              ],
            ),
          ] else if (canWithdraw) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Waiting for the other trader to accept or decline.',
                    style: TextStyle(fontSize: 12, color: c.muted),
                  ),
                ),
                TextButton(
                  onPressed: onWithdraw,
                  style: TextButton.styleFrom(foregroundColor: c.danger),
                  child: const Text('Withdraw'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ChatOfferSheet extends StatefulWidget {
  final String otherHandle;
  final String swapPairLabel;
  final List<SwapItem> activeOwned;
  final int pendingCount;
  final VoidCallback onCreateListing;

  const _ChatOfferSheet({
    required this.otherHandle,
    required this.swapPairLabel,
    required this.activeOwned,
    this.pendingCount = 0,
    required this.onCreateListing,
  });

  @override
  State<_ChatOfferSheet> createState() => _ChatOfferSheetState();
}

class _ChatOfferSheetState extends State<_ChatOfferSheet> {
  final _cashController = TextEditingController();
  late SwapItem? _selectedOffer =
      widget.activeOwned.isNotEmpty ? widget.activeOwned.first : null;

  @override
  void dispose() {
    _cashController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 24,
        ),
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
            Text(
              'Send a Swap Offer',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: c.ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Pick one of your items to offer ${widget.otherHandle} in exchange for ${widget.swapPairLabel}.',
              style: TextStyle(
                fontSize: 13,
                color: c.muted,
              ),
            ),
            const SizedBox(height: 14),
            if (widget.activeOwned.isEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: c.surfaceAlt,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: c.border),
                ),
                child: Text(
                  widget.pendingCount > 0
                      ? 'You have ${widget.pendingCount} listing(s) waiting for admin approval. Pending listings cannot be offered until approved.'
                      : 'You have no approved items listed yet. Create a listing and wait for admin approval before proposing a swap offer.',
                  style: TextStyle(fontSize: 13, color: c.inkSoft),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: c.ink,
                    foregroundColor: c.onInk,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                    widget.onCreateListing();
                  },
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('List an Item'),
                ),
              ),
            ] else ...[
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 240),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: widget.activeOwned.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final item = widget.activeOwned[i];
                    final isSelected = _selectedOffer?.id == item.id;
                    return InkWell(
                      onTap: () => setState(() => _selectedOffer = item),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isSelected ? c.fill : c.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected ? c.ink : c.border,
                            width: isSelected ? 1.4 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            SwapItemImage(
                              imageUrl: item.imageUrl,
                              width: 44,
                              height: 44,
                              fit: BoxFit.cover,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13.5,
                                      color: c.ink,
                                    ),
                                  ),
                                  Text(
                                    item.condition,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: c.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              isSelected
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              color: isSelected ? c.ink : c.subtle,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _cashController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: TextStyle(fontSize: 14, color: c.ink),
                decoration: InputDecoration(
                  labelText: 'Cash top-up (optional)',
                  hintText: 'Amount to add if trading up',
                  prefixText: 'EGP ',
                  filled: true,
                  fillColor: c.surfaceAlt,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: c.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: c.border),
                  ),
                ),
              ),
              const SizedBox(height: 16),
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
                  onPressed: _selectedOffer == null
                      ? null
                      : () {
                          FocusScope.of(context).unfocus();
                          Navigator.pop(context, (
                            item: _selectedOffer!,
                            cashTopUp: _cashController.text.trim(),
                          ));
                        },
                  child: const Text(
                    'Send Swap Offer',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}