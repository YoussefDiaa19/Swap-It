import 'package:flutter/material.dart';
import '../../../core/theme/swap_colors.dart';
import '../../../core/widgets/user_avatar.dart';

/// Top bar with brand logo, items counter, and profile avatar.
class HomeHeader extends StatelessWidget {
  final int itemsCount;
  final String? avatarUrl;
  final VoidCallback? onProfileAvatarTap;

  const HomeHeader({
    super.key,
    this.itemsCount = 0,
    this.avatarUrl,
    this.onProfileAvatarTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 16, right: 16, top: 8, bottom: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.swap_horiz_rounded,
                    color: c.ink,
                    size: 26,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'SwapIt',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: c.ink,
                      letterSpacing: -0.4,
                    ),
                  ),
                ],
              ),
              Text(
                'SWAPIT',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: c.ink,
                  letterSpacing: 1.2,
                ),
              ),
              GestureDetector(
                onTap: onProfileAvatarTap,
                child: UserAvatar(
                  imageUrl: avatarUrl,
                  size: 34,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: c.ink,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '$itemsCount ITEMS LISTED TODAY',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: c.muted,
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
