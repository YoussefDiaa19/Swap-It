import 'package:flutter/foundation.dart';
import '../config/supabase_config.dart';

/// Represents a user blocked from chat interactions.
class BlockedUser {
  final String handle;
  final String displayName;
  final String? avatarUrl;
  final DateTime blockedAt;

  const BlockedUser({
    required this.handle,
    required this.displayName,
    this.avatarUrl,
    required this.blockedAt,
  });
}

/// Shared store for blocked users across Chat, Settings, and Supabase.
class BlockedUsersStore extends ChangeNotifier {
  BlockedUsersStore._();

  static final BlockedUsersStore instance = BlockedUsersStore._();

  final List<BlockedUser> _blockedUsers = [];

  List<BlockedUser> get users => List.unmodifiable(_blockedUsers);

  int get count => _blockedUsers.length;

  bool isBlocked(String handle) {
    final normalized = _normalizeHandle(handle);
    return _blockedUsers.any((u) => _normalizeHandle(u.handle) == normalized);
  }

  /// Fetches this user's blocked handles from Supabase `blocked_users`.
  Future<void> loadFromSupabase() async {
    final client = SupabaseConfig.clientOrNull;
    final userId = client?.auth.currentUser?.id;
    if (client == null) return;
    if (userId == null) {
      _blockedUsers.clear(); // Signed out / Guest -> clear local blocked list
      notifyListeners();
      return;
    }

    try {
      final rows = await client
          .from('blocked_users')
          .select()
          .eq('blocker_id', userId)
          .order('created_at', ascending: false);

      _blockedUsers
        ..clear()
        ..addAll(rows.map((r) => BlockedUser(
              handle: r['blocked_handle'] as String? ?? '',
              displayName: r['blocked_display_name'] as String? ?? '',
              avatarUrl: r['blocked_avatar_url'] as String?,
              blockedAt:
                  DateTime.tryParse(r['created_at'] as String? ?? '') ??
                      DateTime.now(),
            )));
      notifyListeners();
    } catch (e) {
      debugPrint('Supabase blocked users load skipped: $e');
    }
  }

  /// Blocks a user immediately in UI and saves the record to Supabase.
  void blockUser({
    required String handle,
    required String displayName,
    String? avatarUrl,
  }) {
    if (isBlocked(handle)) return;
    // Update local list first and notify Chat + Settings right away.
    _blockedUsers.insert(
      0,
      BlockedUser(
        handle: handle,
        displayName: displayName,
        avatarUrl: avatarUrl,
        blockedAt: DateTime.now(),
      ),
    );
    notifyListeners();

    // Persist block in Supabase `blocked_users` table.
    final client = SupabaseConfig.clientOrNull;
    final userId = client?.auth.currentUser?.id;
    if (client != null && userId != null) {
      client
          .from('blocked_users')
          .upsert({
            'blocker_id': userId,
            'blocked_handle': handle,
            'blocked_display_name': displayName,
            'blocked_avatar_url': avatarUrl,
          })
          .catchError((e) => debugPrint('Supabase block sync skipped: $e'));
    }
  }

  /// Unblocks a user immediately in UI and deletes the row from Supabase.
  void unblockUser(String handle) {
    final normalized = _normalizeHandle(handle);
    final before = _blockedUsers.length;
    _blockedUsers.removeWhere((u) => _normalizeHandle(u.handle) == normalized);
    if (_blockedUsers.length != before) {
      notifyListeners(); // Unlocks ChatRoomScreen immediately
    }

    // Remove the block row from Supabase `blocked_users`.
    final client = SupabaseConfig.clientOrNull;
    final userId = client?.auth.currentUser?.id;
    if (client != null && userId != null) {
      client
          .from('blocked_users')
          .delete()
          .eq('blocker_id', userId)
          .eq('blocked_handle', handle)
          .catchError((e) => debugPrint('Supabase unblock sync skipped: $e'));
    }
  }

  void clear() {
    if (_blockedUsers.isEmpty) return;
    _blockedUsers.clear();
    notifyListeners();
  }

  String _normalizeHandle(String handle) =>
      handle.trim().toLowerCase().replaceFirst('@', '');
}
