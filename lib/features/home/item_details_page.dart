import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/config/supabase_config.dart';
import '../../core/services/push_notification_service.dart';
import '../../core/state/auth_provider.dart';
import '../../core/state/chat_provider.dart';
import '../../core/state/listings_provider.dart';
import '../../core/state/provider_ext.dart';
import '../../core/theme/swap_colors.dart';
import '../../core/widgets/report_sheet.dart';
import '../../core/widgets/user_avatar.dart';
import '../auth/sign_in_page.dart';
import '../chat/screens/chat_room_screen.dart';
import '../create_listing/create_listing_page.dart';
import '../profile/models/my_listing.dart';
import 'models/swap_item.dart';
import 'widgets/swap_item_image.dart';

/// Item details screen matching Image 2 exactly.
///
/// Features:
/// - Breadcrumb bar & quick actions (share, more)
/// - Hero dark photo gallery with verified gear badge & magnification tag
/// - Condition badge + location + timestamp
/// - Ranked 3-priority wishlist cards with cash offset notice
/// - 2x2 specification badges (Category, Brand, Estimated Value, Year)
/// - Full item description
/// - SwapIt Escrow Guarantee banner
/// - Verified owner profile card with PRO badge and rating
/// - Sticky bottom bar with Favorite toggle and "Propose a Swap" button
class ItemDetailsPage extends StatefulWidget {
  final SwapItem item;

  const ItemDetailsPage({
    super.key,
    required this.item,
  });

  @override
  State<ItemDetailsPage> createState() => _ItemDetailsPageState();
}

class _ItemDetailsPageState extends State<ItemDetailsPage> {
  late bool _isFavorite;
  int _currentImageIndex = 0;

  @override
  void initState() {
    super.initState();
    _isFavorite = widget.item.isFavorite;
  }

  /// True when the currently logged-in user owns this listing (disables swapping/reporting self).
  bool get _isOwnListing {
    final auth = maybeRead<AuthProvider>(context);
    if (auth == null || auth.isGuest) return false; // Guests never own listings
    final uid = auth.currentUserId;
    if (uid != null && widget.item.ownerId != null) {
      return widget.item.ownerId == uid;
    }
    // Fallback username match for offline/mock items
    return '@${auth.currentUser.username}'.toLowerCase() ==
        widget.item.ownerUsername.toLowerCase();
  }

  Future<bool> _ensureSignedIn() async {
    final auth = maybeRead<AuthProvider>(context);
    if (auth == null || !auth.isGuest) return true;
    final ok = await showSignInSheet(context);
    return ok == true && mounted && !auth.isGuest;
  }

  /// Opens the swap proposal bottom sheet showing only admin-approved owned items.
  Future<void> _onProposeSwapTap() async {
    // Guests must sign in before proposing a swap.
    if (!await _ensureSignedIn()) return;
    if (!mounted) return;

    final listingsProvider = maybeRead<ListingsProvider>(context);
    final allOwned = listingsProvider?.myListings ??
        (SupabaseConfig.isInitialized ? const <MyListing>[] : mockMyListings);
    // Filter out pending/rejected/swapped listings so only approved active items can be offered.
    final approvedOwned = allOwned
        .where(
          (l) =>
              l.status == ListingStatus.active &&
              l.moderationStatus == 'approved',
        )
        .map((l) => l.item)
        .toList();
    // Track pending count so we can explain why an item isn't selectable yet.
    final pendingCount =
        allOwned.where((l) => l.moderationStatus == 'pending').length;

    final sheetPalette = context.swapColors;
    final result =
        await showModalBottomSheet<({SwapItem? offeredItem, String cashTopUp})>(
      context: context,
      isScrollControlled: true,
      backgroundColor: sheetPalette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _ItemOfferSheet(
        targetItem: widget.item,
        activeOwned: approvedOwned,
        pendingCount: pendingCount,
      ),
    );
    if (!mounted || result == null) return;
    await _openChatFromProposal(
      offeredItem: result.offeredItem,
      cashTopUp: result.cashTopUp,
    );
  }

  Future<void> _openChatFromProposal({
    required SwapItem? offeredItem,
    String? cashTopUp,
  }) async {
    final chatProvider = maybeRead<ChatProvider>(context);
    final authProvider = maybeRead<AuthProvider>(context);
    final pushService = maybeRead<PushNotificationService>(context);
    if (chatProvider != null) {
      final conversation = await chatProvider.startOrOpenSwapChat(
        widget.item,
        offeredItem: offeredItem,
        cashTopUp: cashTopUp,
        pushService: pushService,
        senderName: authProvider?.currentUser.fullName,
      );
      if (!mounted) return;
      if (conversation == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFFDC2626),
            content: Text(
              chatProvider.errorMessage ?? 'Unable to start swap chat.',
            ),
          ),
        );
        return;
      }
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatRoomScreen(conversation: conversation),
        ),
      ).then((updated) {
        if (updated != null) {
          chatProvider.updateConversation(updated);
        }
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Swap proposal initiated for ${widget.item.title}!',
          ),
          duration: const Duration(seconds: 2),
          backgroundColor: const Color(0xFF111827),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    final item = widget.item;

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: c.ink),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Item Details',
          style: TextStyle(
            color: c.ink,
            fontSize: 17,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.2,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Share',
            icon: Icon(
              Icons.share_outlined,
              size: 20,
              color: c.inkSoft,
            ),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              final text =
                  'Check out ${item.title} (${item.condition}) on SwapIt by ${item.ownerUsername}';
              await Clipboard.setData(ClipboardData(text: text));
              if (!mounted) return;
              messenger.showSnackBar(
                const SnackBar(
                  content: Text('Listing details copied to clipboard!'),
                ),
              );
            },
          ),
          _buildMoreMenuButton(c),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),

                  // Hero Photo Showcase with Overlays
                  _buildPhotoShowcase(c, item),

                  const SizedBox(height: 18),

                  // Title
                  Text(
                    item.title,
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: c.ink,
                      letterSpacing: -0.4,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Condition pill + Location and timestamp
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: c.ink,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          item.conditionDetail,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: c.onInk,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Icon(
                        Icons.location_on_outlined,
                        size: 15,
                        color: c.muted,
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          '${item.location} · ${item.timeAgo}',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: c.muted,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 22),

                  // "LOOKING TO SWAP FOR:" Section
                  _buildLookingForSection(c, item),

                  const SizedBox(height: 22),

                  // Specs 2x2 Grid
                  _buildSpecsGrid(c, item),

                  const SizedBox(height: 22),

                  // Item Description Section
                  Text(
                    'Item Description',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: c.ink,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.description,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: c.inkSoft,
                      height: 1.55,
                    ),
                  ),

                  const SizedBox(height: 20),

                  // User / Owner Profile Card
                  _buildOwnerCard(c, item),

                  const SizedBox(height: 14),

                  // Verified trade disclaimer
                  Row(
                    children: [
                      Icon(
                        Icons.verified_outlined,
                        size: 15,
                        color: c.subtle,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Trades on SwapIt are 100% peer-to-peer verified. Always review trade receipts.',
                          style: TextStyle(
                            fontSize: 11,
                            color: c.subtle,
                            height: 1.3,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
      // Sticky Bottom Action Bar
      bottomNavigationBar: _buildBottomActionBar(c),
    );
  }

  /// Builds the top-right 3-dot menu (Edit for own listing, Report for other users' listings).
  Widget _buildMoreMenuButton(SwapPalette c) {
    return PopupMenuButton<String>(
      tooltip: 'More options',
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: c.border),
      ),
      onSelected: (value) {
        if (value == 'report') {
          _onReportListingTap();
        } else if (value == 'edit') {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => CreateListingPage(existingItem: widget.item),
            ),
          );
        }
      },
      // Show "Edit Listing" to the owner; show "Report Listing" to everyone else.
      itemBuilder: (context) => _isOwnListing
          ? [
              PopupMenuItem<String>(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(
                      Icons.edit_outlined,
                      size: 18,
                      color: c.ink,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Edit Listing',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: c.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ]
          : [
              PopupMenuItem<String>(
                value: 'report',
                child: Row(
                  children: [
                    Icon(
                      Icons.flag_outlined,
                      size: 18,
                      color: c.danger,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Report Listing',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: c.danger,
                      ),
                    ),
                  ],
                ),
              ),
            ],
      icon: Icon(
        Icons.more_vert_rounded,
        size: 20,
        color: c.inkSoft,
      ),
    );
  }

  /// Opens the shared Report Sheet with listing-specific reasons and saves the chosen reason to Supabase.
  Future<void> _onReportListingTap() async {
    if (!await _ensureSignedIn()) return;
    if (!mounted) return;
    final listings = maybeRead<ListingsProvider>(context);
    final submission = await showReportSheet(
      context,
      title: 'Report Listing',
      subtitle: 'Tell us why you are reporting "${widget.item.title}".',
      reasons: const [
        'Prohibited or restricted item',
        'Misleading description or fake photos',
        'Suspected scam or fraud',
        'Spam or duplicate listing',
        'Inappropriate or offensive content',
        'Other',
      ],
      successMessage:
          'Listing reported successfully. Our safety team will review it.',
    );
    if (submission != null) {
      // Flag scam / prohibited / fraud reports as severe so Admin sees high priority.
      final rLower = submission.reason.toLowerCase();
      final severe = rLower.contains('scam') ||
          rLower.contains('prohibited') ||
          rLower.contains('fraud');
      await listings?.submitReport(
        reportType: 'listing',
        listingId: widget.item.id,
        reportedUserId: widget.item.ownerId,
        reportedHandle: widget.item.ownerUsername,
        reason: submission.reason,
        subject: widget.item.title,
        details: submission.details,
        isSevere: severe,
      );
    }
  }

  /// Dark background hero photo card with Verified Gear, Feature tag,
  /// swipeable PageView, and accurate carousel dots only when > 1 image.
  Widget _buildPhotoShowcase(SwapPalette c, SwapItem item) {
    // Combine primary image + non-duplicate extra images for swiping.
    final images = <String>[
      if (item.imageUrl.trim().isNotEmpty) item.imageUrl.trim(),
      ...item.additionalImages
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty && e != item.imageUrl.trim()),
    ];
    if (images.isEmpty) {
      images.add(item.imageUrl);
    }

    return Container(
      height: 300,
      decoration: BoxDecoration(
        color: const Color(0xFF18181B),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.border, width: 0.6),
      ),
      child: Stack(
        children: [
          // Horizontal swipe gallery; updates _currentImageIndex for the bottom dots.
          PageView.builder(
            itemCount: images.length,
            onPageChanged: (index) =>
                setState(() => _currentImageIndex = index),
            itemBuilder: (_, index) => Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SwapItemImage(
                  imageUrl: images[index],
                  height: 270,
                  fit: BoxFit.contain,
                  fallbackIcon: Icons.camera_alt_rounded,
                ),
              ),
            ),
          ),

          // Top-Left: "✔ Verified Gear" Pill
          if (item.isVerifiedGear)
            Positioned(
              top: 14,
              left: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.15),
                    width: 0.8,
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check_circle,
                      size: 13,
                      color: Colors.white,
                    ),
                    SizedBox(width: 5),
                    Text(
                      'Verified Gear',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Top-Right: Feature Pill (e.g. "0.72x Magnification")
          if (item.featureBadge != null)
            Positioned(
              top: 14,
              right: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.15),
                    width: 0.8,
                  ),
                ),
                child: Text(
                  item.featureBadge!,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),

          // Bottom-Center: Carousel Indicator Dots (only when > 1 image)
          if (images.length > 1)
            Positioned(
              bottom: 12,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(images.length, (index) {
                  final isActive = index == _currentImageIndex;
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: isActive ? 7 : 6,
                    height: isActive ? 7 : 6,
                    decoration: BoxDecoration(
                      color: isActive
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.35),
                      shape: BoxShape.circle,
                    ),
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }

  /// "LOOKING TO SWAP FOR:" section with ranked priorities and cash offset note
  Widget _buildLookingForSection(SwapPalette c, SwapItem item) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header Row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(
                  Icons.swap_horiz_rounded,
                  size: 18,
                  color: c.ink,
                ),
                const SizedBox(width: 6),
                Text(
                  'LOOKING TO SWAP FOR:',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: c.ink,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: c.fill,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: c.border, width: 0.8),
              ),
              child: Text(
                '${item.priorities.length} Priorities',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: c.inkSoft,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        // Priorities List Cards
        ...item.priorities.map((priority) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: c.surfaceAlt,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: c.border, width: 0.8),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Rank number badge (e.g. 1, 2, 3)
                  Container(
                    width: 20,
                    height: 20,
                    margin: const EdgeInsets.only(top: 1, right: 10),
                    decoration: BoxDecoration(
                      color: c.ink,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        '${priority.rank}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: c.onInk,
                        ),
                      ),
                    ),
                  ),
                  // Title + Subtitle
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          priority.title,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: c.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          priority.subtitle,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: c.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )),

        if (item.cashOffsetAllowed) ...[
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(
                Icons.payments_outlined,
                size: 15,
                color: c.muted,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Cash offset open for the right trade balance.',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontStyle: FontStyle.italic,
                    color: c.muted,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  /// 2x2 specification badges (Category, Brand, Value Est., Year)
  Widget _buildSpecsGrid(SwapPalette c, SwapItem item) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildSpecBox(c, 'Category:', item.category),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildSpecBox(c, 'Brand:', item.brand),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildSpecBox(c, 'Value Est.:', item.estimatedValue),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildSpecBox(c, 'Year:', item.yearOrModel),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSpecBox(SwapPalette c, String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: c.surfaceAlt,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.border, width: 0.8),
      ),
      child: RichText(
        overflow: TextOverflow.ellipsis,
        text: TextSpan(
          style: const TextStyle(fontSize: 12),
          children: [
            TextSpan(
              text: '$label ',
              style: TextStyle(
                color: c.muted,
                fontWeight: FontWeight.w500,
              ),
            ),
            TextSpan(
              text: value,
              style: TextStyle(
                color: c.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Owner profile card with avatar and View Profile button
  Widget _buildOwnerCard(SwapPalette c, SwapItem item) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.border, width: 0.8),
      ),
      child: Row(
        children: [
          UserAvatar(
            imageUrl: item.ownerAvatarUrl,
            size: 44,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      item.ownerUsername,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: c.ink,
                      ),
                    ),
                    if (item.isProOwner) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: c.ink,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'PRO',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: c.onInk,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  item.ownerSwapsCount > 0
                      ? '${item.ownerSwapsCount} swaps · ${item.memberSince}'
                      : item.memberSince,
                  style: TextStyle(
                    fontSize: 11,
                    color: c.muted,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (!_isOwnListing)
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                minimumSize: const Size(0, 32),
                side: BorderSide(color: c.border, width: 1),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () {
                final allFeed = maybeRead<ListingsProvider>(context)?.feedItems ??
                    const <SwapItem>[];
                final ownerItems = allFeed
                    .where(
                      (i) => i.ownerUsername.toLowerCase() ==
                          item.ownerUsername.toLowerCase(),
                    )
                    .toList();
                showModalBottomSheet<void>(
                  context: context,
                  backgroundColor: c.surface,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                  ),
                  builder: (ctx) {
                    final sc = ctx.swapColors;
                    return SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                UserAvatar(imageUrl: item.ownerAvatarUrl, size: 48),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.ownerName,
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                          color: sc.ink,
                                        ),
                                      ),
                                      Text(
                                        '${item.ownerUsername} · ${item.memberSince}',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: sc.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (item.isProOwner)
                                  const Chip(
                                    label: Text('Verified', style: TextStyle(fontSize: 11)),
                                    visualDensity: VisualDensity.compact,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Text(
                              '${ownerItems.length} active listing(s)',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: sc.ink,
                              ),
                            ),
                            if (ownerItems.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Text(
                                'Active Listings',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: sc.muted,
                                ),
                              ),
                              const SizedBox(height: 6),
                              ...ownerItems.take(3).map(
                                (other) => ListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(other.title, style: TextStyle(color: sc.ink)),
                                  subtitle: Text(
                                    '${other.condition} · ${other.category}',
                                    style: TextStyle(color: sc.muted),
                                  ),
                                  trailing: Icon(Icons.chevron_right_rounded, size: 18, color: sc.subtle),
                                  onTap: () {
                                    Navigator.pop(ctx);
                                    if (other.id != item.id) {
                                      Navigator.pushReplacement(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => ItemDetailsPage(item: other),
                                        ),
                                      );
                                    }
                                  },
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
              child: Text(
                'View Profile',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: c.ink,
                ),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: c.fill,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Your Listing',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: c.muted,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Sticky Bottom Action Bar with Heart and Propose a Swap button
  Widget _buildBottomActionBar(SwapPalette c) {
    final listings = maybeWatch<ListingsProvider>(context);
    final isFav = listings != null
        ? (listings.findById(widget.item.id)?.isFavorite ?? _isFavorite)
        : _isFavorite;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(
          top: BorderSide(color: c.border, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            // Heart Favorite Button
            GestureDetector(
              onTap: () async {
                if (!await _ensureSignedIn()) return;
                if (!mounted) return;
                if (listings != null) {
                  await listings.toggleFavorite(widget.item.id);
                } else {
                  setState(() => _isFavorite = !_isFavorite);
                }
                if (!mounted) return;
                final nextFav = listings != null ? !isFav : _isFavorite;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      nextFav ? 'Saved to Favorites' : 'Removed from Favorites',
                    ),
                    duration: const Duration(seconds: 1),
                  ),
                );
              },
              child: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: c.border, width: 1),
                ),
                child: Icon(
                  isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  color: isFav ? c.danger : c.ink,
                  size: 22,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: c.ink,
                    foregroundColor: c.onInk,
                    disabledBackgroundColor: c.border,
                    disabledForegroundColor: c.muted,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  // Disable Propose a Swap when viewing your own listing (null onPressed disables ElevatedButton).
                  onPressed: _isOwnListing ? null : _onProposeSwapTap,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _isOwnListing
                            ? Icons.inventory_2_outlined
                            : Icons.swap_horiz_rounded,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _isOwnListing ? 'Your Listing' : 'Propose a Swap',
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ],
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

class _ItemOfferSheet extends StatefulWidget {
  final SwapItem targetItem;
  final List<SwapItem> activeOwned;
  final int pendingCount;

  const _ItemOfferSheet({
    required this.targetItem,
    required this.activeOwned,
    this.pendingCount = 0,
  });

  @override
  State<_ItemOfferSheet> createState() => _ItemOfferSheetState();
}

class _ItemOfferSheetState extends State<_ItemOfferSheet> {
  final _cashController = TextEditingController();
  late SwapItem? _selectedOffer =
      widget.activeOwned.isNotEmpty ? widget.activeOwned.first : null;

  @override
  void dispose() {
    _cashController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    return SingleChildScrollView(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: c.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Icon(
                Icons.swap_horiz_rounded,
                color: c.ink,
                size: 24,
              ),
              const SizedBox(width: 8),
              Text(
                'Propose a Swap',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: c.ink,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Select an item from your listed belongings to offer to ${widget.targetItem.ownerUsername} for their ${widget.targetItem.title}.',
            style: TextStyle(
              fontSize: 13,
              color: c.muted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Choose from "My Listed Items"',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: c.inkSoft,
            ),
          ),
          const SizedBox(height: 10),
          if (widget.activeOwned.isEmpty)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: c.surfaceAlt,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: c.border),
              ),
              child: Text(
                widget.pendingCount > 0
                    ? 'No approved listings yet. ${widget.pendingCount} listing(s) are waiting for admin approval before they can be offered.'
                    : 'No approved active listings yet. Create a listing first (requires admin approval) or send a direct swap message.',
                style: TextStyle(fontSize: 12.5, color: c.muted),
              ),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 200),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: widget.activeOwned.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, index) {
                  final owned = widget.activeOwned[index];
                  final isSelected = _selectedOffer?.id == owned.id;
                  return InkWell(
                    onTap: () => setState(() => _selectedOffer = owned),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: isSelected ? c.fill : c.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected ? c.ink : c.border,
                        ),
                      ),
                      child: Row(
                        children: [
                          SwapItemImage(
                            imageUrl: owned.imageUrl,
                            width: 42,
                            height: 42,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  owned.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: c.ink,
                                  ),
                                ),
                                Text(
                                  owned.condition,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: c.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            isSelected
                                ? Icons.check_circle_rounded
                                : Icons.radio_button_unchecked_rounded,
                            color: isSelected ? c.ink : c.subtle,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          const SizedBox(height: 14),
          TextField(
            controller: _cashController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: TextStyle(fontSize: 14, color: c.ink),
            decoration: InputDecoration(
              labelText: 'Cash top-up (optional)',
              hintText: 'Amount to add if trading up',
              prefixText: 'EGP ',
              filled: true,
              fillColor: c.surfaceAlt,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: c.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: c.border),
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: c.ink,
                foregroundColor: c.onInk,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: widget.activeOwned.isEmpty
                  ? null
                  : () {
                      FocusScope.of(context).unfocus();
                      Navigator.pop(context, (
                        offeredItem: _selectedOffer,
                        cashTopUp: _cashController.text.trim(),
                      ));
                    },
              child: const Text(
                'Continue with Proposal',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: c.ink,
                side: BorderSide(color: c.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () {
                FocusScope.of(context).unfocus();
                Navigator.pop(context, (
                  offeredItem: null,
                  cashTopUp: '',
                ));
              },
              child: const Text(
                'Chat First (No Offer Yet)',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
