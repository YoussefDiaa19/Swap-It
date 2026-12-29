/// Represents a specific trade priority item that the owner is seeking.
class SwapPriority {
  final int rank; // 1, 2, 3
  final String title;
  final String subtitle;

  const SwapPriority({
    required this.rank,
    required this.title,
    required this.subtitle,
  });

  Map<String, dynamic> toMap() => {
        'rank': rank,
        'title': title,
        'subtitle': subtitle,
      };

  factory SwapPriority.fromMap(Map<String, dynamic> map) => SwapPriority(
        rank: map['rank'] as int? ?? 1,
        title: map['title'] as String? ?? '',
        subtitle: map['subtitle'] as String? ?? '',
      );
}

/// Key product specification (e.g. Category, Brand, Value Est., Year).
class ItemSpec {
  final String label;
  final String value;

  const ItemSpec({
    required this.label,
    required this.value,
  });
}

/// Data model representing a peer-to-peer item available for trade.
class SwapItem {
  final String id;
  final String? ownerId;
  final String title;
  final String shortTitle;
  final String condition; // e.g. "MINT", "LIKE NEW", "EXCELLENT", "GOOD"
  final String conditionDetail; // e.g. "MINT CONDITION"
  final String location; // e.g. "Brooklyn, NY"
  final String timeAgo; // e.g. "2h ago"
  final String imageUrl;
  final List<String> additionalImages;
  final bool isVerifiedGear;
  final String? featureBadge; // e.g. "0.72x Magnification"
  final String category; // e.g. "Photography", "Electronics", "Fashion"
  final String brand;
  final String estimatedValue;
  final String yearOrModel;
  final String description;
  final String ownerUsername; // e.g. "@marcus_c"
  final String ownerName;
  final String? ownerAvatarUrl;
  final bool isProOwner;
  final double ownerRating;
  final int ownerSwapsCount;
  final String memberSince;
  final String wishlistSummary; // e.g. "Sony A7 IV or Fuji X100V"
  final List<SwapPriority> priorities;
  final bool cashOffsetAllowed;
  final bool isFavorite;

  const SwapItem({
    required this.id,
    this.ownerId,
    required this.title,
    required this.shortTitle,
    required this.condition,
    required this.conditionDetail,
    required this.location,
    required this.timeAgo,
    required this.imageUrl,
    this.additionalImages = const [],
    this.isVerifiedGear = false,
    this.featureBadge,
    required this.category,
    required this.brand,
    required this.estimatedValue,
    required this.yearOrModel,
    required this.description,
    required this.ownerUsername,
    required this.ownerName,
    this.ownerAvatarUrl,
    this.isProOwner = false,
    this.ownerRating = 5.0,
    this.ownerSwapsCount = 0,
    required this.memberSince,
    required this.wishlistSummary,
    this.priorities = const [],
    this.cashOffsetAllowed = true,
    this.isFavorite = false,
  });

  /// Converts this item to a JSON map for Supabase `listings`.
  Map<String, dynamic> toMap({required String ownerId}) => {
        'owner_id': ownerId,
        'title': title,
        'short_title': shortTitle,
        'category': category,
        'condition': condition,
        'condition_detail': conditionDetail,
        'brand': brand,
        'estimated_value': estimatedValue,
        'year_or_model': yearOrModel,
        'description': description,
        'location': location,
        'image_url': imageUrl,
        'additional_images': additionalImages,
        'is_verified_gear': isVerifiedGear,
        'feature_badge': featureBadge,
        'wishlist_summary': wishlistSummary,
        'priorities': priorities.map((p) => p.toMap()).toList(),
        'cash_offset_allowed': cashOffsetAllowed,
      };

  /// Parses a Supabase `listings` row (with optional joined `profiles` map).
  factory SwapItem.fromMap(Map<String, dynamic> map) {
    // Owner profile comes back nested under 'profiles' from the foreign-key join.
    final profile = map['profiles'] as Map<String, dynamic>?;
    final rawPriorities = map['priorities'] as List<dynamic>? ?? const [];
    final rawImages = map['additional_images'] as List<dynamic>? ?? const [];
    final username = profile?['username'] as String? ?? 'trader';

    // Map each DB column to the Dart SwapItem field with safe null fallbacks.
    return SwapItem(
      id: map['id']?.toString() ?? '',
      ownerId: map['owner_id']?.toString(),
      title: map['title'] as String? ?? '',
      shortTitle: map['short_title'] as String? ?? (map['title'] as String? ?? ''),
      condition: map['condition'] as String? ?? 'GOOD',
      conditionDetail: map['condition_detail'] as String? ?? 'GOOD CONDITION',
      location: map['location'] as String? ?? '',
      timeAgo: 'Recently',
      imageUrl: map['image_url'] as String? ?? '',
      additionalImages: rawImages.map((e) => e.toString()).toList(),
      isVerifiedGear: map['is_verified_gear'] as bool? ?? false,
      featureBadge: map['feature_badge'] as String?,
      category: map['category'] as String? ?? 'Electronics',
      brand: map['brand'] as String? ?? '-',
      estimatedValue: map['estimated_value'] as String? ?? '-',
      yearOrModel: map['year_or_model'] as String? ?? '-',
      description: map['description'] as String? ?? '',
      ownerUsername: username.startsWith('@') ? username : '@$username',
      ownerName: profile?['full_name'] as String? ?? username,
      ownerAvatarUrl: profile?['avatar_url'] as String?,
      isProOwner: profile?['is_verified'] as bool? ?? false,
      wishlistSummary: map['wishlist_summary'] as String? ?? '',
      priorities: rawPriorities
          .whereType<Map<String, dynamic>>()
          .map(SwapPriority.fromMap)
          .toList(),
      cashOffsetAllowed: map['cash_offset_allowed'] as bool? ?? true,
      memberSince: 'Member 2026',
    );
  }

  /// Copy with helper for UI updates and editing
  SwapItem copyWith({
    String? ownerId,
    String? title,
    String? shortTitle,
    String? condition,
    String? conditionDetail,
    String? location,
    String? category,
    String? brand,
    String? estimatedValue,
    String? yearOrModel,
    String? featureBadge,
    String? description,
    String? wishlistSummary,
    List<SwapPriority>? priorities,
    bool? cashOffsetAllowed,
    bool? isFavorite,
    String? imageUrl,
    List<String>? additionalImages,
  }) {
    return SwapItem(
      id: id,
      ownerId: ownerId ?? this.ownerId,
      title: title ?? this.title,
      shortTitle: shortTitle ?? this.shortTitle,
      condition: condition ?? this.condition,
      conditionDetail: conditionDetail ?? this.conditionDetail,
      location: location ?? this.location,
      timeAgo: timeAgo,
      imageUrl: imageUrl ?? this.imageUrl,
      additionalImages: additionalImages ?? this.additionalImages,
      isVerifiedGear: isVerifiedGear,
      featureBadge: featureBadge ?? this.featureBadge,
      category: category ?? this.category,
      brand: brand ?? this.brand,
      estimatedValue: estimatedValue ?? this.estimatedValue,
      yearOrModel: yearOrModel ?? this.yearOrModel,
      description: description ?? this.description,
      ownerUsername: ownerUsername,
      ownerName: ownerName,
      ownerAvatarUrl: ownerAvatarUrl,
      isProOwner: isProOwner,
      ownerRating: ownerRating,
      ownerSwapsCount: ownerSwapsCount,
      memberSince: memberSince,
      wishlistSummary: wishlistSummary ?? this.wishlistSummary,
      priorities: priorities ?? this.priorities,
      cashOffsetAllowed: cashOffsetAllowed ?? this.cashOffsetAllowed,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }
}
