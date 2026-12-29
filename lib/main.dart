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
  // Prepare Flutter's native platform bridge before running any async setup.
  WidgetsFlutterBinding.ensureInitialized();
  // Connect to Supabase (Auth, Database, Storage, Realtime) before building UI.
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
  // App-wide state/service controllers created once and shared via MultiProvider.
  late final AuthProvider _authProvider;
  late final ListingsProvider _listingsProvider;
  late final ChatProvider _chatProvider;
  late final DraftsProvider _draftsProvider;
  late final SettingsProvider _settingsProvider;
  late final PushNotificationService _pushService;

  // Remember previous login/admin status so we only reload data when role changes.
  bool _lastGuestState = true;
  bool _lastAdminState = false;

  @override
  void initState() {
    super.initState();
    // Listen for app minimize / resume lifecycle events.
    WidgetsBinding.instance.addObserver(this);
    _authProvider = AuthProvider();
    _listingsProvider = ListingsProvider()..refreshFromSupabase(); // Fetch feed & my items
    _chatProvider = ChatProvider()..loadFromSupabase(); // Fetch inbox & chat messages
    _draftsProvider = DraftsProvider()..loadDrafts(); // Load offline drafts from SQLite
    _settingsProvider = SettingsProvider()..load(); // Load Dark Mode & saved prefs (SharedPreferences)
    _pushService = PushNotificationService();
    _chatProvider.attachPushService(_pushService); // Link chat alerts with push service
    BlockedUsersStore.instance.loadFromSupabase(); // Load blocked accounts list

    // Initialize Firebase push setup right AFTER the first frame draws so startup stays fast.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _pushService.initialize(
        authProvider: _authProvider,
        settingsProvider: _settingsProvider,
      );
    });

    _lastGuestState = _authProvider.isGuest;
    _lastAdminState = _authProvider.isAdmin;
    // Trigger reload whenever AuthProvider notifies of login/logout/role changes.
    _authProvider.addListener(_handleAuthChange);
  }

  void _handleAuthChange() {
    // Skip reload if the user stayed in the same guest/admin role (e.g., edited profile bio).
    if (_lastGuestState == _authProvider.isGuest &&
        _lastAdminState == _authProvider.isAdmin) {
      return;
    }
    _lastGuestState = _authProvider.isGuest;
    _lastAdminState = _authProvider.isAdmin;
    // Refresh all account-specific data when switching accounts or signing in/out.
    _listingsProvider.refreshFromSupabase();
    _chatProvider.loadFromSupabase();
    _settingsProvider.load();
    _pushService.onAuthChanged(_authProvider);
    BlockedUsersStore.instance.loadFromSupabase();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // When returning to SwapIt from the background, refresh notifications, chats, and feed.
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
    // Share all 7 controllers across the entire widget tree so any screen can read/watch them.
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
      // Rebuild MaterialApp automatically whenever Dark Mode is toggled in SettingsProvider.
      child: ListenableBuilder(
        listenable: _settingsProvider,
        builder: (context, _) => MaterialApp(
          title: 'SwapIt',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: _settingsProvider.themeMode, // Switches Light / Dark across whole app
          home: const AuthGate(), // Picks starting screen (Recovery / Admin / Location / Main)
        ),
      ),
    );
  }
}
