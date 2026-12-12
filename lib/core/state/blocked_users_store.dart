import 'package:flutter/foundation.dart';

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

/// In-memory store for blocked users shared across Chat and Settings.
///
/// Will be backed by a Supabase `blocked_users` table once the backend is added.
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

  void blockUser({
    required String handle,
    required String displayName,
    String? avatarUrl,
  }) {
    if (isBlocked(handle)) return;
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
  }

  void unblockUser(String handle) {
    final normalized = _normalizeHandle(handle);
    final before = _blockedUsers.length;
    _blockedUsers.removeWhere((u) => _normalizeHandle(u.handle) == normalized);
    if (_blockedUsers.length != before) {
      notifyListeners();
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
