enum ChatFilter { all, pendingOffers, completedSwaps }

enum SwapOfferStatus { pending, accepted, declined, withdrawn }

enum MessageType { text, swapProposal, escrowNotice }

/// Formats a message timestamp cleanly for chat bubbles and the inbox list.
String formatChatTimestamp(DateTime? dt) {
  final local = (dt ?? DateTime.now()).toLocal();
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final msgDay = DateTime(local.year, local.month, local.day);
  final dayDiff = today.difference(msgDay).inDays;

  if (dayDiff == 0) {
    final hour12 = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final mm = local.minute.toString().padLeft(2, '0');
    final period = local.hour >= 12 ? 'PM' : 'AM';
    return '$hour12:$mm $period';
  }
  if (dayDiff == 1) return 'Yesterday';
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  if (local.year == now.year) {
    return '${months[local.month - 1]} ${local.day}';
  }
  final yy = (local.year % 100).toString().padLeft(2, '0');
  return '${local.month}/${local.day}/$yy';
}

class SwapOffer {
  final String id;
  final String? proposedByUserId;
  final bool? isProposedByMeLocal;
  final String offeringTitle;
  final String offeringSubtitle;
  final String requestingTitle;
  final String requestingSubtitle;
  final String? cashOffsetText;
  final SwapOfferStatus status;

  const SwapOffer({
    required this.id,
    this.proposedByUserId,
    this.isProposedByMeLocal,
    required this.offeringTitle,
    required this.offeringSubtitle,
    required this.requestingTitle,
    required this.requestingSubtitle,
    this.cashOffsetText,
    this.status = SwapOfferStatus.pending,
  });

  bool isSentBy(String? currentUserId) {
    if (proposedByUserId != null && currentUserId != null) {
      return proposedByUserId == currentUserId;
    }
    return isProposedByMeLocal ?? false;
  }

  bool canRespond(String? currentUserId) =>
      status == SwapOfferStatus.pending && !isSentBy(currentUserId);

  bool canWithdraw(String? currentUserId) =>
      status == SwapOfferStatus.pending && isSentBy(currentUserId);

  Map<String, dynamic> toMap() => {
        'id': id,
        'proposedByUserId': proposedByUserId,
        'offeringTitle': offeringTitle,
        'offeringSubtitle': offeringSubtitle,
        'requestingTitle': requestingTitle,
        'requestingSubtitle': requestingSubtitle,
        'cashOffsetText': cashOffsetText,
        'status': status.name,
      };

  static SwapOffer? tryFromMap(Map<String, dynamic>? map) {
    if (map == null || map.isEmpty) return null;
    if (!map.containsKey('offeringTitle') && !map.containsKey('requestingTitle')) {
      return null;
    }
    return SwapOffer.fromMap(map);
  }

  factory SwapOffer.fromMap(Map<String, dynamic> map) {
    final statusName = map['status'] as String? ?? 'pending';
    final status = SwapOfferStatus.values.firstWhere(
      (s) => s.name == statusName,
      orElse: () => SwapOfferStatus.pending,
    );
    return SwapOffer(
      id: map['id']?.toString() ?? 'offer',
      proposedByUserId: map['proposedByUserId']?.toString(),
      offeringTitle: map['offeringTitle'] as String? ?? 'Listed Item',
      offeringSubtitle: map['offeringSubtitle'] as String? ?? 'Good Condition',
      requestingTitle: map['requestingTitle'] as String? ?? 'Swap Item',
      requestingSubtitle:
          map['requestingSubtitle'] as String? ?? 'Good Condition',
      cashOffsetText: map['cashOffsetText'] as String?,
      status: status,
    );
  }

  SwapOffer copyWith({
    SwapOfferStatus? status,
    String? proposedByUserId,
    bool? isProposedByMeLocal,
  }) {
    return SwapOffer(
      id: id,
      proposedByUserId: proposedByUserId ?? this.proposedByUserId,
      isProposedByMeLocal: isProposedByMeLocal ?? this.isProposedByMeLocal,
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

  ChatMessage copyWith({bool? isRead}) {
    return ChatMessage(
      id: id,
      text: text,
      timeLabel: timeLabel,
      isMe: isMe,
      isRead: isRead ?? this.isRead,
      type: type,
      offer: offer,
    );
  }
}

class ChatConversation {
  final String id;
  final String? otherUserId;
  final String? listingId;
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
  final int unreadCount;
  final bool isPendingOffer;
  final bool isCompleted;
  final SwapOffer? activeOffer;
  final List<ChatMessage> messages;

  const ChatConversation({
    required this.id,
    this.otherUserId,
    this.listingId,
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
    this.unreadCount = 0,
    this.isPendingOffer = false,
    this.isCompleted = false,
    this.activeOffer,
    required this.messages,
  });

  bool get isLastMessageFromMe =>
      messages.isNotEmpty ? messages.last.isMe : false;

  bool get isLastMessageRead =>
      messages.isNotEmpty ? messages.last.isRead : false;

  ChatConversation copyWith({
    String? otherUserId,
    String? listingId,
    String? statusBadge,
    String? swapPairLabel,
    String? lastMessage,
    String? timeLabel,
    bool? hasUnread,
    int? unreadCount,
    bool? isPendingOffer,
    bool? isCompleted,
    SwapOffer? activeOffer,
    bool clearActiveOffer = false,
    List<ChatMessage>? messages,
  }) {
    return ChatConversation(
      id: id,
      otherUserId: otherUserId ?? this.otherUserId,
      listingId: listingId ?? this.listingId,
      displayName: displayName,
      handle: handle,
      avatarUrl: avatarUrl,
      statusBadge: statusBadge ?? this.statusBadge,
      swapPairLabel: swapPairLabel ?? this.swapPairLabel,
      lastMessage: lastMessage ?? this.lastMessage,
      timeLabel: timeLabel ?? this.timeLabel,
      itemTag: itemTag,
      isOnline: isOnline,
      hasUnread: hasUnread ?? this.hasUnread,
      unreadCount: unreadCount ?? this.unreadCount,
      isPendingOffer: isPendingOffer ?? this.isPendingOffer,
      isCompleted: isCompleted ?? this.isCompleted,
      activeOffer: clearActiveOffer ? null : (activeOffer ?? this.activeOffer),
      messages: messages ?? this.messages,
    );
  }
}