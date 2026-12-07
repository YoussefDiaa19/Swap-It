import 'package:flutter/material.dart';
import '../models/chat_models.dart';
import 'swap_proposal_card.dart';

class DateDivider extends StatelessWidget {
  final String label;

  const DateDivider({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFFECECEE),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: Colors.black54,
            ),
          ),
        ),
      ),
    );
  }
}

class ChatBubbleItem extends StatelessWidget {
  final ChatMessage message;
  final void Function(String offerId)? onAcceptOffer;
  final void Function(String offerId)? onDeclineOffer;

  const ChatBubbleItem({
    super.key,
    required this.message,
    this.onAcceptOffer,
    this.onDeclineOffer,
  });

  @override
  Widget build(BuildContext context) {
    if (message.type == MessageType.escrowNotice) {
      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF3F3F5),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.verified_user_outlined, size: 18, color: Colors.black87),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message.text,
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.4,
                  color: Colors.black87,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (message.type == MessageType.swapProposal && message.offer != null) {
      final offer = message.offer!;
      return InChatSwapProposalCard(
        offer: offer,
        onAccept: onAcceptOffer != null ? () => onAcceptOffer!(offer.id) : null,
        onDecline: onDeclineOffer != null ? () => onDeclineOffer!(offer.id) : null,
      );
    }

    final isMe = message.isMe;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment:
            isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.74,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isMe ? Colors.black : const Color(0xFFF1F1F3),
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(16),
                topRight: const Radius.circular(16),
                bottomLeft: Radius.circular(isMe ? 16 : 4),
                bottomRight: Radius.circular(isMe ? 4 : 16),
              ),
            ),
            child: Text(
              message.text,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.38,
                color: isMe ? Colors.white : Colors.black87,
              ),
            ),
          ),
          if (message.timeLabel.isNotEmpty) ...[
            const SizedBox(height: 3),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  message.timeLabel,
                  style: const TextStyle(fontSize: 11, color: Colors.black45),
                ),
                if (isMe) ...[
                  const SizedBox(width: 4),
                  Icon(
                    Icons.done_all,
                    size: 14,
                    color: message.isRead ? Colors.black87 : Colors.black38,
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}