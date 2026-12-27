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
    if (message.notification == null && message.data.isNotEmpty) {
      final title = message.data['title']?.toString() ?? 'SwapIt';
      final body = message.data['body']?.toString() ?? '';
      if (body.isNotEmpty) {
        final plugin = FlutterLocalNotificationsPlugin();
        const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
        await plugin.initialize(const InitializationSettings(android: androidInit));
        final chatId = message.data['chat_id']?.toString();
        final payload = (chatId != null && chatId.isNotEmpty) ? 'chat:$chatId' : null;
        await plugin.show(
          DateTime.now().millisecondsSinceEpoch % 100000,
          title,
          body,
          const NotificationDetails(
            android: AndroidNotificationDetails(
              PushNotificationService._channelId,
              PushNotificationService._channelName,
              channelDescription: PushNotificationService._channelDesc,
              importance: Importance.high,
              priority: Priority.high,
            ),
          ),
          payload: payload,
        );
      }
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
  String? _pendingChatId;
  String? _pendingSenderName;
  AuthProvider? _authProvider;
  SettingsProvider? _settingsProvider;
  RealtimeChannel? _realtimeChannel;
  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<RemoteMessage>? _onMessageSub;
  StreamSubscription<RemoteMessage>? _onMessageOpenedSub;

  final List<AppNotificationItem> _notifications = [];
  final Set<String> _surfacedListingNotifIds = {};

  List<AppNotificationItem> get notifications =>
      List.unmodifiable(_notifications);

  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  String? get fcmToken => _fcmToken;
  bool get isFirebaseReady => _firebaseReady;
  String? get pendingChatId => _pendingChatId;
  String? get pendingSenderName => _pendingSenderName;

  /// Suppresses duplicate tray popups for messages inside the open chat room.
  void setActiveChatPeer(String? peerName) {
    _activeChatPeerName = peerName;
  }

  Future<bool> isSystemNotificationAllowed() async {
    if (kIsWeb) return true;
    try {
      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final androidEnabled = await androidPlugin?.areNotificationsEnabled();
      if (androidEnabled != null) return androidEnabled;
      final settings =
          await FirebaseMessaging.instance.getNotificationSettings();
      return settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional;
    } catch (_) {
      return true;
    }
  }

  /// Requests OS notification permission and persists the FCM token for the signed-in account.
  Future<bool> enableNotificationsFromSettings() async {
    if (kIsWeb) {
      await _settingsProvider?.update(pushNotificationsEnabled: true);
      return true;
    }
    var granted = true;
    try {
      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final androidGranted = await androidPlugin?.requestNotificationsPermission();
      final messaging = FirebaseMessaging.instance;
      final fcmSettings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      final osEnabled = await androidPlugin?.areNotificationsEnabled();
      granted = (osEnabled ?? androidGranted ?? true) &&
          (fcmSettings.authorizationStatus == AuthorizationStatus.authorized ||
              fcmSettings.authorizationStatus ==
                  AuthorizationStatus.provisional);

      if (granted) {
        // ignore: deprecated_member_use
        final token = await messaging.getToken();
        if (token != null && token.isNotEmpty) {
          _fcmToken = token;
          await _authProvider?.saveFcmToken(token);
        } else if (_fcmToken != null && _fcmToken!.isNotEmpty) {
          await _authProvider?.saveFcmToken(_fcmToken!);
        }
      }
    } catch (e) {
      debugPrint('Enable notifications skipped: $e');
    }

    await _settingsProvider?.update(pushNotificationsEnabled: granted);
    notifyListeners();
    return granted;
  }

  /// Disables app push alerts and removes this device's FCM token from `profiles`.
  Future<void> disableNotificationsFromSettings() async {
    await _settingsProvider?.update(pushNotificationsEnabled: false);
    await _authProvider?.clearFcmToken();
    notifyListeners();
  }

  void clearPendingChatTarget() {
    _pendingChatId = null;
    _pendingSenderName = null;
  }

  void _handleNotificationPayload(String? payload) {
    if (payload == null || payload.isEmpty) return;
    if (payload.startsWith('chat:')) {
      _pendingChatId = payload.substring(5);
      _pendingSenderName = null;
      notifyListeners();
    } else if (payload.startsWith('sender:')) {
      _pendingSenderName = payload.substring(7);
      _pendingChatId = null;
      notifyListeners();
    }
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
      await _localNotifications.initialize(
        initSettings,
        onDidReceiveNotificationResponse: (details) =>
            _handleNotificationPayload(details.payload),
      );

      final launchDetails =
          await _localNotifications.getNotificationAppLaunchDetails();
      if (launchDetails?.didNotificationLaunchApp == true) {
        _handleNotificationPayload(
          launchDetails?.notificationResponse?.payload,
        );
      }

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
      if (_fcmToken != null && _authProvider != null) {
        await _authProvider!.saveFcmToken(_fcmToken!);
      }

      // ignore: deprecated_member_use
      _tokenRefreshSub = messaging.onTokenRefresh.listen((newToken) {
        _fcmToken = newToken;
        _authProvider?.saveFcmToken(newToken);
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
        final type = (message.data['type'] as String?) ??
            (title.startsWith('Listing ') ? 'listing' : 'broadcast');
        if (_shouldSuppressMessageAlert(title: title, body: body, type: type)) {
          return;
        }
        showLocalNotification(
          title: title,
          body: body,
          type: type,
          chatId: message.data['chat_id']?.toString(),
        );
      });

      _onMessageOpenedSub = FirebaseMessaging.onMessageOpenedApp.listen((msg) {
        final cid = msg.data['chat_id']?.toString();
        if (cid != null && cid.isNotEmpty) {
          _handleNotificationPayload('chat:$cid');
        } else {
          final title =
              msg.notification?.title ?? msg.data['title']?.toString() ?? '';
          if (title.startsWith('New message from ')) {
            _handleNotificationPayload(
              'sender:${title.substring('New message from '.length)}',
            );
          }
        }
      });

      final initialMsg = await messaging.getInitialMessage();
      if (initialMsg != null) {
        final cid = initialMsg.data['chat_id']?.toString();
        if (cid != null && cid.isNotEmpty) {
          _handleNotificationPayload('chat:$cid');
        } else {
          final title =
              initialMsg.notification?.title ??
              initialMsg.data['title']?.toString() ??
              '';
          if (title.startsWith('New message from ')) {
            _handleNotificationPayload(
              'sender:${title.substring('New message from '.length)}',
            );
          }
        }
      }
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
          if (type == 'listing' && dedupId != null) {
            _surfacedListingNotifIds.add(dedupId);
          }
          if (_shouldSuppressMessageAlert(title: title, body: body, type: type)) {
            return;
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

  bool _shouldSuppressMessageAlert({
    required String title,
    required String body,
    required String type,
  }) {
    if (type != 'message') return false;
    if (_activeChatPeerName != null &&
        title == 'New message from $_activeChatPeerName') {
      return true;
    }
    final now = DateTime.now();
    return _notifications.any(
      (n) =>
          n.type == 'message' &&
          n.title == title &&
          n.body == body &&
          now.difference(n.createdAt).inSeconds.abs() <= 12,
    );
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
          final title = row['title'] as String? ?? 'Notification';
          final body = row['body'] as String? ?? '';
          final isRead = row['is_read'] as bool? ?? false;
          final type = bcId != null
              ? 'broadcast'
              : (title.startsWith('Listing ') ? 'listing' : 'message');
          seenIds.add(id);
          if (bcId != null && bcId.isNotEmpty) seenBroadcastIds.add(bcId);
          loaded.add(
            AppNotificationItem(
              id: id,
              title: title,
              body: body,
              type: type,
              createdAt:
                  DateTime.tryParse(row['created_at'] as String? ?? '') ??
                  DateTime.now(),
              isRead: isRead,
            ),
          );
          if (type == 'listing' &&
              !isRead &&
              !_surfacedListingNotifIds.contains(id)) {
            _surfacedListingNotifIds.add(id);
            showLocalNotification(
              id: id,
              title: title,
              body: body,
              type: 'listing',
            );
            client
                .from('user_notifications')
                .update({'is_read': true})
                .eq('id', id)
                .catchError((_) {});
          }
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
    String? chatId,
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
    String? chatId,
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
    if (settings != null && !settings.pushNotificationsEnabled) return;
    try {
      const androidDetails = AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDesc,
        importance: Importance.high,
        priority: Priority.high,
      );
      const details = NotificationDetails(android: androidDetails);
      String? payload;
      if (chatId != null && chatId.isNotEmpty) {
        payload = 'chat:$chatId';
      } else if (type == 'message' && title.startsWith('New message from ')) {
        payload = 'sender:${title.substring('New message from '.length)}';
      }
      await _localNotifications.show(
        itemId.hashCode.abs() % 100000,
        title,
        body,
        details,
        payload: payload,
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
    _onMessageOpenedSub?.cancel();
    super.dispose();
  }
}
