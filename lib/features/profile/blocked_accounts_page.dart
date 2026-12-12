import 'package:flutter/material.dart';
import '../../core/state/blocked_users_store.dart';
import '../../core/theme/swap_colors.dart';
import '../../core/widgets/user_avatar.dart';

/// Displays the list of blocked users under Settings > Blocked Accounts,
/// allowing the user to unblock any account.
class BlockedAccountsPage extends StatelessWidget {
  const BlockedAccountsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = BlockedUsersStore.instance;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: SwapColors.ink,
        elevation: 0,
        title: const Text('Blocked Accounts'),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final blockedUsers = store.users;
          if (blockedUsers.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: SwapColors.fill,
                      child: Icon(
                        Icons.block_rounded,
                        size: 30,
                        color: SwapColors.muted,
                      ),
                    ),
                    SizedBox(height: 16),
                    Text(
                      'No blocked accounts',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: SwapColors.ink,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Accounts you block from chat will show up here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: SwapColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: blockedUsers.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final user = blockedUsers[index];
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: SwapColors.border),
                ),
                child: Row(
                  children: [
                    UserAvatar(
                      imageUrl: user.avatarUrl,
                      size: 44,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: SwapColors.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            user.handle,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: SwapColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton(
                      onPressed: () {
                        store.unblockUser(user.handle);
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              content: Text('Unblocked ${user.handle}'),
                            ),
                          );
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: SwapColors.ink,
                        side: const BorderSide(color: SwapColors.border),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Unblock',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
