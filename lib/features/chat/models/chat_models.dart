enum ChatFilter { all, pendingOffers, completedSwaps }

enum SwapOfferStatus { pending, accepted, declined }

enum MessageType { text, swapProposal, escrowNotice }

class SwapOffer {
  final String id;
  final String offeringTitle;
  final String offeringSubtitle;
  final String requestingTitle;
  final String requestingSubtitle;
  final String? cashOffsetText;
  final SwapOfferStatus status;

  const SwapOffer({
    required this.id,
    required this.offeringTitle,
    required this.offeringSubtitle,
    required this.requestingTitle,
    required this.requestingSubtitle,
    this.cashOffsetText,
    this.status = SwapOfferStatus.pending,
  });

  SwapOffer copyWith({SwapOfferStatus? status}) {
    return SwapOffer(
      id: id,
      offeringTitle: offeringTitle,
      offeringSubtitle: offeringSubtitle,
      requestingTitle: requestingTitle,
      requestingSubtitle: requestingSubtitle,
      cashOffsetText: cashOffsetText,
      status: status ?? this.status,
    );
  }
}

class ChatMessage {
  final String id;
  final String text;
  final String timeLabel;
  final bool isMe;
  final bool isRead;
  final MessageType type;
  final SwapOffer? offer;

  const ChatMessage({
    required this.id,
    required this.text,
    required this.timeLabel,
    required this.isMe,
    this.isRead = true,
    this.type = MessageType.text,
    this.offer,
  });
}

class ChatConversation {
  final String id;
  final String displayName;
  final String handle;
  final String? avatarUrl;
  final String statusBadge;
  final String swapPairLabel;
  final String lastMessage;
  final String timeLabel;
  final String itemTag;
  final bool isOnline;
  final bool hasUnread;
  final bool isPendingOffer;
  final bool isCompleted;
  final SwapOffer activeOffer;
  final List<ChatMessage> messages;

  const ChatConversation({
    required this.id,
    required this.displayName,
    required this.handle,
    this.avatarUrl,
    required this.statusBadge,
    required this.swapPairLabel,
    required this.lastMessage,
    required this.timeLabel,
    required this.itemTag,
    required this.isOnline,
    this.hasUnread = false,
    this.isPendingOffer = false,
    this.isCompleted = false,
    required this.activeOffer,
    required this.messages,
  });

  ChatConversation copyWith({
    String? lastMessage,
    String? timeLabel,
    bool? hasUnread,
    SwapOffer? activeOffer,
    List<ChatMessage>? messages,
  }) {
    return ChatConversation(
      id: id,
      displayName: displayName,
      handle: handle,
      avatarUrl: avatarUrl,
      statusBadge: statusBadge,
      swapPairLabel: swapPairLabel,
      lastMessage: lastMessage ?? this.lastMessage,
      timeLabel: timeLabel ?? this.timeLabel,
      itemTag: itemTag,
      isOnline: isOnline,
      hasUnread: hasUnread ?? this.hasUnread,
      isPendingOffer: isPendingOffer,
      isCompleted: isCompleted,
      activeOffer: activeOffer ?? this.activeOffer,
      messages: messages ?? this.messages,
    );
  }
}