import 'package:flutter/material.dart';
import '../../../core/widgets/user_avatar.dart';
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

  @override
  void initState() {
    super.initState();
    _conversation = widget.conversation;
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _sendMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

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
      _messageController.clear();
    });

    _scrollToBottom();
  }

  void _sendSwapProposalOffer() {
    final proposalMsg = ChatMessage(
      id: 'prop_${DateTime.now().millisecondsSinceEpoch}',
      text: 'Sent a swap proposal offer',
      timeLabel: 'Just now',
      isMe: true,
      offer: _conversation.activeOffer,
      type: MessageType.swapProposal,
    );

    setState(() {
      _conversation = _conversation.copyWith(
        lastMessage: 'Sent a swap proposal offer',
        timeLabel: 'Just now',
        messages: [..._conversation.messages, proposalMsg],
      );
    });

    _scrollToBottom();
  }

  void _updateOfferStatus(SwapOfferStatus status) {
    final updatedOffer = _conversation.activeOffer.copyWith(status: status);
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

    final statusLabel = status == SwapOfferStatus.accepted
        ? 'Accepted the swap proposal offer.'
        : 'Declined the swap proposal offer.';

    setState(() {
      _conversation = _conversation.copyWith(
        activeOffer: updatedOffer,
        lastMessage: statusLabel,
        timeLabel: 'Just now',
        messages: [
          ...updatedMessages,
          ChatMessage(
            id: 'sys_${DateTime.now().millisecondsSinceEpoch}',
            text: statusLabel,
            timeLabel: 'Just now',
            isMe: true,
          ),
        ],
      );
    });
  }

  void _showManageOfferSheet() {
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
                'Manage Swap Offer',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              _SwapOfferCard(
                offer: _conversation.activeOffer,
                onAccept: () {
                  Navigator.pop(sheetContext);
                  _updateOfferStatus(SwapOfferStatus.accepted);
                },
                onDecline: () {
                  Navigator.pop(sheetContext);
                  _updateOfferStatus(SwapOfferStatus.declined);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.pop(context, _conversation);
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF111827),
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context, _conversation),
          ),
          titleSpacing: 0,
          title: Row(
            children: [
              UserAvatar(
                imageUrl: _conversation.avatarUrl,
                size: 34,
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _conversation.handle,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '${_conversation.isOnline ? 'Online' : 'Offline'} · Active Swap',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: IconButton(
                tooltip: 'Send Swap Proposal Card',
                onPressed: _sendSwapProposalOffer,
                style: IconButton.styleFrom(
                  backgroundColor: const Color(0xFFF3F4F6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.swap_horiz, size: 20),
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            _PinnedOfferBar(
              offer: _conversation.activeOffer,
              onManageOffer: _showManageOfferSheet,
            ),
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                itemCount: _conversation.messages.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3F4F6),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'Today, October 24',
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
                    onAcceptOffer: () =>
                        _updateOfferStatus(SwapOfferStatus.accepted),
                    onDeclineOffer: () =>
                        _updateOfferStatus(SwapOfferStatus.declined),
                  );
                },
              ),
            ),
            _buildInputBar(),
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
              tooltip: 'Insert Swap Offer Card',
              icon: const Icon(Icons.add, color: Color(0xFF111827)),
              onPressed: _sendSwapProposalOffer,
            ),
            IconButton(
              tooltip: 'Attach Photo',
              icon: const Icon(
                Icons.photo_camera_outlined,
                color: Color(0xFF111827),
              ),
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Photo picker ready.')),
                );
              },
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
  final VoidCallback onManageOffer;

  const _PinnedOfferBar({
    required this.offer,
    required this.onManageOffer,
  });

  @override
  Widget build(BuildContext context) {
    final statusLabel = switch (offer.status) {
      SwapOfferStatus.pending => 'Offer Pending · Escrow Protected',
      SwapOfferStatus.accepted => 'Offer Accepted · Escrow Active',
      SwapOfferStatus.declined => 'Offer Declined',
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
                    const Text(
                      'YOU OFFER',
                      style: TextStyle(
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
                child: const Text(
                  'Manage Offer →',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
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
  final VoidCallback onAcceptOffer;
  final VoidCallback onDeclineOffer;

  const _MessageRow({
    required this.message,
    required this.onAcceptOffer,
    required this.onDeclineOffer,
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
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: _SwapOfferCard(
          offer: message.offer!,
          onAccept: onAcceptOffer,
          onDecline: onDeclineOffer,
        ),
      );
    }

    final isMe = message.isMe;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment:
            isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.74,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isMe ? const Color(0xFF111827) : const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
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
  }
}

class _SwapOfferCard extends StatelessWidget {
  final SwapOffer offer;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  const _SwapOfferCard({
    required this.offer,
    required this.onAccept,
    required this.onDecline,
  });

  @override
  Widget build(BuildContext context) {
    final badgeText = switch (offer.status) {
      SwapOfferStatus.pending => 'PENDING',
      SwapOfferStatus.accepted => 'ACCEPTED',
      SwapOfferStatus.declined => 'DECLINED',
    };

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
          if (offer.status == SwapOfferStatus.pending) ...[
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
          ],
        ],
      ),
    );
  }
}