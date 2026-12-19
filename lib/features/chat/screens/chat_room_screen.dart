import 'package:flutter/material.dart';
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _scrollToBottom(immediate: true);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final provider = maybeRead<ChatProvider>(context);
    if (_chatProvider != provider) {
      _chatProvider = provider;
      _chatProvider?.setActiveChat(_conversation.id);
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

  Future<void> _submitSelectedMessageReport() async {
    final count = _selectedMessageIds.length;
    if (count == 0) return;

    final listings = maybeRead<ListingsProvider>(context);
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
            style: TextButton.styleFrom(foregroundColor: SwapColors.danger),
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

    final newMsg = ChatMessage(
      id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
      text: text,
      timeLabel: 'Just now',
      isMe: true,
      isRead: false,
    );

    setState(() {
      _conversation = _conversation.copyWith(
        lastMessage: text,
        timeLabel: 'Just now',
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

    final newMsg = ChatMessage(
      id: 'img_${DateTime.now().millisecondsSinceEpoch}',
      text: text,
      timeLabel: 'Just now',
      isMe: true,
      isRead: false,
    );
    setState(() {
      _conversation = _conversation.copyWith(
        lastMessage: 'Sent a photo',
        timeLabel: 'Just now',
        messages: [..._conversation.messages, newMsg],
      );
    });
    _scrollToBottom();
  }

  Future<void> _openProposeOfferSheet() async {
    final listingsProvider = maybeRead<ListingsProvider>(context);
    final activeOwned = (listingsProvider?.myListings ?? const <MyListing>[])
        .where((l) => l.status == ListingStatus.active)
        .map((l) => l.item)
        .toList();

    SwapItem? selectedOffer = activeOwned.isNotEmpty ? activeOwned.first : null;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) => SafeArea(
          top: false,
          child: Padding(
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
                      color: const Color(0xFFE5E7EB),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Send a Swap Offer',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  'Pick one of your items to offer ${_conversation.handle} in exchange for ${_conversation.swapPairLabel}.',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF6B7280),
                  ),
                ),
                const SizedBox(height: 14),
                if (activeOwned.isEmpty) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF9FAFB),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: const Text(
                      'You have no active items listed yet. Create a listing first so you can propose a swap offer!',
                      style: TextStyle(fontSize: 13, color: Color(0xFF4B5563)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF111827),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(sheetCtx);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const CreateListingPage(),
                          ),
                        );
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
                      itemCount: activeOwned.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final item = activeOwned[i];
                        final isSelected = selectedOffer?.id == item.id;
                        return InkWell(
                          onTap: () =>
                              setSheetState(() => selectedOffer = item),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFFF3F4F6)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected
                                    ? const Color(0xFF111827)
                                    : const Color(0xFFE5E7EB),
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                      Text(
                                        item.condition,
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: Color(0xFF6B7280),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  isSelected
                                      ? Icons.check_circle_rounded
                                      : Icons.radio_button_unchecked_rounded,
                                  color: isSelected
                                      ? const Color(0xFF111827)
                                      : const Color(0xFF9CA3AF),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF111827),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: selectedOffer == null
                          ? null
                          : () {
                              Navigator.pop(sheetCtx);
                              _sendSwapProposalOffer(selectedOffer!);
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
        ),
      ),
    );
  }

  Future<void> _sendSwapProposalOffer(SwapItem offeredItem) async {
    final auth = maybeRead<AuthProvider>(context);
    final chatProvider = maybeRead<ChatProvider>(context);
    final pushService = maybeRead<PushNotificationService>(context);
    final targetTitle =
        _conversation.activeOffer?.requestingTitle ?? _conversation.swapPairLabel;
    final targetCond =
        _conversation.activeOffer?.requestingSubtitle ?? 'Listed Condition';

    final offer = SwapOffer(
      id: 'offer_${DateTime.now().millisecondsSinceEpoch}',
      proposedByUserId: auth?.currentUserId,
      isProposedByMeLocal: true,
      offeringTitle: offeredItem.title,
      offeringSubtitle: offeredItem.condition,
      requestingTitle: targetTitle,
      requestingSubtitle: targetCond,
      cashOffsetText: offeredItem.cashOffsetAllowed
          ? 'Cash offset open for trade balance'
          : null,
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

    final proposalMsg = ChatMessage(
      id: 'prop_${DateTime.now().millisecondsSinceEpoch}',
      text: proposalText,
      timeLabel: 'Just now',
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
        timeLabel: 'Just now',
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

    final sysMsg = ChatMessage(
      id: 'sys_${DateTime.now().millisecondsSinceEpoch}',
      text: statusLabel,
      timeLabel: 'Just now',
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
        timeLabel: 'Just now',
        messages: [...updatedMessages, sysMsg],
      );
    });
    _scrollToBottom();
  }

  void _showManageOfferSheet() {
    final activeOffer = _conversation.activeOffer;
    if (activeOffer == null) return;
    final currentUid = maybeRead<AuthProvider>(context)?.currentUserId;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Swap Offer Details',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              _SwapOfferCard(
                offer: activeOffer,
                currentUserId: currentUid,
                onAccept: () {
                  Navigator.pop(sheetContext);
                  _updateOfferStatus(SwapOfferStatus.accepted);
                },
                onDecline: () {
                  Navigator.pop(sheetContext);
                  _updateOfferStatus(SwapOfferStatus.declined);
                },
                onWithdraw: () {
                  Navigator.pop(sheetContext);
                  _updateOfferStatus(SwapOfferStatus.withdrawn);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _scrollToBottom({bool immediate = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final maxExtent = _scrollController.position.maxScrollExtent;
      if (maxExtent <= 0) return;
      if (immediate) {
        _scrollController.jumpTo(maxExtent);
      } else {
        _scrollController.animateTo(
          maxExtent,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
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
        backgroundColor: isBlocked ? const Color(0xFFE5E7EB) : Colors.white,
        appBar: AppBar(
          backgroundColor: isBlocked ? const Color(0xFFF3F4F6) : Colors.white,
          foregroundColor: const Color(0xFF111827),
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
                        color: isBlocked ? SwapColors.muted : SwapColors.ink,
                      ),
                    ),
                    Text(
                      isBlocked ? 'Blocked' : _conversation.swapPairLabel,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF6B7280),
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
                  backgroundColor: const Color(0xFFF3F4F6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.swap_horiz, size: 20),
              ),
            PopupMenuButton<String>(
              tooltip: 'Chat options',
              icon: const Icon(Icons.more_vert_rounded),
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: SwapColors.border),
              ),
              onSelected: (value) {
                if (value == 'report') {
                  _enterReportMode();
                } else if (value == 'block') {
                  _confirmBlockUser();
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem<String>(
                  value: 'report',
                  child: Row(
                    children: [
                      Icon(
                        Icons.flag_outlined,
                        size: 18,
                        color: SwapColors.ink,
                      ),
                      SizedBox(width: 10),
                      Text(
                        'Report Messages',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: SwapColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!isBlocked)
                  const PopupMenuItem<String>(
                    value: 'block',
                    child: Row(
                      children: [
                        Icon(
                          Icons.block_rounded,
                          size: 18,
                          color: SwapColors.danger,
                        ),
                        SizedBox(width: 10),
                        Text(
                          'Block',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: SwapColors.danger,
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
                        if (_conversation.activeOffer != null)
                          _PinnedOfferBar(
                            offer: _conversation.activeOffer!,
                            currentUserId: currentUid,
                            onManageOffer: _showManageOfferSheet,
                          ),
                        Expanded(
                          child: ListView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            itemCount: _conversation.messages.length + 1,
                            itemBuilder: (context, index) {
                              if (index == 0) {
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
                                        color: const Color(0xFFF3F4F6),
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: const Text(
                                        'Today',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Color(0xFF6B7280),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }
                              final msg = _conversation.messages[index - 1];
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
            if (isBlocked)
              _buildBlockedBar()
            else if (_isReportingMode)
              _buildReportSelectionBar()
            else
              _buildInputBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildBlockedBar() {
    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: const BoxDecoration(
          color: Color(0xFFF3F4F6),
          border: Border(top: BorderSide(color: SwapColors.border)),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.block_rounded,
              size: 18,
              color: SwapColors.muted,
            ),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'You have blocked that person. To unblock, go to Settings > Blocked Accounts.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: SwapColors.inkSoft,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReportSelectionBar() {
    final count = _selectedMessageIds.length;
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: SwapColors.border)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              count == 0
                  ? 'Select messages from ${_conversation.handle} to report'
                  : '$count ${count == 1 ? 'message' : 'messages'} selected',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: SwapColors.muted,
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
                        foregroundColor: SwapColors.ink,
                        side: const BorderSide(color: SwapColors.border),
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
                        backgroundColor: SwapColors.danger,
                        disabledBackgroundColor: SwapColors.border,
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

  Widget _buildInputBar() {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFE5E7EB))),
        ),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Propose Swap Offer',
              icon: const Icon(Icons.add, color: Color(0xFF111827)),
              onPressed: _openProposeOfferSheet,
            ),
            IconButton(
              tooltip: 'Attach Photo',
              icon: const Icon(
                Icons.photo_camera_outlined,
                color: Color(0xFF111827),
              ),
              onPressed: _attachAndSendPhoto,
            ),
            Expanded(
              child: TextField(
                controller: _messageController,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _sendMessage(),
                decoration: InputDecoration(
                  hintText: 'Message ${_conversation.handle}...',
                  hintStyle: const TextStyle(
                    fontSize: 13.5,
                    color: Color(0xFF9CA3AF),
                  ),
                  filled: true,
                  fillColor: const Color(0xFFF3F4F6),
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
              backgroundColor: const Color(0xFF111827),
              child: IconButton(
                icon: const Icon(
                  Icons.arrow_upward,
                  size: 18,
                  color: Colors.white,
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

class _PinnedOfferBar extends StatelessWidget {
  final SwapOffer offer;
  final String? currentUserId;
  final VoidCallback onManageOffer;

  const _PinnedOfferBar({
    required this.offer,
    this.currentUserId,
    required this.onManageOffer,
  });

  @override
  Widget build(BuildContext context) {
    final sentByMe = offer.isSentBy(currentUserId);
    final statusLabel = switch (offer.status) {
      SwapOfferStatus.pending =>
        sentByMe ? 'Waiting for response' : 'Offer received · Tap to respond',
      SwapOfferStatus.accepted => 'Swap Accepted',
      SwapOfferStatus.declined => 'Offer Declined',
      SwapOfferStatus.withdrawn => 'Offer Withdrawn',
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: const BoxDecoration(
        color: Color(0xFFF9FAFB),
        border: Border(bottom: BorderSide(color: Color(0xFFE5E7EB))),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sentByMe ? 'YOU OFFER' : 'OFFERED ITEM',
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                    Text(
                      offer.offeringTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Icon(Icons.swap_horiz, size: 20),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'THEIR ITEM',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                    Text(
                      offer.requestingTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.circle, size: 7, color: Color(0xFF111827)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  statusLabel,
                  style: const TextStyle(fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              ElevatedButton(
                onPressed: onManageOffer,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF111827),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(
                  sentByMe ? 'View Offer →' : 'Respond →',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ],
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
    if (message.type == MessageType.escrowNotice) {
      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.verified_user_outlined, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message.text,
                style: const TextStyle(fontSize: 12, height: 1.4),
              ),
            ),
          ],
        ),
      );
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
                  activeColor: SwapColors.ink,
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
              color: isMe ? const Color(0xFF111827) : const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(14),
              border: isSelected
                  ? Border.all(color: SwapColors.ink, width: 1.4)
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
                      color: isMe ? Colors.white : const Color(0xFF111827),
                    ),
                  ),
          ),
          if (message.timeLabel.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              message.timeLabel,
              style: const TextStyle(fontSize: 11, color: Color(0xFF9CA3AF)),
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
              activeColor: SwapColors.ink,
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
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD1D5DB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.swap_horiz, size: 18),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'SWAP PROPOSAL OFFER',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badgeText,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '${offer.offeringTitle} (${offer.offeringSubtitle})  →  ${offer.requestingTitle} (${offer.requestingSubtitle})',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          if (offer.cashOffsetText != null) ...[
            const SizedBox(height: 6),
            Text(
              offer.cashOffsetText!,
              style: const TextStyle(fontSize: 12, color: Color(0xFF4B5563)),
            ),
          ],
          if (canRespond) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onDecline,
                    child: const Text('Decline'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: onAccept,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF111827),
                      foregroundColor: Colors.white,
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
                const Expanded(
                  child: Text(
                    'Waiting for the other trader to accept or decline.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                  ),
                ),
                TextButton(
                  onPressed: onWithdraw,
                  style: TextButton.styleFrom(foregroundColor: SwapColors.danger),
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