import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../features/chat/data/mock_chat_data.dart';
import '../../features/chat/models/chat_models.dart';
import '../../features/home/models/swap_item.dart';
import '../config/supabase_config.dart';
import '../services/push_notification_service.dart';

/// Shared state for Chat Inbox, Chat Room threads, and Swap Proposals
/// backed by Supabase Realtime & Postgres (zero duplicate messages).
class ChatProvider extends ChangeNotifier {
  static final RegExp _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  final List<ChatConversation> _conversations;
  RealtimeChannel? _realtimeChannel;
  PushNotificationService? _pushService;
  String? _activeChatId;
  bool _isLoading = false;
  String? _errorMessage;

  ChatProvider({bool? seedWithMockData})
      : _conversations = (seedWithMockData ?? !SupabaseConfig.isInitialized)
            ? List<ChatConversation>.from(initialConversations)
            : [];

  List<ChatConversation> get conversations => List.unmodifiable(_conversations);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get activeChatId => _activeChatId;
  String? get currentUserId => SupabaseConfig.clientOrNull?.auth.currentUser?.id;

  /// Number of chats that currently have at least one unread incoming message.
  int get unreadChatsCount => _conversations
      .where((c) => c.unreadCount > 0 || c.hasUnread)
      .length;

  /// Number of accepted / completed swap conversations.
  int get completedSwapsCount =>
      _conversations.where((c) => c.isCompleted).length;

  /// Total number of unseen incoming messages across all chats.
  int get totalUnreadMessages => _conversations.fold<int>(
        0,
        (sum, c) =>
            sum + (c.unreadCount > 0 ? c.unreadCount : (c.hasUnread ? 1 : 0)),
      );

  void attachPushService(PushNotificationService? service) {
    _pushService = service;
    if (_activeChatId != null) {
      _pushService?.setActiveChatPeer(findById(_activeChatId!)?.displayName);
    }
  }

  void setActiveChat(String? chatId) {
    _activeChatId = chatId;
    final conv = chatId != null ? findById(chatId) : null;
    _pushService?.setActiveChatPeer(conv?.displayName);
    if (chatId != null) {
      markAsRead(chatId);
    }
  }

  ChatConversation? findById(String chatId) {
    final idx = _conversations.indexWhere((c) => c.id == chatId);
    return idx != -1 ? _conversations[idx] : null;
  }

  ChatConversation? findBySenderName(String senderName) {
    final needle = senderName.trim().toLowerCase();
    if (needle.isEmpty) return null;
    for (final c in _conversations) {
      final cleanHandle = c.handle.replaceFirst('@', '').toLowerCase();
      if (c.displayName.toLowerCase() == needle ||
          c.handle.toLowerCase() == needle ||
          cleanHandle == needle) {
        return c;
      }
    }
    return null;
  }

  /// Loads real conversations & messages for the authenticated user from Supabase.
  Future<void> loadFromSupabase() async {
    final client = SupabaseConfig.clientOrNull;
    final uid = client?.auth.currentUser?.id;
    if (client == null) return;

    if (uid == null) {
      _realtimeChannel?.unsubscribe();
      _realtimeChannel = null;
      _conversations.clear();
      notifyListeners();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final chatRows = await client
          .from('chats')
          .select()
          .or('user_one_id.eq.$uid,user_two_id.eq.$uid')
          .order('last_message_at', ascending: false) as List<dynamic>;

      if (chatRows.isEmpty) {
        _conversations.clear();
        _subscribeRealtime(client, uid);
        return;
      }

      final otherUserIds = <String>{};
      final chatIds = <String>[];
      for (final raw in chatRows) {
        final row = raw as Map<String, dynamic>;
        final id = row['id'].toString();
        chatIds.add(id);
        final u1 = row['user_one_id']?.toString() ?? '';
        final u2 = row['user_two_id']?.toString() ?? '';
        final other = u1 == uid ? u2 : u1;
        if (other.isNotEmpty) otherUserIds.add(other);
      }

      final profilesById = <String, Map<String, dynamic>>{};
      if (otherUserIds.isNotEmpty) {
        final profileRows = await client
            .from('profiles')
            .select('id, full_name, username, avatar_url')
            .inFilter('id', otherUserIds.toList()) as List<dynamic>;
        for (final raw in profileRows) {
          final p = raw as Map<String, dynamic>;
          profilesById[p['id'].toString()] = p;
        }
      }

      final msgRows = await client
          .from('chat_messages')
          .select()
          .inFilter('chat_id', chatIds)
          .order('created_at', ascending: true) as List<dynamic>;

      final msgsByChat = <String, List<ChatMessage>>{};
      final unreadByChat = <String, int>{};
      for (final raw in msgRows) {
        final m = raw as Map<String, dynamic>;
        final chatId = m['chat_id'].toString();
        final parsed = _mapMessageRow(m, uid);
        msgsByChat.putIfAbsent(chatId, () => []).add(parsed);
        if (!parsed.isMe && !parsed.isRead) {
          unreadByChat[chatId] = (unreadByChat[chatId] ?? 0) + 1;
        }
      }

      final loaded = <ChatConversation>[];
      for (final raw in chatRows) {
        final row = raw as Map<String, dynamic>;
        final chatId = row['id'].toString();
        final u1 = row['user_one_id']?.toString() ?? '';
        final u2 = row['user_two_id']?.toString() ?? '';
        final otherId = u1 == uid ? u2 : u1;
        final profile = profilesById[otherId];
        final rawUsername = profile?['username'] as String? ?? 'trader';
        final handle =
            rawUsername.startsWith('@') ? rawUsername : '@$rawUsername';
        final displayName = (profile?['full_name'] as String?)?.isNotEmpty == true
            ? profile!['full_name'] as String
            : handle;

        final offerMap = row['active_offer'] as Map<String, dynamic>?;
        final activeOffer = SwapOffer.tryFromMap(offerMap);
        final statusText = row['status_badge'] as String? ?? 'Chat';
        final hasActiveOffer = activeOffer != null &&
            activeOffer.status != SwapOfferStatus.withdrawn;
        final isCompleted = activeOffer?.status == SwapOfferStatus.accepted ||
            statusText.toLowerCase().contains('accepted');

        final unread = _activeChatId == chatId ? 0 : (unreadByChat[chatId] ?? 0);
        final msgs = msgsByChat[chatId] ?? const <ChatMessage>[];
        final lastMsg = msgs.isNotEmpty ? msgs.last : null;
        final lastTimeLabel = lastMsg != null
            ? lastMsg.timeLabel
            : _formatTime(
                DateTime.tryParse(row['last_message_at'] as String? ?? ''),
              );

        loaded.add(
          ChatConversation(
            id: chatId,
            otherUserId: otherId,
            listingId: row['listing_id']?.toString(),
            displayName: displayName,
            handle: handle,
            avatarUrl: profile?['avatar_url'] as String?,
            statusBadge: !hasActiveOffer
                ? 'Inquiry'
                : (activeOffer.status == SwapOfferStatus.accepted
                    ? 'Swap Accepted'
                    : (activeOffer.status == SwapOfferStatus.declined
                        ? 'Offer Declined'
                        : 'Offer Pending')),
            swapPairLabel: row['swap_pair_label'] as String? ??
                (activeOffer != null
                    ? '${activeOffer.offeringTitle} ⇄ ${activeOffer.requestingTitle}'
                    : 'Item Inquiry'),
            lastMessage: row['last_message'] as String? ?? '',
            timeLabel: lastTimeLabel,
            itemTag: (row['item_tag'] as String? ?? 'SWAP').toUpperCase(),
            isOnline: false,
            hasUnread: unread > 0,
            unreadCount: unread,
            isPendingOffer:
                hasActiveOffer && activeOffer.status == SwapOfferStatus.pending,
            isCompleted: isCompleted,
            activeOffer: hasActiveOffer ? activeOffer : null,
            messages: msgs,
          ),
        );
      }

      _conversations
        ..clear()
        ..addAll(loaded);
      _subscribeRealtime(client, uid);
    } catch (e) {
      _errorMessage = 'Failed to load chats: $e';
      debugPrint(_errorMessage);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _subscribeRealtime(SupabaseClient client, String uid) {
    _realtimeChannel?.unsubscribe();
    final channel = client.channel('swapit_chats_$uid');

    channel.onPostgresChanges(
      event: PostgresChangeEvent.insert,
      schema: 'public',
      table: 'chat_messages',
      callback: (payload) {
        final row = payload.newRecord;
        final chatId = row['chat_id']?.toString() ?? '';
        final msgId = row['id']?.toString() ?? '';
        final convIdx = _conversations.indexWhere((c) => c.id == chatId);
        if (convIdx == -1) {
          loadFromSupabase();
          return;
        }
        final conv = _conversations[convIdx];
        if (conv.messages.any((m) => m.id == msgId)) return;

        final parsed = _mapMessageRow(row, uid);

        // Deduplicate optimistic local message sent by current user:
        // if an in-flight temp_ message matches our own newly inserted row, swap IDs in-place!
        final updatedMsgs = List<ChatMessage>.from(conv.messages);
        final tempIdx = parsed.isMe
            ? updatedMsgs.indexWhere(
                (m) =>
                    m.id.startsWith('temp_') &&
                    m.isMe &&
                    m.text == parsed.text,
              )
            : -1;

        if (tempIdx != -1) {
          updatedMsgs[tempIdx] = parsed;
        } else {
          updatedMsgs.add(parsed);
        }

        final isCurrentlyOpen = conv.id == _activeChatId;
        final isIncomingUnseen = !parsed.isMe && !isCurrentlyOpen;
        final nextUnread = isCurrentlyOpen
            ? 0
            : (parsed.isMe ? conv.unreadCount : conv.unreadCount + 1);
        final previewBody =
            parsed.text.startsWith('[Photo]') ? 'Sent a photo' : parsed.text;

        final updated = conv.copyWith(
          lastMessage: previewBody,
          timeLabel: parsed.timeLabel,
          hasUnread: nextUnread > 0,
          unreadCount: nextUnread,
          messages: updatedMsgs,
        );
        _conversations.removeAt(convIdx);
        _conversations.insert(0, updated);
        notifyListeners();

        if (!parsed.isMe && isCurrentlyOpen && _uuidRegex.hasMatch(msgId)) {
          client
              .from('chat_messages')
              .update({'is_read': true})
              .eq('id', msgId)
              .catchError((_) {});
        } else if (isIncomingUnseen) {
          _pushService?.showLocalNotification(
            id: 'msg_$msgId',
            title: 'New message from ${conv.displayName}',
            body: previewBody,
            type: 'message',
            chatId: conv.id,
          );
        }
      },
    );

    channel.onPostgresChanges(
      event: PostgresChangeEvent.update,
      schema: 'public',
      table: 'chat_messages',
      callback: (payload) {
        final row = payload.newRecord;
        final chatId = row['chat_id']?.toString() ?? '';
        final msgId = row['id']?.toString() ?? '';
        final isRead = row['is_read'] as bool? ?? false;
        if (!isRead || chatId.isEmpty || msgId.isEmpty) return;

        final convIdx = _conversations.indexWhere((c) => c.id == chatId);
        if (convIdx == -1) return;
        final conv = _conversations[convIdx];
        final mIdx = conv.messages.indexWhere((m) => m.id == msgId);
        if (mIdx == -1 || conv.messages[mIdx].isRead == isRead) return;

        final updatedMsgs = List<ChatMessage>.from(conv.messages);
        updatedMsgs[mIdx] = updatedMsgs[mIdx].copyWith(isRead: true);
        _conversations[convIdx] = conv.copyWith(messages: updatedMsgs);
        notifyListeners();
      },
    );

    channel.onPostgresChanges(
      event: PostgresChangeEvent.update,
      schema: 'public',
      table: 'chats',
      callback: (payload) {
        final row = payload.newRecord;
        final chatId = row['id']?.toString() ?? '';
        final convIdx = _conversations.indexWhere((c) => c.id == chatId);
        if (convIdx == -1) return;
        final offerMap = row['active_offer'] as Map<String, dynamic>?;
        final updatedOffer = SwapOffer.tryFromMap(offerMap);
        final active = updatedOffer != null &&
            updatedOffer.status != SwapOfferStatus.withdrawn;

        final syncedMsgs = active
            ? _conversations[convIdx].messages.map((m) {
                if (m.type == MessageType.swapProposal && m.offer != null) {
                  return ChatMessage(
                    id: m.id,
                    text: m.text,
                    timeLabel: m.timeLabel,
                    isMe: m.isMe,
                    isRead: m.isRead,
                    type: m.type,
                    offer: m.offer!.copyWith(status: updatedOffer.status),
                  );
                }
                return m;
              }).toList()
            : _conversations[convIdx].messages;

        _conversations[convIdx] = _conversations[convIdx].copyWith(
          activeOffer: active ? updatedOffer : null,
          clearActiveOffer: !active,
          swapPairLabel: row['swap_pair_label'] as String?,
          statusBadge: row['status_badge'] as String?,
          isPendingOffer:
              active && updatedOffer.status == SwapOfferStatus.pending,
          isCompleted:
              active && updatedOffer.status == SwapOfferStatus.accepted,
          messages: syncedMsgs,
        );
        notifyListeners();
      },
    );

    channel.subscribe();
    _realtimeChannel = channel;
  }

  ChatMessage _mapMessageRow(Map<String, dynamic> row, String currentUid) {
    final typeStr = row['message_type'] as String? ?? 'text';
    final msgType = switch (typeStr) {
      'swap_proposal' => MessageType.swapProposal,
      'escrow_notice' => MessageType.escrowNotice,
      _ => MessageType.text,
    };
    final offerMap = row['offer'] as Map<String, dynamic>?;
    return ChatMessage(
      id: row['id'].toString(),
      text: row['text'] as String? ?? '',
      timeLabel: _formatTime(
        DateTime.tryParse(row['created_at'] as String? ?? ''),
      ),
      isMe: row['sender_id']?.toString() == currentUid,
      isRead: row['is_read'] as bool? ?? true,
      type: msgType,
      offer: offerMap != null ? SwapOffer.fromMap(offerMap) : null,
    );
  }

  String _formatTime(DateTime? dt) => formatChatTimestamp(dt);

  void updateConversation(ChatConversation updated) {
    final index = _conversations.indexWhere((c) => c.id == updated.id);
    if (index != -1) {
      _conversations[index] = updated.copyWith(hasUnread: false);
    } else {
      _conversations.insert(0, updated);
    }
    notifyListeners();

    final client = SupabaseConfig.clientOrNull;
    final userId = client?.auth.currentUser?.id;
    if (client == null || userId == null || !_uuidRegex.hasMatch(updated.id)) {
      return;
    }

    client.from('chats').update({
      'last_message': updated.lastMessage,
      'last_message_at': DateTime.now().toIso8601String(),
      'status_badge': updated.statusBadge,
      'swap_pair_label': updated.swapPairLabel,
      'active_offer': updated.activeOffer?.toMap() ?? const <String, dynamic>{},
    }).eq('id', updated.id).catchError((e) {
      debugPrint('Supabase chat update skipped: $e');
    });
  }

  /// Sends a text or media message cleanly with single-delivery guarantee (zero duplicates).
  Future<void> sendMessage({
    required ChatConversation conversation,
    required String text,
    String? displayLastMessage,
    String messageType = 'text',
    SwapOffer? offer,
    String? senderName,
    PushNotificationService? pushService,
  }) async {
    final tempId = 'temp_${DateTime.now().microsecondsSinceEpoch}';
    final nowLabel = _formatTime(DateTime.now());
    final tempMsg = ChatMessage(
      id: tempId,
      text: text,
      timeLabel: nowLabel,
      isMe: true,
      isRead: false,
      type: switch (messageType) {
        'swap_proposal' => MessageType.swapProposal,
        'escrow_notice' => MessageType.escrowNotice,
        _ => MessageType.text,
      },
      offer: offer,
    );

    final lastMsgPreview = displayLastMessage ?? text;
    final idx = _conversations.indexWhere((c) => c.id == conversation.id);
    final base = idx != -1 ? _conversations[idx] : conversation;

    final updated = base.copyWith(
      lastMessage: lastMsgPreview,
      timeLabel: nowLabel,
      hasUnread: false,
      activeOffer: offer ?? base.activeOffer,
      swapPairLabel: offer != null
          ? '${offer.offeringTitle} ⇄ ${offer.requestingTitle}'
          : base.swapPairLabel,
      statusBadge: offer != null ? 'Offer Pending' : base.statusBadge,
      isPendingOffer: offer != null ? true : base.isPendingOffer,
      messages: [...base.messages, tempMsg],
    );

    if (idx != -1) {
      _conversations.removeAt(idx);
    }
    _conversations.insert(0, updated);
    notifyListeners();

    final client = SupabaseConfig.clientOrNull;
    final userId = client?.auth.currentUser?.id;
    if (client == null ||
        userId == null ||
        !_uuidRegex.hasMatch(conversation.id)) {
      return;
    }

    try {
      final inserted = await client
          .from('chat_messages')
          .insert({
            'chat_id': conversation.id,
            'sender_id': userId,
            'text': text,
            'message_type': messageType,
            'offer': ?offer?.toMap(),
          })
          .select()
          .single();

      await client.from('chats').update({
        'last_message': lastMsgPreview,
        'last_message_at': DateTime.now().toIso8601String(),
        if (offer != null) 'active_offer': offer.toMap(),
        if (offer != null) 'status_badge': 'Offer Pending',
        if (offer != null)
          'swap_pair_label': '${offer.offeringTitle} ⇄ ${offer.requestingTitle}',
      }).eq('id', conversation.id);

      // Swap temp_ ID with real DB UUID if Realtime hasn't already swapped it
      final realId = inserted['id'].toString();
      final realMsg = _mapMessageRow(inserted, userId);
      final currentIdx = _conversations.indexWhere((c) => c.id == conversation.id);
      if (currentIdx != -1) {
        final conv = _conversations[currentIdx];
        final list = List<ChatMessage>.from(conv.messages);
        final alreadySynced = list.any((m) => m.id == realId);
        if (alreadySynced) {
          list.removeWhere((m) => m.id == tempId);
        } else {
          final tIdx = list.indexWhere((m) => m.id == tempId);
          if (tIdx != -1) {
            list[tIdx] = realMsg;
          }
        }
        _conversations[currentIdx] = conv.copyWith(messages: list);
        notifyListeners();
      }

      if (pushService != null &&
          conversation.otherUserId != null &&
          conversation.otherUserId!.isNotEmpty) {
        await pushService.notifyChatRecipient(
          recipientId: conversation.otherUserId!,
          senderName: senderName ?? 'SwapIt Trader',
          messageText: lastMsgPreview,
          chatId: conversation.id,
        );
      }
    } catch (e) {
      debugPrint('Supabase message insert skipped: $e');
    }
  }

  /// Responds to a pending offer (accept / decline by recipient, or withdraw by sender).
  Future<void> respondToOffer({
    required ChatConversation conversation,
    required SwapOfferStatus status,
    String? senderName,
    PushNotificationService? pushService,
  }) async {
    final currentOffer = conversation.activeOffer;
    if (currentOffer == null) return;

    final updatedOffer = currentOffer.copyWith(status: status);
    final isWithdrawn = status == SwapOfferStatus.withdrawn;
    final statusLabel = switch (status) {
      SwapOfferStatus.accepted => 'Accepted the swap proposal offer.',
      SwapOfferStatus.declined => 'Declined the swap proposal offer.',
      SwapOfferStatus.withdrawn => 'Withdrew the swap proposal offer.',
      SwapOfferStatus.pending => 'Updated swap offer.',
    };
    final badge = switch (status) {
      SwapOfferStatus.accepted => 'Swap Accepted',
      SwapOfferStatus.declined => 'Offer Declined',
      SwapOfferStatus.withdrawn => 'Inquiry',
      SwapOfferStatus.pending => 'Offer Pending',
    };

    final idx = _conversations.indexWhere((c) => c.id == conversation.id);
    final base = idx != -1 ? _conversations[idx] : conversation;

    final updatedMessages = base.messages.map((m) {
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

    final tempSysId = 'temp_sys_${DateTime.now().microsecondsSinceEpoch}';
    final nowLabel = _formatTime(DateTime.now());
    updatedMessages.add(
      ChatMessage(
        id: tempSysId,
        text: statusLabel,
        timeLabel: nowLabel,
        isMe: true,
      ),
    );

    final updated = base.copyWith(
      activeOffer: isWithdrawn ? null : updatedOffer,
      clearActiveOffer: isWithdrawn,
      swapPairLabel: isWithdrawn ? currentOffer.requestingTitle : null,
      statusBadge: badge,
      isPendingOffer: false,
      isCompleted: status == SwapOfferStatus.accepted,
      lastMessage: statusLabel,
      timeLabel: nowLabel,
      messages: updatedMessages,
    );

    if (idx != -1) {
      _conversations[idx] = updated;
    }
    notifyListeners();

    final client = SupabaseConfig.clientOrNull;
    final uid = client?.auth.currentUser?.id;
    if (client == null || uid == null || !_uuidRegex.hasMatch(conversation.id)) {
      return;
    }

    try {
      await client.from('chats').update({
        'status_badge': badge,
        if (isWithdrawn) 'swap_pair_label': currentOffer.requestingTitle,
        'last_message': statusLabel,
        'last_message_at': DateTime.now().toIso8601String(),
        'active_offer':
            isWithdrawn ? const <String, dynamic>{} : updatedOffer.toMap(),
      }).eq('id', conversation.id);

      final inserted = await client
          .from('chat_messages')
          .insert({
            'chat_id': conversation.id,
            'sender_id': uid,
            'text': statusLabel,
            'message_type': 'text',
          })
          .select()
          .single();

      final realId = inserted['id'].toString();
      final realMsg = _mapMessageRow(inserted, uid);
      final cIdx = _conversations.indexWhere((c) => c.id == conversation.id);
      if (cIdx != -1) {
        final c = _conversations[cIdx];
        final list = List<ChatMessage>.from(c.messages);
        if (list.any((m) => m.id == realId)) {
          list.removeWhere((m) => m.id == tempSysId);
        } else {
          final tIdx = list.indexWhere((m) => m.id == tempSysId);
          if (tIdx != -1) list[tIdx] = realMsg;
        }
        _conversations[cIdx] = c.copyWith(messages: list);
        notifyListeners();
      }

      if (pushService != null &&
          conversation.otherUserId != null &&
          conversation.otherUserId!.isNotEmpty) {
        await pushService.notifyChatRecipient(
          recipientId: conversation.otherUserId!,
          senderName: senderName ?? 'SwapIt Trader',
          messageText: statusLabel,
          chatId: conversation.id,
        );
      }
    } catch (e) {
      debugPrint('Respond to offer error: $e');
    }
  }

  Future<String?> uploadChatAttachment(String localPath) async {
    final client = SupabaseConfig.clientOrNull;
    final userId = client?.auth.currentUser?.id;
    if (client == null || userId == null) return localPath;

    try {
      final file = File(localPath);
      if (!file.existsSync()) return null;
      final ext = localPath.split('.').last.toLowerCase();
      final objectPath =
          '$userId/chat_${DateTime.now().millisecondsSinceEpoch}.${ext.isEmpty ? 'jpg' : ext}';
      final bytes = await file.readAsBytes();
      await client.storage.from('listing-photos').uploadBinary(
            objectPath,
            bytes,
            fileOptions: const FileOptions(),
          );
      return client.storage.from('listing-photos').getPublicUrl(objectPath);
    } catch (e) {
      debugPrint('Chat attachment upload skipped: $e');
      return localPath;
    }
  }

  void markAsRead(String chatId) {
    final index = _conversations.indexWhere((c) => c.id == chatId);
    if (index == -1) return;
    final conv = _conversations[index];
    if (conv.hasUnread || conv.unreadCount > 0) {
      _conversations[index] = conv.copyWith(hasUnread: false, unreadCount: 0);
      notifyListeners();
    }

    final client = SupabaseConfig.clientOrNull;
    final uid = client?.auth.currentUser?.id;
    if (client == null || uid == null || !_uuidRegex.hasMatch(chatId)) return;

    client
        .from('chat_messages')
        .update({'is_read': true})
        .eq('chat_id', chatId)
        .neq('sender_id', uid)
        .eq('is_read', false)
        .catchError((e) {
      debugPrint('Mark chat read skipped: $e');
    });
  }

  /// Opens an existing conversation with [targetItem]'s owner or starts a new
  /// conversation. Only creates a pending [SwapOffer] if [offeredItem] is chosen!
  Future<ChatConversation?> startOrOpenSwapChat(
    SwapItem targetItem, {
    SwapItem? offeredItem,
    String? cashTopUp,
    PushNotificationService? pushService,
    String? senderName,
  }) async {
    _errorMessage = null;
    final uid = currentUserId;
    final cleanCash = cashTopUp?.trim() ?? '';
    final String? cashOffsetText = cleanCash.isNotEmpty
        ? '+ $cleanCash EGP cash top-up'
        : (targetItem.cashOffsetAllowed
            ? 'Cash offset open for trade balance'
            : null);

    final SwapOffer? offer = offeredItem != null
        ? SwapOffer(
            id: 'offer_${DateTime.now().millisecondsSinceEpoch}',
            proposedByUserId: uid,
            isProposedByMeLocal: true,
            offeringTitle: offeredItem.title,
            offeringSubtitle: offeredItem.condition,
            requestingTitle: targetItem.title,
            requestingSubtitle: targetItem.condition,
            cashOffsetText: cashOffsetText,
          )
        : null;

    final client = SupabaseConfig.clientOrNull;

    if (client == null || uid == null) {
      final existingIdx = _conversations.indexWhere(
        (c) => c.handle.toLowerCase() == targetItem.ownerUsername.toLowerCase(),
      );

      if (existingIdx != -1) {
        final existing = _conversations[existingIdx];
        if (offer == null) return existing;

        final nowLabel = _formatTime(DateTime.now());
        final proposalMessage = ChatMessage(
          id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
          text:
              'Proposed swapping ${offer.offeringTitle} for ${targetItem.title}',
          timeLabel: nowLabel,
          isMe: true,
          type: MessageType.swapProposal,
          offer: offer,
        );
        final updated = existing.copyWith(
          activeOffer: offer,
          statusBadge: 'Offer Pending',
          swapPairLabel: '${offer.offeringTitle} ⇄ ${targetItem.shortTitle}',
          lastMessage: proposalMessage.text,
          timeLabel: nowLabel,
          hasUnread: false,
          isPendingOffer: true,
          messages: [...existing.messages, proposalMessage],
        );
        _conversations.removeAt(existingIdx);
        _conversations.insert(0, updated);
        notifyListeners();
        return updated;
      }

      final nowLabel = _formatTime(DateTime.now());
      final initMessages = <ChatMessage>[
        if (offer != null)
          ChatMessage(
            id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
            text:
                'Proposed swapping ${offer.offeringTitle} for ${targetItem.title}',
            timeLabel: nowLabel,
            isMe: true,
            type: MessageType.swapProposal,
            offer: offer,
          ),
      ];

      final created = ChatConversation(
        id: 'chat_${DateTime.now().millisecondsSinceEpoch}',
        otherUserId: targetItem.ownerId,
        listingId: targetItem.id,
        displayName: targetItem.ownerName,
        handle: targetItem.ownerUsername,
        avatarUrl: targetItem.ownerAvatarUrl,
        statusBadge: offer != null ? 'Offer Pending' : 'Inquiry',
        swapPairLabel: offer != null
            ? '${offer.offeringTitle} ⇄ ${targetItem.shortTitle}'
            : targetItem.shortTitle,
        lastMessage: offer != null
            ? 'Proposed swapping ${offer.offeringTitle} for ${targetItem.title}'
            : 'Started inquiry about ${targetItem.shortTitle}',
        timeLabel: nowLabel,
        itemTag: targetItem.category.toUpperCase(),
        isOnline: false,
        hasUnread: false,
        isPendingOffer: offer != null,
        activeOffer: offer,
        messages: initMessages,
      );
      _conversations.insert(0, created);
      notifyListeners();
      return created;
    }

    // Resolve recipient UUID from targetItem.ownerId or profiles lookup
    String? otherUserId = targetItem.ownerId;
    if (otherUserId == null || !_uuidRegex.hasMatch(otherUserId)) {
      final cleanHandle = targetItem.ownerUsername.replaceFirst('@', '');
      final row = await client
          .from('profiles')
          .select('id')
          .ilike('username', cleanHandle)
          .maybeSingle();
      otherUserId = row?['id']?.toString();
    }

    if (otherUserId == null || !_uuidRegex.hasMatch(otherUserId)) {
      _errorMessage = 'Could not locate listing owner account.';
      notifyListeners();
      return null;
    }

    if (otherUserId == uid) {
      _errorMessage = 'You cannot message or propose a swap on your own listing.';
      notifyListeners();
      return null;
    }

    try {
      final existingIdx = _conversations.indexWhere(
        (c) => c.otherUserId == otherUserId,
      );

      if (existingIdx != -1) {
        final existing = _conversations[existingIdx];
        if (offer == null) return existing;

        final proposalText =
            'Proposed swapping ${offer.offeringTitle} for ${targetItem.title}';
        await sendMessage(
          conversation: existing,
          text: proposalText,
          messageType: 'swap_proposal',
          offer: offer,
          senderName: senderName,
          pushService: pushService,
        );
        return findById(existing.id) ?? existing;
      }

      final pairLabel = offer != null
          ? '${offer.offeringTitle} ⇄ ${targetItem.shortTitle}'
          : targetItem.shortTitle;
      final firstSummary = offer != null
          ? 'Proposed swapping ${offer.offeringTitle} for ${targetItem.title}'
          : 'Started a chat about ${targetItem.shortTitle}';

      final chatRow = await client
          .from('chats')
          .insert({
            'user_one_id': uid,
            'user_two_id': otherUserId,
            if (_uuidRegex.hasMatch(targetItem.id)) 'listing_id': targetItem.id,
            'swap_pair_label': pairLabel,
            'item_tag': targetItem.category.toUpperCase(),
            'status_badge': offer != null ? 'Offer Pending' : 'Inquiry',
            'last_message': firstSummary,
            'last_message_at': DateTime.now().toIso8601String(),
            'active_offer': offer?.toMap() ?? const <String, dynamic>{},
          })
          .select()
          .single();

      final chatId = chatRow['id'].toString();
      final messages = <ChatMessage>[];

      if (offer != null) {
        final proposalText =
            'Proposed swapping ${offer.offeringTitle} for ${targetItem.title}';
        final propRow = await client
            .from('chat_messages')
            .insert({
              'chat_id': chatId,
              'sender_id': uid,
              'text': proposalText,
              'message_type': 'swap_proposal',
              'offer': offer.toMap(),
            })
            .select()
            .single();
        messages.add(_mapMessageRow(propRow, uid));

        await pushService?.notifyChatRecipient(
          recipientId: otherUserId,
          senderName: senderName ?? 'SwapIt Trader',
          messageText: proposalText,
          chatId: chatId,
        );
      }

      final created = ChatConversation(
        id: chatId,
        otherUserId: otherUserId,
        listingId: targetItem.id,
        displayName: targetItem.ownerName,
        handle: targetItem.ownerUsername,
        avatarUrl: targetItem.ownerAvatarUrl,
        statusBadge: offer != null ? 'Offer Pending' : 'Inquiry',
        swapPairLabel: pairLabel,
        lastMessage: firstSummary,
        timeLabel: 'Just now',
        itemTag: targetItem.category.toUpperCase(),
        isOnline: false,
        hasUnread: false,
        isPendingOffer: offer != null,
        activeOffer: offer,
        messages: messages,
      );

      _conversations.insert(0, created);
      notifyListeners();
      return created;
    } catch (e) {
      _errorMessage = 'Could not start chat: $e';
      debugPrint(_errorMessage);
      notifyListeners();
      return null;
    }
  }

  @override
  void dispose() {
    _realtimeChannel?.unsubscribe();
    super.dispose();
  }
}
