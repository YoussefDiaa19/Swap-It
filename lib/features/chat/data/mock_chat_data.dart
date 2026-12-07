import '../models/chat_models.dart';

final List<ChatConversation> initialConversations = [
  ChatConversation(
    id: 'conv_1',
    displayName: 'Marcus Chen',
    handle: '@marcus_c',
    statusBadge: 'Swap Proposed',
    swapPairLabel: 'Leica M6 ↔ Sony A7 IV',
    lastMessage:
        'I can include the extra 35mm Voigtländer lens with the Sony A7 I...',
    timeLabel: '12m ago',
    itemTag: 'Offer',
    isOnline: true,
    hasUnread: true,
    isPendingOffer: true,
    activeOffer: const SwapOffer(
      id: 'offer_1',
      offeringTitle: 'Sony A7 IV Bo...',
      offeringSubtitle: 'Mint · ~4.2k shutter',
      requestingTitle: 'Leica M6 0.72x',
      requestingSubtitle: 'Black Chrome · Boxed',
      cashOffsetText: '+ \$150 balance offset proposed',
      status: SwapOfferStatus.pending,
    ),
    messages: [
      const ChatMessage(
        id: 'm_1',
        text:
            'Marcus Chen proposed a trade for Leica M6 0.72x\nSwapIt Escrow Guarantee active. Physical condition inspection & serial verification guaranteed prior to payout.',
        timeLabel: '',
        isMe: false,
        type: MessageType.escrowNotice,
      ),
      const ChatMessage(
        id: 'm_2',
        text:
            "Hey! Saw your listing for the Leica M6. I've got the Sony A7 IV body you're looking for with only ~4,200 shutter actuations, flawless condition with original box.",
        timeLabel: '10:14 AM',
        isMe: false,
      ),
      const ChatMessage(
        id: 'm_3',
        text:
            "Hey Marcus! That's super tempting. Does it come with any extra batteries or the peak design strap lugs?",
        timeLabel: '10:18 AM',
        isMe: true,
        isRead: true,
      ),
      const ChatMessage(
        id: 'm_4',
        text:
            'Yes! Includes 2 OEM Sony batteries, dual charger, and unused strap. I can also throw in the 35mm f/1.4 GM if you have any cash offset or that 35mm Summicron mentioned.',
        timeLabel: '10:22 AM',
        isMe: false,
      ),
      const ChatMessage(
        id: 'm_5',
        text:
            "I'd love that package. I just submitted the formal proposal with a \$150 balance offset to balance the value.",
        timeLabel: '10:25 AM',
        isMe: true,
        isRead: true,
      ),
      const ChatMessage(
        id: 'm_6',
        text: 'Formal Swap Proposal: Sony A7 IV + extras for Leica M6 0.72x',
        timeLabel: '10:26 AM',
        isMe: false,
        type: MessageType.swapProposal,
        offer: SwapOffer(
          id: 'offer_1',
          offeringTitle: 'Sony A7 IV Bo...',
          offeringSubtitle: 'Mint · ~4.2k shutter',
          requestingTitle: 'Leica M6 0.72x',
          requestingSubtitle: 'Black Chrome · Boxed',
          cashOffsetText: '+\$150 trade balance offset',
          status: SwapOfferStatus.pending,
        ),
      ),
    ],
  ),
  ChatConversation(
    id: 'conv_2',
    displayName: 'Elena Rostova',
    handle: '@elena_k',
    statusBadge: 'In Discussion',
    swapPairLabel: 'Margiela Tabi ↔ Rick Owens',
    lastMessage: 'Would you consider Rick Owens...',
    timeLabel: '2h ago',
    itemTag: 'Swap',
    isOnline: false,
    isPendingOffer: true,
    activeOffer: const SwapOffer(
      id: 'offer_2',
      offeringTitle: 'Rick Owens Ramones',
      offeringSubtitle: 'EU 42 · Very Good',
      requestingTitle: 'Margiela Tabi (42)',
      requestingSubtitle: 'Like New · Box',
      status: SwapOfferStatus.pending,
    ),
    messages: [
      const ChatMessage(
        id: 'm_201',
        text:
            'Would you consider Rick Owens Ramones in EU 42 for the Tabi boots?',
        timeLabel: 'Yesterday',
        isMe: false,
      ),
    ],
  ),
  ChatConversation(
    id: 'conv_3',
    displayName: 'Alex Reed',
    handle: '@alex_swaps',
    statusBadge: 'Trade Accepted · In Transit',
    swapPairLabel: 'AirPods Max ↔ iPad Pro',
    lastMessage: 'Tracking number added! Both ite...',
    timeLabel: 'Yesterday',
    itemTag: 'Escrow',
    isOnline: true,
    activeOffer: const SwapOffer(
      id: 'offer_3',
      offeringTitle: 'iPad Pro 11" M2',
      offeringSubtitle: '128GB · Space Gray',
      requestingTitle: 'AirPods Max Gray',
      requestingSubtitle: 'Excellent · Case',
      status: SwapOfferStatus.accepted,
    ),
    messages: [
      const ChatMessage(
        id: 'm_301',
        text:
            'Tracking number added! Both items are heading to escrow inspection.',
        timeLabel: 'Yesterday',
        isMe: false,
      ),
    ],
  ),
  ChatConversation(
    id: 'conv_4',
    displayName: 'Kofi Mensah',
    handle: '@beats_lab',
    statusBadge: 'Video clip attached',
    swapPairLabel: 'OP-1 Field ↔ Analog Rytm',
    lastMessage: 'Sent the condition video of the O...',
    timeLabel: '3d ago',
    itemTag: 'Clip',
    isOnline: false,
    activeOffer: const SwapOffer(
      id: 'offer_4',
      offeringTitle: 'Analog Rytm MKII',
      offeringSubtitle: 'Mint · Studio kept',
      requestingTitle: 'OP-1 Field Synth',
      requestingSubtitle: 'Good · DeckSaver',
      status: SwapOfferStatus.pending,
    ),
    messages: [
      const ChatMessage(
        id: 'm_401',
        text:
            'Sent the condition video of the OP-1 Field showing all encoders and screen.',
        timeLabel: '3d ago',
        isMe: false,
      ),
    ],
  ),
  ChatConversation(
    id: 'conv_5',
    displayName: 'David S.',
    handle: '@gamer_99',
    statusBadge: 'Completed',
    swapPairLabel: 'PS5 Console ↔ Switch OLED',
    lastMessage: 'Thanks for the smooth trade!...',
    timeLabel: 'Oct 14',
    itemTag: 'Done',
    isOnline: false,
    isCompleted: true,
    activeOffer: const SwapOffer(
      id: 'offer_5',
      offeringTitle: 'Switch OLED White',
      offeringSubtitle: 'Dock + 2 games',
      requestingTitle: 'PS5 Disc Edition',
      requestingSubtitle: '2 controllers',
      status: SwapOfferStatus.accepted,
    ),
    messages: [
      const ChatMessage(
        id: 'm_501',
        text: 'Thanks for the smooth trade! Escrow released cleanly.',
        timeLabel: 'Oct 14',
        isMe: false,
      ),
    ],
  ),
];