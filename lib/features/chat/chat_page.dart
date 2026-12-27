import 'package:flutter/material.dart';
import '../../core/config/supabase_config.dart';
import '../../core/state/auth_provider.dart';
import '../../core/state/blocked_users_store.dart';
import '../../core/state/chat_provider.dart';
import '../../core/state/provider_ext.dart';
import '../../core/theme/swap_colors.dart';
import '../../core/widgets/main_nav_wrapper.dart';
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
    final c = context.swapColors;
    final chatProvider = maybeWatch<ChatProvider>(context);
    final authProvider = maybeWatch<AuthProvider>(context);
    final allConversations = chatProvider?.conversations ?? _conversations;
    final pendingCount = allConversations.where((c) => c.isPendingOffer).length;
    final completedCount = allConversations.where((c) => c.isCompleted).length;
    final items = _filterList(allConversations);

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.background,
        foregroundColor: c.ink,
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
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: GestureDetector(
              onTap: () =>
                  MainNavWrapper.switchTab(context, MainNavWrapper.profileTab),
              child: UserAvatar(
                imageUrl: authProvider?.currentUser.avatarUrl,
                size: 32,
              ),
            ),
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
            style: TextStyle(fontSize: 14, color: c.ink),
            decoration: InputDecoration(
              hintText: 'Search conversations or items...',
              hintStyle: TextStyle(fontSize: 13.5, color: c.subtle),
              prefixIcon: Icon(Icons.search, color: c.muted),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: Icon(Icons.clear, size: 18, color: c.muted),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    )
                  : null,
              filled: true,
              fillColor: c.fill,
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
                  badgeCount: completedCount,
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
                color: c.surfaceAlt,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: c.border),
              ),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: c.border,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.swap_horiz, size: 18, color: c.ink),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ACTION REQUIRED · 1',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: c.muted,
                          ),
                        ),
                        Text(
                          '$pendingCount Trade Proposal awaiting review',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: c.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () {
                      final firstPending = allConversations.firstWhere(
                        (conv) => conv.isPendingOffer,
                        orElse: () => allConversations.first,
                      );
                      _openChat(firstPending);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: c.ink,
                      foregroundColor: c.onInk,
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
          if (chatProvider?.isLoading == true && allConversations.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (chatProvider?.errorMessage != null &&
              allConversations.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 48),
              child: Center(
                child: Column(
                  children: [
                    Text(
                      chatProvider!.errorMessage!,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: c.danger),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: chatProvider.loadFromSupabase,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
          else if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 48),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 36,
                      color: c.subtle,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      allConversations.isEmpty
                          ? 'No chats yet. Tap "Propose a Swap" on any item to start chatting!'
                          : 'No matching swap conversations found.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: c.muted),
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
          Center(
            child: Column(
              children: [
                Icon(Icons.lock_outline, size: 16, color: c.subtle),
                const SizedBox(height: 4),
                Text(
                  'SwapIt Protected Messaging',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: c.muted,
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
    final c = context.swapColors;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? c.ink : c.fill,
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
                color: selected ? c.onInk : c.ink,
              ),
            ),
            if (badgeCount != null) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: selected ? c.onInk : c.ink,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$badgeCount',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: selected ? c.ink : c.onInk,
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
    final c = context.swapColors;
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
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: c.ink,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                conversation.handle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: c.subtle,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: c.fill,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            isBlocked ? 'Blocked' : conversation.statusBadge,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: c.ink,
                            ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            if (!isBlocked &&
                                conversation.isLastMessageFromMe) ...[
                              Icon(
                                conversation.isLastMessageRead
                                    ? Icons.done_all_rounded
                                    : Icons.check_rounded,
                                size: 15,
                                color: conversation.isLastMessageRead
                                    ? const Color(0xFF2563EB)
                                    : c.subtle,
                              ),
                              const SizedBox(width: 4),
                            ],
                            Expanded(
                              child: Text(
                                isBlocked
                                    ? 'Blocked · Tap to view'
                                    : conversation.lastMessage,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: conversation.hasUnread && !isBlocked
                                      ? c.ink
                                      : c.muted,
                                  fontWeight:
                                      conversation.hasUnread && !isBlocked
                                          ? FontWeight.w500
                                          : FontWeight.normal,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        conversation.timeLabel,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight:
                              conversation.hasUnread && !isBlocked
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                          color: conversation.hasUnread && !isBlocked
                              ? c.ink
                              : c.muted,
                        ),
                      ),
                      if (!isBlocked &&
                          (conversation.unreadCount > 0 ||
                              conversation.hasUnread)) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6.5,
                            vertical: 2.5,
                          ),
                          constraints: const BoxConstraints(minWidth: 20),
                          decoration: BoxDecoration(
                            color: c.ink,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${conversation.unreadCount > 0 ? conversation.unreadCount : 1}',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: c.onInk,
                              height: 1.1,
                            ),
                          ),
                        ),
                      ],
                    ],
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