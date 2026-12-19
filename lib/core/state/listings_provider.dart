import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../features/home/models/mock_swap_items.dart';
import '../../features/home/models/swap_item.dart';
import '../../features/profile/models/my_listing.dart';
import '../config/supabase_config.dart';

/// Shared state for Home Feed, Item Details, Favorites, Create/Edit Listing, and
/// Profile Listings so every screen stays synchronized and backed by Supabase.
class ListingsProvider extends ChangeNotifier {
  static final RegExp _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  final List<SwapItem> _items;
  final List<MyListing> _myListings;

  bool _isLoading = false;
  String? _errorMessage;

  ListingsProvider({bool? seedWithMockData})
      : _items = (seedWithMockData ?? !SupabaseConfig.isInitialized)
            ? List<SwapItem>.from(mockSwapItems)
            : [],
        _myListings = (seedWithMockData ?? !SupabaseConfig.isInitialized)
            ? List<MyListing>.from(mockMyListings)
            : [];

  List<SwapItem> get feedItems => List.unmodifiable(_items);
  List<SwapItem> get favoriteItems =>
      List.unmodifiable(_items.where((item) => item.isFavorite));
  List<MyListing> get myListings => List.unmodifiable(_myListings);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  SwapItem? findById(String id) {
    final idx = _items.indexWhere((i) => i.id == id);
    if (idx != -1) return _items[idx];
    final myIdx = _myListings.indexWhere((l) => l.item.id == id);
    return myIdx != -1 ? _myListings[myIdx].item : null;
  }

  bool isFavorite(String itemId) => findById(itemId)?.isFavorite ?? false;

  /// Fetches real listings and the signed-in user's favorites & listings from Supabase.
  Future<void> refreshFromSupabase() async {
    final client = SupabaseConfig.clientOrNull;
    if (client == null) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final rows = await client
          .from('listings')
          .select(
            '*, profiles!listings_owner_id_fkey(username, full_name, avatar_url, is_verified)',
          )
          .order('created_at', ascending: false);

      final userId = client.auth.currentUser?.id;
      final Set<String> favoriteIds = {};
      if (userId != null) {
        final favRows = await client
            .from('favorites')
            .select('listing_id')
            .eq('user_id', userId);
        for (final row in favRows) {
          final lid = row['listing_id']?.toString();
          if (lid != null) favoriteIds.add(lid);
        }
      }

      final remoteFeed = <SwapItem>[];
      final remoteMine = <MyListing>[];

      for (final row in rows) {
        final parsed = SwapItem.fromMap(row);
        final item = parsed.copyWith(isFavorite: favoriteIds.contains(parsed.id));
        final modStatus = row['moderation_status'] as String? ?? 'approved';
        if (modStatus == 'approved') {
          remoteFeed.add(item);
        }
        if (userId != null && row['owner_id']?.toString() == userId) {
          final listingStatus = switch (row['listing_status'] as String?) {
            'in_trade' => ListingStatus.inTrade,
            'swapped' => ListingStatus.swapped,
            _ => ListingStatus.active,
          };
          remoteMine.add(
            MyListing(
              item: item,
              status: listingStatus,
              moderationStatus: modStatus,
              tradePartner: row['trade_partner'] as String?,
              addedAt: DateTime.tryParse(row['created_at'] as String? ?? '') ??
                  DateTime.now(),
            ),
          );
        }
      }

      _items
        ..clear()
        ..addAll(remoteFeed);
      _myListings
        ..clear()
        ..addAll(remoteMine);
    } catch (e) {
      _errorMessage = 'Failed to load listings from Supabase: $e';
      debugPrint(_errorMessage);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Toggles favorite status across Home Feed, Item Details, and Favorites tab.
  Future<void> toggleFavorite(String itemId) async {
    final idx = _items.indexWhere((i) => i.id == itemId);
    if (idx == -1) return;

    final updated = _items[idx].copyWith(isFavorite: !_items[idx].isFavorite);
    _items[idx] = updated;

    final myIdx = _myListings.indexWhere((l) => l.item.id == itemId);
    if (myIdx != -1) {
      _myListings[myIdx] = _myListings[myIdx].copyWith(item: updated);
    }
    notifyListeners();

    final client = SupabaseConfig.clientOrNull;
    final userId = client?.auth.currentUser?.id;
    if (client == null || userId == null || !_uuidRegex.hasMatch(itemId)) {
      return;
    }

    try {
      if (updated.isFavorite) {
        await client.from('favorites').upsert({
          'user_id': userId,
          'listing_id': itemId,
        });
      } else {
        await client
            .from('favorites')
            .delete()
            .eq('user_id', userId)
            .eq('listing_id', itemId);
      }
    } catch (e) {
      debugPrint('Supabase favorite sync skipped: $e');
    }
  }

  Future<void> setFavorite(String itemId, bool value) async {
    final current = findById(itemId);
    if (current == null || current.isFavorite == value) return;
    await toggleFavorite(itemId);
  }

  Future<void> _ensureProfileExists(SupabaseClient client, User user) async {
    final existing = await client
        .from('profiles')
        .select('id')
        .eq('id', user.id)
        .maybeSingle();
    if (existing != null) return;

    final email = (user.email ?? '').toLowerCase();
    final rawBase = (user.userMetadata?['username'] as String? ??
            email.split('@').first)
        .replaceFirst('@', '')
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9_]'), '_');
    final safeBase = rawBase.isEmpty ? 'trader' : rawBase;
    final suffix = user.id.replaceAll('-', '').substring(0, 4);
    try {
      await client.from('profiles').upsert({
        'id': user.id,
        'email': email,
        'full_name': user.userMetadata?['full_name'] as String? ??
            email.split('@').first,
        'username':
            '${safeBase.substring(0, safeBase.length > 16 ? 16 : safeBase.length)}_$suffix',
        'role': email == 'admin@gmail.com' ? 'admin' : 'user',
      }, onConflict: 'id');
    } catch (e) {
      debugPrint('Profile upsert skipped: $e');
    }
  }

  Future<List<String>> _uploadPhotosIfNeeded(
    SupabaseClient client,
    String userId,
    List<String> paths,
  ) async {
    final resolved = <String>[];
    for (var i = 0; i < paths.length; i++) {
      final path = paths[i];
      if (path.isEmpty) continue;
      if (path.startsWith('http://') ||
          path.startsWith('https://') ||
          path.startsWith('assets/')) {
        resolved.add(path);
        continue;
      }

      try {
        final file = File(path);
        if (!file.existsSync()) continue;
        final ext = path.split('.').last.toLowerCase();
        final objectPath =
            '$userId/listing_${DateTime.now().millisecondsSinceEpoch}_$i.${ext.isEmpty ? 'jpg' : ext}';
        final bytes = await file.readAsBytes();
        await client.storage.from('listing-photos').uploadBinary(
              objectPath,
              bytes,
              fileOptions: const FileOptions(),
            );
        resolved.add(
          client.storage.from('listing-photos').getPublicUrl(objectPath),
        );
      } catch (e) {
        debugPrint('Photo upload skipped for $path: $e');
        resolved.add(path);
      }
    }
    return resolved;
  }

  /// CREATE: Publishes a new listing to Home Feed, Profile, and Supabase `listings`.
  /// Returns `true` on success; on failure sets [errorMessage] and returns `false`.
  Future<bool> publishListing(SwapItem newItem) async {
    _errorMessage = null;
    final client = SupabaseConfig.clientOrNull;

    if (client == null) {
      _items.insert(0, newItem);
      _myListings.insert(
        0,
        MyListing(
          item: newItem,
          status: ListingStatus.active,
          addedAt: DateTime.now(),
        ),
      );
      notifyListeners();
      return true;
    }

    final user = client.auth.currentUser;
    if (user == null) {
      _errorMessage = 'Please sign in before publishing a listing.';
      notifyListeners();
      return false;
    }

    try {
      await _ensureProfileExists(client, user);
      final uploadedImages = await _uploadPhotosIfNeeded(
        client,
        user.id,
        newItem.additionalImages.isNotEmpty
            ? newItem.additionalImages
            : (newItem.imageUrl.isNotEmpty ? [newItem.imageUrl] : []),
      );

      final itemToSave = newItem.copyWith(
        ownerId: user.id,
        imageUrl: uploadedImages.isNotEmpty ? uploadedImages.first : '',
        additionalImages: uploadedImages,
      );

      final payload = itemToSave.toMap(ownerId: user.id)
        ..['moderation_status'] = 'pending';

      final inserted = await client
          .from('listings')
          .insert(payload)
          .select(
            '*, profiles!listings_owner_id_fkey(username, full_name, avatar_url, is_verified)',
          )
          .single();

      final savedItem = SwapItem.fromMap(inserted);
      // Pending listings await Admin approval before entering the public Home Feed.
      _myListings.insert(
        0,
        MyListing(
          item: savedItem,
          status: ListingStatus.active,
          moderationStatus: 'pending',
          addedAt: DateTime.now(),
        ),
      );
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to save listing to database: $e';
      debugPrint(_errorMessage);
      notifyListeners();
      return false;
    }
  }

  /// UPDATE: Updates an existing listing's fields in local state and Supabase `listings`.
  Future<bool> updateListingDetails(SwapItem updatedItem) async {
    _errorMessage = null;
    final client = SupabaseConfig.clientOrNull;
    final user = client?.auth.currentUser;

    var finalItem = updatedItem;
    if (client != null && user != null && _uuidRegex.hasMatch(updatedItem.id)) {
      try {
        final uploadedImages = await _uploadPhotosIfNeeded(
          client,
          user.id,
          updatedItem.additionalImages.isNotEmpty
              ? updatedItem.additionalImages
              : (updatedItem.imageUrl.isNotEmpty ? [updatedItem.imageUrl] : []),
        );
        finalItem = updatedItem.copyWith(
          imageUrl: uploadedImages.isNotEmpty ? uploadedImages.first : '',
          additionalImages: uploadedImages,
        );

        await client.from('listings').update({
          'title': finalItem.title,
          'short_title': finalItem.shortTitle,
          'category': finalItem.category,
          'condition': finalItem.condition,
          'condition_detail': finalItem.conditionDetail,
          'brand': finalItem.brand,
          'estimated_value': finalItem.estimatedValue,
          'year_or_model': finalItem.yearOrModel,
          'feature_badge': finalItem.featureBadge,
          'location': finalItem.location,
          'description': finalItem.description,
          'image_url': finalItem.imageUrl,
          'additional_images': finalItem.additionalImages,
          'wishlist_summary': finalItem.wishlistSummary,
          'priorities': finalItem.priorities.map((p) => p.toMap()).toList(),
          'cash_offset_allowed': finalItem.cashOffsetAllowed,
          'updated_at': DateTime.now().toIso8601String(),
        }).eq('id', finalItem.id);
      } catch (e) {
        _errorMessage = 'Failed to update listing: $e';
        debugPrint(_errorMessage);
        notifyListeners();
        return false;
      }
    }

    final feedIdx = _items.indexWhere((i) => i.id == finalItem.id);
    if (feedIdx != -1) {
      _items[feedIdx] = finalItem;
    }
    final myIdx = _myListings.indexWhere((l) => l.item.id == finalItem.id);
    if (myIdx != -1) {
      _myListings[myIdx] = _myListings[myIdx].copyWith(item: finalItem);
    }
    notifyListeners();
    return true;
  }

  /// UPDATE: Updates listing status in local state and Supabase `listings`.
  Future<void> updateMyListingStatus(
    MyListing target,
    ListingStatus newStatus, {
    String? tradePartner,
  }) async {
    final idx = _myListings.indexOf(target);
    if (idx == -1) return;
    _myListings[idx] = target.copyWith(
      status: newStatus,
      tradePartner: tradePartner,
    );
    notifyListeners();

    final client = SupabaseConfig.clientOrNull;
    final itemId = target.item.id;
    if (client == null || !_uuidRegex.hasMatch(itemId)) return;

    final statusValue = switch (newStatus) {
      ListingStatus.active => 'active',
      ListingStatus.inTrade => 'in_trade',
      ListingStatus.swapped => 'swapped',
    };

    try {
      await client.from('listings').update({
        'listing_status': statusValue,
        'trade_partner': tradePartner,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', itemId);
    } catch (e) {
      debugPrint('Supabase listing update skipped: $e');
    }
  }

  /// DELETE: Removes listing from local state and Supabase `listings`.
  int removeMyListing(MyListing target) {
    final idx = _myListings.indexOf(target);
    if (idx == -1) return -1;
    _myListings.removeAt(idx);
    _items.removeWhere((i) => i.id == target.item.id);
    notifyListeners();

    final client = SupabaseConfig.clientOrNull;
    final itemId = target.item.id;
    if (client != null && _uuidRegex.hasMatch(itemId)) {
      client.from('listings').delete().eq('id', itemId).catchError((e) {
        debugPrint('Supabase listing delete skipped: $e');
      });
    }
    return idx;
  }

  void restoreMyListing(MyListing target, int index) {
    _myListings.insert(index.clamp(0, _myListings.length), target);
    if (!_items.any((i) => i.id == target.item.id)) {
      _items.insert(0, target.item);
    }
    notifyListeners();
  }

  Future<void> submitReport({
    required String reportType,
    String? listingId,
    String? chatId,
    String? reportedUserId,
    required String reportedHandle,
    required String reason,
    required String subject,
    String details = '',
    bool isSevere = false,
    List<String> reportedMessages = const [],
  }) async {
    final client = SupabaseConfig.clientOrNull;
    final reporterId = client?.auth.currentUser?.id;
    if (client == null || reporterId == null) return;

    try {
      await client.from('reports').insert({
        'report_type': reportType,
        if (listingId != null && _uuidRegex.hasMatch(listingId))
          'listing_id': listingId,
        if (chatId != null && _uuidRegex.hasMatch(chatId)) 'chat_id': chatId,
        if (reportedUserId != null && _uuidRegex.hasMatch(reportedUserId))
          'reported_user_id': reportedUserId,
        'reported_handle': reportedHandle,
        'reporter_id': reporterId,
        'reason': reason,
        'subject': subject,
        'details': details,
        'is_severe': isSevere,
        'reported_messages': reportedMessages,
      });
    } catch (e) {
      debugPrint('Supabase report insert skipped: $e');
    }
  }
}
