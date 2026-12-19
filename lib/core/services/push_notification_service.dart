import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';
import '../state/auth_provider.dart';
import '../state/settings_provider.dart';

/// Represents a notification shown in the user's or admin's notification inbox.
class AppNotificationItem {
  final String id;
  final String title;
  final String body;
  final String type; // 'broadcast', 'message', 'swap', 'system'
  final DateTime createdAt;
  final bool isRead;

  const AppNotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.createdAt,
    this.isRead = false,
  });

  AppNotificationItem copyWith({bool? isRead}) {
    return AppNotificationItem(
      id: id,
      title: title,
      body: body,
      type: type,
      createdAt: createdAt,
      isRead: isRead ?? this.isRead,
    );
  }
}

/// Top-level handler required by Firebase Messaging for background/terminated alerts.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (e) {
    debugPrint('Background Firebase init skipped: $e');
  }
}

/// Handles Firebase Cloud Messaging (FCM), local Android notification tray alerts,
/// and Supabase Realtime notification delivery for broadcasts and chat messages.
class PushNotificationService extends ChangeNotifier {
  PushNotificationService();

  static const String _channelId = 'swapit_channel';
  static const String _channelName = 'SwapIt Notifications';
  static const String _channelDesc =
      'Push alerts for swap offers, chat messages, and announcements.';

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _firebaseReady = false;
  String? _fcmToken;
  String? _activeChatPeerName;
  AuthProvider? _authProvider;
  SettingsProvider? _settingsProvider;
  RealtimeChannel? _realtimeChannel;
  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<RemoteMessage>? _onMessageSub;

  final List<AppNotificationItem> _notifications = [];

  List<AppNotificationItem> get notifications =>
      List.unmodifiable(_notifications);

  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  String? get fcmToken => _fcmToken;
  bool get isFirebaseReady => _firebaseReady;

  /// Suppresses duplicate tray popups for messages inside the open chat room.
  void setActiveChatPeer(String? peerName) {
    _activeChatPeerName = peerName;
  }

  /// Initializes local notifications, Firebase Messaging (when configured),
  /// and Supabase Realtime listeners. Safe to call in tests.
  Future<void> initialize({
    AuthProvider? authProvider,
    SettingsProvider? settingsProvider,
  }) async {
    _authProvider = authProvider;
    _settingsProvider = settingsProvider;
    if (_initialized) {
      await refreshNotifications();
      _subscribeToRealtime();
      return;
    }
    _initialized = true;

    await _initLocalNotifications();
    await _initFirebaseMessaging();
    await refreshNotifications();
    _subscribeToRealtime();
  }

  /// Re-binds the current authenticated user after login/logout.
  Future<void> onAuthChanged(AuthProvider authProvider) async {
    _authProvider = authProvider;
    if (_fcmToken != null && !authProvider.isGuest) {
      await authProvider.saveFcmToken(_fcmToken!);
    }
    await refreshNotifications();
    _subscribeToRealtime();
  }

  Future<void> _initLocalNotifications() async {
    if (kIsWeb) return;
    try {
      const androidSettings = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );
      const initSettings = InitializationSettings(android: androidSettings);
      await _localNotifications.initialize(initSettings);

      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidPlugin?.requestNotificationsPermission();
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: _channelDesc,
          importance: Importance.high,
        ),
      );
    } catch (e) {
      debugPrint('Local notifications init skipped: $e');
    }
  }

  Future<void> _initFirebaseMessaging() async {
    if (kIsWeb) return;
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _firebaseReady = true;

      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      // ignore: deprecated_member_use
      _fcmToken = await messaging.getToken();
      if (_fcmToken != null &&
          _authProvider != null &&
          !_authProvider!.isGuest) {
        await _authProvider!.saveFcmToken(_fcmToken!);
      }

      // ignore: deprecated_member_use
      _tokenRefreshSub = messaging.onTokenRefresh.listen((newToken) {
        _fcmToken = newToken;
        if (_authProvider != null && !_authProvider!.isGuest) {
          _authProvider!.saveFcmToken(newToken);
        }
        notifyListeners();
      });

      _onMessageSub = FirebaseMessaging.onMessage.listen((message) {
        final title =
            message.notification?.title ??
            (message.data['title'] as String?) ??
            'SwapIt Update';
        final body =
            message.notification?.body ??
            (message.data['body'] as String?) ??
            'You have a new notification.';
        showLocalNotification(
          title: title,
          body: body,
          type: (message.data['type'] as String?) ?? 'broadcast',
        );
      });
    } catch (e) {
      debugPrint('Firebase Messaging init skipped (non-device env): $e');
    }
  }

  void _subscribeToRealtime() {
    final client = SupabaseConfig.clientOrNull;
    if (client == null) return;

    _realtimeChannel?.unsubscribe();
    final uid = client.auth.currentUser?.id;

    final channel = client.channel('swapit_notifications_${uid ?? 'guest'}');

    if (uid != null) {
      channel.onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'user_notifications',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'user_id',
          value: uid,
        ),
        callback: (payload) {
          final row = payload.newRecord;
          final bcId = row['broadcast_id']?.toString();
          final dedupId = bcId != null ? 'bc_$bcId' : row['id']?.toString();
          final title = row['title'] as String? ?? 'New Notification';
          final body = row['body'] as String? ?? '';
          final type = bcId != null
              ? 'broadcast'
              : (title.startsWith('Listing ') ? 'listing' : 'message');
          if (type == 'message') {
            if (_activeChatPeerName != null &&
                title == 'New message from $_activeChatPeerName') {
              return;
            }
            final now = DateTime.now();
            final recentlyShown = _notifications.any(
              (n) =>
                  n.type == 'message' &&
                  n.title == title &&
                  n.body == body &&
                  now.difference(n.createdAt).inSeconds.abs() <= 12,
            );
            if (recentlyShown) return;
          }
          showLocalNotification(
            id: dedupId,
            title: title,
            body: body,
            type: type,
          );
        },
      );
    }

    channel.subscribe();
    _realtimeChannel = channel;
  }

  /// Loads persisted user notifications and recent admin broadcasts from Supabase.
  Future<void> refreshNotifications() async {
    final client = SupabaseConfig.clientOrNull;
    if (client == null) return;

    final uid = client.auth.currentUser?.id;
    final loaded = <AppNotificationItem>[];
    final seenIds = <String>{};
    final seenBroadcastIds = <String>{};

    try {
      if (uid != null) {
        final rows = await client
            .from('user_notifications')
            .select()
            .eq('user_id', uid)
            .order('created_at', ascending: false)
            .limit(40) as List<dynamic>;

        for (final raw in rows) {
          final row = raw as Map<String, dynamic>;
          final id = row['id'].toString();
          final bcId = row['broadcast_id']?.toString();
          seenIds.add(id);
          if (bcId != null && bcId.isNotEmpty) seenBroadcastIds.add(bcId);
          loaded.add(
            AppNotificationItem(
              id: id,
              title: row['title'] as String? ?? 'Notification',
              body: row['body'] as String? ?? '',
              type: bcId != null ? 'broadcast' : 'message',
              createdAt:
                  DateTime.tryParse(row['created_at'] as String? ?? '') ??
                  DateTime.now(),
              isRead: row['is_read'] as bool? ?? false,
            ),
          );
        }
      }

      if (uid != null) {
        final broadcasts = await client
            .from('broadcast_notifications')
            .select()
            .eq('is_cancelled', false)
            .order('created_at', ascending: false)
            .limit(15) as List<dynamic>;

        for (final raw in broadcasts) {
          final row = raw as Map<String, dynamic>;
          final rawBcId = row['id'].toString();
          final id = 'bc_$rawBcId';
          if (seenIds.contains(id) || seenBroadcastIds.contains(rawBcId)) {
            continue;
          }
          loaded.add(
            AppNotificationItem(
              id: id,
              title: row['title'] as String? ?? 'Announcement',
              body: row['message'] as String? ?? '',
              type: 'broadcast',
              createdAt:
                  DateTime.tryParse(row['created_at'] as String? ?? '') ??
                  DateTime.now(),
              isRead: false,
            ),
          );
        }
      }

      loaded.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      _notifications
        ..clear()
        ..addAll(loaded);
      notifyListeners();
    } catch (e) {
      debugPrint('Refresh notifications skipped: $e');
    }
  }

  /// Marks all inbox notifications as read in memory and in Supabase.
  Future<void> markAllAsRead() async {
    for (var i = 0; i < _notifications.length; i++) {
      _notifications[i] = _notifications[i].copyWith(isRead: true);
    }
    notifyListeners();

    final client = SupabaseConfig.clientOrNull;
    final uid = client?.auth.currentUser?.id;
    if (client == null || uid == null) return;

    try {
      await client
          .from('user_notifications')
          .update({'is_read': true})
          .eq('user_id', uid)
          .eq('is_read', false);
    } catch (e) {
      debugPrint('Mark notifications read skipped: $e');
    }
  }

  /// Sends a notification row to a chat recipient so their device alerts immediately.
  Future<void> notifyChatRecipient({
    required String recipientId,
    required String senderName,
    required String messageText,
  }) async {
    final client = SupabaseConfig.clientOrNull;
    final senderId = client?.auth.currentUser?.id;
    if (client == null ||
        senderId == null ||
        recipientId.isEmpty ||
        recipientId == senderId) {
      return;
    }

    try {
      await client.from('user_notifications').insert({
        'user_id': recipientId,
        'title': 'New message from $senderName',
        'body': messageText,
      });
    } catch (e) {
      debugPrint('Notify chat recipient skipped: $e');
    }
  }

  /// Displays a local notification banner and adds it to the in-app inbox.
  Future<void> showLocalNotification({
    String? id,
    required String title,
    required String body,
    String type = 'system',
  }) async {
    final itemId = id ?? 'local_${DateTime.now().microsecondsSinceEpoch}';
    if (!_notifications.any((n) => n.id == itemId)) {
      _notifications.insert(
        0,
        AppNotificationItem(
          id: itemId,
          title: title,
          body: body,
          type: type,
          createdAt: DateTime.now(),
          isRead: false,
        ),
      );
      notifyListeners();
    }

    if (kIsWeb) return;
    final settings = _settingsProvider;
    if (settings != null && type == 'message') {
      final isOffer = body.toLowerCase().contains('swap') ||
          body.toLowerCase().contains('offer');
      if (isOffer && !settings.offerAlerts) return;
      if (!isOffer && !settings.messageAlerts) return;
    }
    try {
      const androidDetails = AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDesc,
        importance: Importance.high,
        priority: Priority.high,
      );
      const details = NotificationDetails(android: androidDetails);
      await _localNotifications.show(
        itemId.hashCode.abs() % 100000,
        title,
        body,
        details,
      );
    } catch (e) {
      debugPrint('Show local notification skipped: $e');
    }
  }

  @override
  void dispose() {
    _realtimeChannel?.unsubscribe();
    _tokenRefreshSub?.cancel();
    _onMessageSub?.cancel();
    super.dispose();
  }
}
