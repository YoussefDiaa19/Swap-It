import 'package:flutter/material.dart';
import '../../core/config/supabase_config.dart';
import '../../core/state/blocked_users_store.dart';
import '../../core/state/chat_provider.dart';
import '../../core/state/provider_ext.dart';
import '../../core/widgets/user_avatar.dart';
import 'data/mock_chat_data.dart';
import 'models/chat_models.dart';
import 'screens/chat_room_screen.dart';

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final TextEditingController _searchController = TextEditingController();
  late List<ChatConversation> _conversations;
  ChatFilter _selectedFilter = ChatFilter.all;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _conversations = SupabaseConfig.isInitialized
        ? []
        : List<ChatConversation>.from(initialConversations);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<ChatConversation> _filterList(List<ChatConversation> source) {
    return source.where((conv) {
      final matchesFilter = switch (_selectedFilter) {
        ChatFilter.all => true,
        ChatFilter.pendingOffers => conv.isPendingOffer,
        ChatFilter.completedSwaps => conv.isCompleted,
      };

      final query = _searchQuery.trim().toLowerCase();
      final matchesQuery = query.isEmpty ||
          conv.displayName.toLowerCase().contains(query) ||
          conv.handle.toLowerCase().contains(query) ||
          conv.swapPairLabel.toLowerCase().contains(query) ||
          conv.lastMessage.toLowerCase().contains(query);

      return matchesFilter && matchesQuery;
    }).toList();
  }

  Future<void> _openChat(ChatConversation conversation) async {
    final chatProvider = maybeRead<ChatProvider>(context);
    chatProvider?.setActiveChat(conversation.id);
    final updated = await Navigator.push<ChatConversation>(
      context,
      MaterialPageRoute(
        builder: (_) => ChatRoomScreen(conversation: conversation),
      ),
    );
    chatProvider?.setActiveChat(null);

    if (updated != null) {
      if (chatProvider != null) {
        chatProvider.updateConversation(updated.copyWith(hasUnread: false, unreadCount: 0));
      } else {
        setState(() {
          final index = _conversations.indexWhere((c) => c.id == updated.id);
          if (index != -1) {
            _conversations[index] =
                updated.copyWith(hasUnread: false, unreadCount: 0);
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final chatProvider = maybeWatch<ChatProvider>(context);
    final allConversations = chatProvider?.conversations ?? _conversations;
    final pendingCount = allConversations.where((c) => c.isPendingOffer).length;
    final items = _filterList(allConversations);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF111827),
        elevation: 0,
        titleSpacing: 16,
        title: const Row(
          children: [
            Icon(Icons.swap_horiz, size: 22),
            SizedBox(width: 6),
            Text(
              'SwapIt',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            SizedBox(width: 14),
            Text(
              'MESSAGES INBOX',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh Chats',
            icon: const Icon(Icons.refresh_rounded, size: 20),
            onPressed: () async {
              final provider = maybeRead<ChatProvider>(context);
              if (provider != null) {
                await provider.loadFromSupabase();
              } else if (allConversations.isNotEmpty) {
                _openChat(allConversations.first);
              }
            },
          ),
          const Padding(
            padding: EdgeInsets.only(right: 14),
            child: UserAvatar(size: 30),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await maybeRead<ChatProvider>(context)?.loadFromSupabase();
        },
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          children: [
          TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _searchQuery = value),
            decoration: InputDecoration(
              hintText: 'Search conversations or items...',
              hintStyle:
                  const TextStyle(fontSize: 13.5, color: Color(0xFF9CA3AF)),
              prefixIcon: const Icon(Icons.search, color: Color(0xFF6B7280)),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    )
                  : const Icon(Icons.tune, size: 18, color: Color(0xFF6B7280)),
              filled: true,
              fillColor: const Color(0xFFF3F4F6),
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterChipButton(
                  label: 'All Chats',
                  selected: _selectedFilter == ChatFilter.all,
                  onTap: () => setState(() => _selectedFilter = ChatFilter.all),
                ),
                const SizedBox(width: 8),
                _FilterChipButton(
                  label: 'Pending Offers',
                  badgeCount: pendingCount,
                  selected: _selectedFilter == ChatFilter.pendingOffers,
                  onTap: () =>
                      setState(() => _selectedFilter = ChatFilter.pendingOffers),
                ),
                const SizedBox(width: 8),
                _FilterChipButton(
                  label: 'Completed Swaps',
                  selected: _selectedFilter == ChatFilter.completedSwaps,
                  onTap: () =>
                      setState(() => _selectedFilter = ChatFilter.completedSwaps),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (pendingCount > 0)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE5E7EB),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.swap_horiz, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'ACTION REQUIRED · 1',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF6B7280),
                          ),
                        ),
                        Text(
                          '$pendingCount Trade Proposal awaiting review',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF111827),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () {
                      final firstPending = allConversations.firstWhere(
                        (c) => c.isPendingOffer,
                        orElse: () => allConversations.first,
                      );
                      _openChat(firstPending);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF111827),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'Review →',
                      style:
                          TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 48),
              child: Center(
                child: Column(
                  children: [
                    const Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 36,
                      color: Color(0xFF9CA3AF),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      allConversations.isEmpty
                          ? 'No chats yet. Tap "Propose a Swap" on any item to start chatting!'
                          : 'No matching swap conversations found.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Color(0xFF6B7280)),
                    ),
                  ],
                ),
              ),
            )
          else
            ...items.map(
              (conv) => _ConversationTile(
                conversation: conv,
                onTap: () => _openChat(conv),
              ),
            ),
          const SizedBox(height: 20),
          const Center(
            child: Column(
              children: [
                Icon(Icons.lock_outline, size: 16, color: Color(0xFF9CA3AF)),
                SizedBox(height: 4),
                Text(
                  'SwapIt Protected Messaging',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF6B7280),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
      ),
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  final String label;
  final int? badgeCount;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChipButton({
    required this.label,
    this.badgeCount,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF111827) : const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : const Color(0xFF111827),
              ),
            ),
            if (badgeCount != null) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: selected ? Colors.white : const Color(0xFF111827),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$badgeCount',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: selected ? const Color(0xFF111827) : Colors.white,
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

class _ConversationTile extends StatelessWidget {
  final ChatConversation conversation;
  final VoidCallback onTap;

  const _ConversationTile({
    required this.conversation,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: BlockedUsersStore.instance,
      builder: (context, _) {
        final isBlocked =
            BlockedUsersStore.instance.isBlocked(conversation.handle);
        return InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Opacity(
            opacity: isBlocked ? 0.55 : 1.0,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  UserAvatar(
                    imageUrl: conversation.avatarUrl,
                    size: 44,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                conversation.displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF111827),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              conversation.handle,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF9CA3AF),
                              ),
                            ),
                            const Spacer(),
                            Text(
                              conversation.timeLabel,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: Color(0xFF6B7280),
                              ),
                            ),
                            if (!isBlocked &&
                                (conversation.unreadCount > 0 ||
                                    conversation.hasUnread)) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                constraints: const BoxConstraints(minWidth: 18),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF111827),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '${conversation.unreadCount > 0 ? conversation.unreadCount : 1}',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    height: 1.1,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF3F4F6),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                isBlocked
                                    ? 'Blocked'
                                    : conversation.statusBadge,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF111827),
                                ),
                              ),
                            ),
                            Text(
                              conversation.swapPairLabel,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: Color(0xFF6B7280),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          isBlocked
                              ? 'Blocked · Tap to view'
                              : conversation.lastMessage,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: conversation.hasUnread && !isBlocked
                                ? const Color(0xFF111827)
                                : const Color(0xFF6B7280),
                            fontWeight: conversation.hasUnread && !isBlocked
                                ? FontWeight.w500
                                : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: Text(
                      conversation.itemTag,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF111827),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}