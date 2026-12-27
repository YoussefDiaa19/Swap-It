import 'package:flutter/material.dart';
import '../../../core/theme/swap_colors.dart';
import '../../home/widgets/swap_item_image.dart';
import '../models/my_listing.dart';

/// Actions available from the "•••" menu on a listing card.
enum ListingAction { edit, markSwapped, relist, delete }

/// Grid card for one of the user's own listings (profile "My Listings").
class MyListingCard extends StatelessWidget {
  final MyListing listing;
  final VoidCallback onTap;
  final ValueChanged<ListingAction> onAction;

  const MyListingCard({
    super.key,
    required this.listing,
    required this.onTap,
    required this.onAction,
  });

  String get _footerLabel => switch (listing.status) {
        ListingStatus.active => 'LOOKING FOR',
        ListingStatus.inTrade => 'IN TRADE WITH',
        ListingStatus.swapped => 'SWAPPED WITH',
      };

  String get _footerValue => listing.status == ListingStatus.active
      ? listing.item.wishlistSummary
      : (listing.tradePartner ?? '—');

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    final item = listing.item;

    return Material(
      color: c.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: c.border),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  SwapItemImage(imageUrl: item.imageUrl),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Badge(text: item.condition),
                        if (listing.moderationStatus != 'approved') ...[
                          const SizedBox(height: 6),
                          _Badge(
                            text: listing.moderationStatus == 'rejected'
                                ? 'REJECTED'
                                : 'PENDING REVIEW',
                            dark: true,
                          ),
                        ] else if (listing.status == ListingStatus.active &&
                            listing.offersCount > 0) ...[
                          const SizedBox(height: 6),
                          _Badge(
                            text:
                                '${listing.offersCount} OFFER${listing.offersCount == 1 ? '' : 'S'}',
                            icon: Icons.local_offer_rounded,
                            dark: true,
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (listing.status != ListingStatus.active)
                    Positioned(
                      bottom: 8,
                      left: 8,
                      child: _StatusBadge(status: listing.status),
                    ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: _MoreMenu(status: listing.status, onSelected: onAction),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: c.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.brand,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: c.muted),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: c.fill,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _footerLabel,
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: c.muted,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _footerValue,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: c.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;
  final IconData? icon;
  final bool dark;

  const _Badge({required this.text, this.icon, this.dark = false});

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    final fg = dark ? c.onInk : c.ink;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: dark ? c.ink : c.surface,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 10, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: fg,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final ListingStatus status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    final isSwapped = status == ListingStatus.swapped;
    final color = isSwapped ? c.success : c.warning;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isSwapped ? Icons.check_circle_rounded : Icons.hourglass_top_rounded,
            size: 11,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            isSwapped ? 'SWAPPED' : 'IN TRADE',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _MoreMenu extends StatelessWidget {
  final ListingStatus status;
  final ValueChanged<ListingAction> onSelected;

  const _MoreMenu({required this.status, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    return PopupMenuButton<ListingAction>(
      tooltip: 'Listing options',
      color: c.surface,
      onSelected: onSelected,
      padding: EdgeInsets.zero,
      position: PopupMenuPosition.under,
      icon: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: c.surface,
          shape: BoxShape.circle,
          boxShadow: const [BoxShadow(color: Color(0x1A000000), blurRadius: 4)],
        ),
        child: Icon(Icons.more_horiz_rounded, size: 16, color: c.ink),
      ),
      itemBuilder: (_) => [
        if (status == ListingStatus.active) ...[
          const PopupMenuItem(
            value: ListingAction.edit,
            child: _MenuRow(icon: Icons.edit_outlined, text: 'Edit listing'),
          ),
          const PopupMenuItem(
            value: ListingAction.markSwapped,
            child: _MenuRow(
              icon: Icons.check_circle_outline,
              text: 'Mark as swapped',
            ),
          ),
        ],
        if (status == ListingStatus.swapped)
          const PopupMenuItem(
            value: ListingAction.relist,
            child: _MenuRow(icon: Icons.replay_rounded, text: 'List again'),
          ),
        if (status != ListingStatus.inTrade)
          const PopupMenuItem(
            value: ListingAction.delete,
            child: _MenuRow(
              icon: Icons.delete_outline,
              text: 'Delete',
              isDanger: true,
            ),
          ),
      ],
    );
  }
}

class _MenuRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool isDanger;

  const _MenuRow({
    required this.icon,
    required this.text,
    this.isDanger = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    final color = isDanger ? c.danger : c.ink;
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 10),
        Text(text, style: TextStyle(color: color)),
      ],
    );
  }
}
