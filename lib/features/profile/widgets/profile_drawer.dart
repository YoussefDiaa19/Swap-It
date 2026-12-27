import 'package:flutter/material.dart';
import '../../../core/theme/swap_colors.dart';
import '../../../core/widgets/user_avatar.dart';
import '../models/user_profile.dart';

/// Right-side menu from the profile ☰ button:
/// user header, Edit Profile / Settings / Privacy / Terms / Help,
/// and a red "Log Out" button pinned at the bottom.
class ProfileDrawer extends StatelessWidget {
  final UserProfile user;
  final int? swapsCompleted;
  final VoidCallback onEditProfile;
  final VoidCallback onSettings;
  final VoidCallback onPrivacyPolicy;
  final VoidCallback onTerms;
  final VoidCallback onHelp;
  final VoidCallback onLogOut;

  const ProfileDrawer({
    super.key,
    required this.user,
    this.swapsCompleted,
    required this.onEditProfile,
    required this.onSettings,
    required this.onPrivacyPolicy,
    required this.onTerms,
    required this.onHelp,
    required this.onLogOut,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    return Drawer(
      backgroundColor: c.surface,
      width: 300,
      shape: const RoundedRectangleBorder(),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
              child: Row(
                children: [
                  UserAvatar(imageUrl: user.avatarUrl, size: 36),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                '@${user.username}',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: c.ink,
                                ),
                              ),
                            ),
                            if (user.isVerified) ...[
                              const SizedBox(width: 4),
                              Icon(Icons.verified, size: 15, color: c.ink),
                            ],
                          ],
                        ),
                        Text(
                          () {
                            final count = swapsCompleted ?? user.swapsCompleted;
                            return count == 1
                                ? '1 Swap Completed'
                                : '$count Swaps Completed';
                          }(),
                          style: TextStyle(fontSize: 12, color: c.muted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close menu',
                    icon: Icon(Icons.close_rounded, color: c.inkSoft),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const Divider(),
            const SizedBox(height: 8),
            _DrawerItem(
                icon: Icons.edit_outlined,
                label: 'Edit Profile',
                onTap: onEditProfile),
            _DrawerItem(
                icon: Icons.settings_outlined,
                label: 'Settings',
                onTap: onSettings),
            _DrawerItem(
                icon: Icons.shield_outlined,
                label: 'Privacy Policy',
                onTap: onPrivacyPolicy),
            _DrawerItem(
                icon: Icons.description_outlined,
                label: 'Terms & Conditions',
                onTap: onTerms),
            _DrawerItem(
                icon: Icons.help_outline_rounded,
                label: 'Help & Support',
                onTap: onHelp),
            const Spacer(),
            const Divider(),
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                height: 48,
                child: TextButton.icon(
                  onPressed: onLogOut,
                  style: TextButton.styleFrom(
                    backgroundColor: c.fill,
                    foregroundColor: c.danger,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.logout_rounded, size: 20),
                  label: const Text(
                    'Log Out',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    return ListTile(
      leading: Icon(icon, size: 22, color: c.inkSoft),
      title: Text(
        label,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: c.ink,
        ),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      horizontalTitleGap: 12,
      onTap: onTap,
    );
  }
}
