import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/config/supabase_config.dart';
import 'core/services/push_notification_service.dart';
import 'core/state/auth_provider.dart';
import 'core/state/blocked_users_store.dart';
import 'core/state/chat_provider.dart';
import 'core/state/drafts_provider.dart';
import 'core/state/listings_provider.dart';
import 'core/state/settings_provider.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/auth_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseConfig.initialize();
  runApp(const SwapItApp());
}

/// Root widget for the SwapIt application.
///
/// Registers app-wide [Provider]s, configures Material 3 theming, initializes
/// push notifications, and launches [AdminNavWrapper] or [MainNavWrapper].
class SwapItApp extends StatefulWidget {
  const SwapItApp({super.key});

  @override
  State<SwapItApp> createState() => _SwapItAppState();
}

class _SwapItAppState extends State<SwapItApp> with WidgetsBindingObserver {
  late final AuthProvider _authProvider;
  late final ListingsProvider _listingsProvider;
  late final ChatProvider _chatProvider;
  late final DraftsProvider _draftsProvider;
  late final SettingsProvider _settingsProvider;
  late final PushNotificationService _pushService;

  bool _lastGuestState = true;
  bool _lastAdminState = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _authProvider = AuthProvider();
    _listingsProvider = ListingsProvider()..refreshFromSupabase();
    _chatProvider = ChatProvider()..loadFromSupabase();
    _draftsProvider = DraftsProvider()..loadDrafts();
    _settingsProvider = SettingsProvider()..load();
    _pushService = PushNotificationService();
    _chatProvider.attachPushService(_pushService);
    BlockedUsersStore.instance.loadFromSupabase();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _pushService.initialize(
        authProvider: _authProvider,
        settingsProvider: _settingsProvider,
      );
    });

    _lastGuestState = _authProvider.isGuest;
    _lastAdminState = _authProvider.isAdmin;
    _authProvider.addListener(_handleAuthChange);
  }

  void _handleAuthChange() {
    if (_lastGuestState == _authProvider.isGuest &&
        _lastAdminState == _authProvider.isAdmin) {
      return;
    }
    _lastGuestState = _authProvider.isGuest;
    _lastAdminState = _authProvider.isAdmin;
    _listingsProvider.refreshFromSupabase();
    _chatProvider.loadFromSupabase();
    _settingsProvider.load();
    _pushService.onAuthChanged(_authProvider);
    BlockedUsersStore.instance.loadFromSupabase();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _pushService.refreshNotifications();
      _chatProvider.loadFromSupabase();
      _listingsProvider.refreshFromSupabase();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _authProvider.removeListener(_handleAuthChange);
    _authProvider.dispose();
    _listingsProvider.dispose();
    _chatProvider.dispose();
    _draftsProvider.dispose();
    _settingsProvider.dispose();
    _pushService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _authProvider),
        ChangeNotifierProvider.value(value: _listingsProvider),
        ChangeNotifierProvider.value(value: _chatProvider),
        ChangeNotifierProvider.value(value: _draftsProvider),
        ChangeNotifierProvider.value(value: _settingsProvider),
        ChangeNotifierProvider.value(value: _pushService),
        ChangeNotifierProvider.value(value: BlockedUsersStore.instance),
      ],
      child: ListenableBuilder(
        listenable: _settingsProvider,
        builder: (context, _) => MaterialApp(
          title: 'SwapIt',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: _settingsProvider.themeMode,
          home: const AuthGate(),
        ),
      ),
    );
  }
}
