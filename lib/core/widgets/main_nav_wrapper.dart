import 'package:flutter/material.dart';
import '../../features/auth/sign_in_page.dart';
import '../../features/chat/chat_page.dart';
import '../../features/chat/models/chat_models.dart';
import '../../features/chat/screens/chat_room_screen.dart';
import '../../features/favorites/favorites_page.dart';
import '../../features/home/home_page.dart';
import '../../features/profile/profile_page.dart';
import '../services/push_notification_service.dart';
import '../state/auth_provider.dart';
import '../state/chat_provider.dart';
import '../state/provider_ext.dart';
import '../theme/swap_colors.dart';

/// Main navigation scaffold containing the persistent Bottom Navigation Bar.
///
/// Styled according to the sleek minimalist aesthetic in the design:
/// - 4 clean uppercase tabs: HOME, CHAT, FAVORITES, PROFILE
/// - Preserves state across tabs using [IndexedStack]
class MainNavWrapper extends StatefulWidget {
  const MainNavWrapper({super.key});

  /// Tab indexes, so pages can switch tabs without hard-coding numbers.
  static const int homeTab = 0;
  static const int chatTab = 1;
  static const int favoritesTab = 2;
  static const int profileTab = 3;

  /// Switches the bottom-nav tab from any page inside the shell,
  /// e.g. `MainNavWrapper.switchTab(context, MainNavWrapper.profileTab)`.
  static void switchTab(BuildContext context, int index) {
    context.findAncestorStateOfType<_MainNavWrapperState>()?._onItemTapped(index);
  }

  @override
  State<MainNavWrapper> createState() => _MainNavWrapperState();
}

class _MainNavWrapperState extends State<MainNavWrapper> {
  int _selectedIndex = 0;
  bool _handlingPushRoute = false;
  PushNotificationService? _watchedPush;

  final List<Widget> _pages = const [
    HomePage(),
    ChatPage(),
    FavoritesPage(),
    ProfilePage(),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final push = maybeRead<PushNotificationService>(context);
    if (_watchedPush != push) {
      _watchedPush?.removeListener(_checkPendingPushChat);
      _watchedPush = push;
      _watchedPush?.addListener(_checkPendingPushChat);
    }
    _checkPendingPushChat();
  }

  @override
  void dispose() {
    _watchedPush?.removeListener(_checkPendingPushChat);
    super.dispose();
  }

  void _checkPendingPushChat() {
    final push = _watchedPush;
    if (!mounted || push == null || _handlingPushRoute) return;
    final targetChatId = push.pendingChatId;
    final targetSender = push.pendingSenderName;
    if (targetChatId == null && targetSender == null) return;

    final auth = maybeRead<AuthProvider>(context);
    if (auth == null || auth.isGuest) return;

    _handlingPushRoute = true;
    push.clearPendingChatTarget();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        if (!mounted) return;
        setState(() => _selectedIndex = MainNavWrapper.chatTab);

        final chatProvider = maybeRead<ChatProvider>(context);
        if (chatProvider == null) return;

        ChatConversation? conv;
        if (targetChatId != null) {
          conv = chatProvider.findById(targetChatId);
        }
        conv ??= targetSender != null
            ? chatProvider.findBySenderName(targetSender)
            : null;

        if (conv == null) {
          await chatProvider.loadFromSupabase();
          if (!mounted) return;
          if (targetChatId != null) {
            conv = chatProvider.findById(targetChatId);
          }
          conv ??= targetSender != null
              ? chatProvider.findBySenderName(targetSender)
              : null;
        }

        if (conv == null || !mounted) return;
        Navigator.of(context).popUntil((route) => route.isFirst);
        chatProvider.setActiveChat(conv.id);
        final updated = await Navigator.push<ChatConversation>(
          context,
          MaterialPageRoute(
            builder: (_) => ChatRoomScreen(conversation: conv!),
          ),
        );
        chatProvider.setActiveChat(null);
        if (updated != null) {
          chatProvider.updateConversation(
            updated.copyWith(hasUnread: false, unreadCount: 0),
          );
        }
      } finally {
        _handlingPushRoute = false;
      }
    });
  }

  Future<void> _onItemTapped(int index) async {
    if (_selectedIndex == index) return;

    if (index != MainNavWrapper.homeTab) {
      final auth = maybeRead<AuthProvider>(context);
      if (auth != null && auth.isGuest) {
        final signedIn = await showSignInSheet(context);
        if (signedIn != true || !mounted || auth.isGuest) return;
      }
    }

    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    final unreadChatsCount =
        maybeWatch<ChatProvider>(context)?.unreadChatsCount ?? 0;

    return Scaffold(
      backgroundColor: c.background,
      body: IndexedStack(
        index: _selectedIndex,
        children: _pages,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: c.surface,
          border: Border(
            top: BorderSide(color: c.border, width: 1),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildNavItem(
                  index: 0,
                  label: 'HOME',
                  activeIcon: Icons.home_rounded,
                  inactiveIcon: Icons.home_outlined,
                ),
                _buildNavItem(
                  index: 1,
                  label: 'CHAT',
                  activeIcon: Icons.chat_bubble_rounded,
                  inactiveIcon: Icons.chat_bubble_outline_rounded,
                  badgeCount: unreadChatsCount,
                ),
                _buildNavItem(
                  index: 2,
                  label: 'FAVORITES',
                  activeIcon: Icons.favorite_rounded,
                  inactiveIcon: Icons.favorite_border_rounded,
                ),
                _buildNavItem(
                  index: 3,
                  label: 'PROFILE',
                  activeIcon: Icons.account_circle_rounded,
                  inactiveIcon: Icons.account_circle_outlined,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required String label,
    required IconData activeIcon,
    required IconData inactiveIcon,
    int badgeCount = 0,
  }) {
    final c = context.swapColors;
    final isSelected = _selectedIndex == index;
    final color = isSelected ? c.ink : c.subtle;

    return InkWell(
      onTap: () => _onItemTapped(index),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  isSelected ? activeIcon : inactiveIcon,
                  color: color,
                  size: 24,
                ),
                if (badgeCount > 0)
                  Positioned(
                    top: -5,
                    right: -10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1.5,
                      ),
                      constraints: const BoxConstraints(minWidth: 17),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDC2626),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: c.surface, width: 1.5),
                      ),
                      child: Text(
                        badgeCount > 9 ? '9+' : '$badgeCount',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: color,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
