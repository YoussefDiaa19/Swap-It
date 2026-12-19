import 'package:flutter/material.dart';
import '../models/chat_models.dart';

/// Top pinned swap offer bar shown at the top of the 1-on-1 chat room.
class PinnedSwapOfferBar extends StatelessWidget {
  final SwapOffer offer;
  final VoidCallback onManageOffer;

  const PinnedSwapOfferBar({
    super.key,
    required this.offer,
    required this.onManageOffer,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: const BoxDecoration(
        color: Color(0xFFF7F7F8),
        border: Border(bottom: BorderSide(color: Color(0xFFE5E5E7))),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _ItemMiniSummary(
                  badgeText: 'YOU',
                  title: offer.offeringTitle,
                  subtitle: offer.offeringSubtitle,
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Icon(Icons.swap_horiz, size: 20, color: Colors.black87),
              ),
              Expanded(
                child: _ItemMiniSummary(
                  badgeText: 'THEIR',
                  badgeDark: true,
                  title: offer.requestingTitle,
                  subtitle: offer.requestingSubtitle,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: Colors.black87,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _statusText(offer.status),
                  style: const TextStyle(fontSize: 12, color: Colors.black87),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              ElevatedButton(
                onPressed: onManageOffer,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Manage Offer',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    SizedBox(width: 4),
                    Icon(Icons.arrow_forward, size: 14),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _statusText(SwapOfferStatus status) {
    switch (status) {
      case SwapOfferStatus.pending:
        return 'Offer Pending · Escrow Protected';
      case SwapOfferStatus.accepted:
        return 'Offer Accepted · Escrow Active';
      case SwapOfferStatus.declined:
        return 'Offer Declined';
      case SwapOfferStatus.withdrawn:
        return 'Offer Withdrawn';
    }
  }
}

class _ItemMiniSummary extends StatelessWidget {
  final String badgeText;
  final bool badgeDark;
  final String title;
  final String subtitle;

  const _ItemMiniSummary({
    required this.badgeText,
    this.badgeDark = false,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: badgeDark ? Colors.black : const Color(0xFFE5E5E7),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            badgeText,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: badgeDark ? Colors.white : Colors.black87,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                ),
              ),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, color: Colors.black54),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Interactive swap proposal card rendered directly inside the chat timeline.
class InChatSwapProposalCard extends StatelessWidget {
  final SwapOffer offer;
  final VoidCallback? onAccept;
  final VoidCallback? onDecline;

  const InChatSwapProposalCard({
    super.key,
    required this.offer,
    this.onAccept,
    this.onDecline,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFDADADF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.swap_horiz, size: 18, color: Colors.black),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'SWAP PROPOSAL OFFER',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: Colors.black87,
                  ),
                ),
              ),
              _StatusPill(status: offer.status),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF6F6F8),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'OFFERING',
                        style: TextStyle(fontSize: 10, color: Colors.black54),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        offer.offeringTitle,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        offer.offeringSubtitle,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(Icons.arrow_forward, size: 18),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'FOR ITEM',
                        style: TextStyle(fontSize: 10, color: Colors.black54),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        offer.requestingTitle,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        offer.requestingSubtitle,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (offer.cashOffsetText != null) ...[
            const SizedBox(height: 8),
            Text(
              offer.cashOffsetText!,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ],
          if (offer.status == SwapOfferStatus.pending &&
              onAccept != null &&
              onDecline != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onDecline,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.black,
                      side: const BorderSide(color: Color(0xFFD0D0D5)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text('Decline'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: onAccept,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text('Accept Swap'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final SwapOfferStatus status;

  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    String label;
    switch (status) {
      case SwapOfferStatus.pending:
        label = 'PENDING';
      case SwapOfferStatus.accepted:
        label = 'ACCEPTED';
      case SwapOfferStatus.declined:
        label = 'DECLINED';
      case SwapOfferStatus.withdrawn:
        label = 'WITHDRAWN';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFECECEE),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: Colors.black87,
        ),
      ),
    );
  }
}