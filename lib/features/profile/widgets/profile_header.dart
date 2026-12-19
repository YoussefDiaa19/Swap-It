import 'package:flutter/material.dart';
import '../../../core/theme/swap_colors.dart';
import '../../../core/widgets/user_avatar.dart';
import '../models/user_profile.dart';

/// Avatar, name, handle, location and bio block at the top of the profile.
class ProfileHeader extends StatelessWidget {
  final UserProfile user;
  final VoidCallback onAvatarTap;

  const ProfileHeader({
    super.key,
    required this.user,
    required this.onAvatarTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Semantics(
              button: true,
              label: 'Edit profile photo',
              child: GestureDetector(
                onTap: onAvatarTap,
                child: Stack(
                  children: [
                    UserAvatar(imageUrl: user.avatarUrl, size: 76),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: SwapColors.ink,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: const Icon(
                          Icons.edit_rounded,
                          size: 12,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.fullName,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: SwapColors.ink,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '@${user.username}',
                    style: const TextStyle(fontSize: 13, color: SwapColors.muted),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 14,
                        color: SwapColors.muted,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          user.location.trim().isNotEmpty
                              ? '${user.location} · ${user.memberSince}'
                              : user.memberSince,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: SwapColors.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        if (user.bio.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            user.bio,
            style: const TextStyle(
              fontSize: 14,
              color: SwapColors.ink,
              height: 1.45,
            ),
          ),
        ],
      ],
    );
  }
}
