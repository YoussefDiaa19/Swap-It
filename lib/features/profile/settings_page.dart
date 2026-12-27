import 'package:flutter/material.dart';
import '../../core/config/supabase_config.dart';
import '../../core/services/push_notification_service.dart';
import '../../core/state/auth_provider.dart';
import '../../core/state/blocked_users_store.dart';
import '../../core/state/provider_ext.dart';
import '../../core/state/settings_provider.dart';
import '../../core/theme/swap_colors.dart';
import '../auth/forgot_password_page.dart';
import 'blocked_accounts_page.dart';
import 'widgets/settings_widgets.dart';

/// Settings screen backed by [SettingsProvider] (`SharedPreferences`),
/// [PushNotificationService], and [BlockedUsersStore].
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  // Fallback local state when rendered standalone without MultiProvider.
  bool _pushEnabled = true;
  bool _acceptCashOffset = true;
  bool _darkMode = false;
  bool _systemAllowed = true;
  bool _togglingPush = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncSystemPermission());
  }

  Future<void> _syncSystemPermission() async {
    final push = maybeRead<PushNotificationService>(context);
    if (push == null) return;
    final allowed = await push.isSystemNotificationAllowed();
    if (!mounted) return;
    setState(() => _systemAllowed = allowed);
  }

  Future<void> _onPushToggle(bool value) async {
    if (_togglingPush) return;
    final push = maybeRead<PushNotificationService>(context);
    final settings = maybeRead<SettingsProvider>(context);

    if (push == null) {
      if (settings != null) {
        await settings.update(pushNotificationsEnabled: value);
      } else {
        setState(() => _pushEnabled = value);
      }
      return;
    }

    setState(() => _togglingPush = true);
    if (value) {
      final granted = await push.enableNotificationsFromSettings();
      if (!mounted) return;
      setState(() {
        _togglingPush = false;
        _systemAllowed = granted;
        _pushEnabled = granted;
      });
      if (!granted) {
        _snack(
          'Notifications are blocked by your phone. Enable notifications for SwapIt in system Settings.',
        );
      } else {
        _snack('Push notifications enabled.');
      }
    } else {
      await push.disableNotificationsFromSettings();
      if (!mounted) return;
      setState(() {
        _togglingPush = false;
        _pushEnabled = false;
      });
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _confirmDeleteAccount() async {
    final c = context.swapColors;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete account?'),
        content: const Text(
          'This permanently removes your profile, listings and chat history.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: c.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      _snack('Account deletion requires re-authentication via Supabase.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    final settings = maybeWatch<SettingsProvider>(context);
    final auth = maybeWatch<AuthProvider>(context);

    final pushEnabled =
        (settings?.pushNotificationsEnabled ?? _pushEnabled) && _systemAllowed;
    final acceptCashOffset = settings?.acceptCashOffset ?? _acceptCashOffset;
    final isDarkMode = settings?.isDarkMode ?? _darkMode;

    final providerType = SupabaseConfig
            .clientOrNull?.auth.currentUser?.appMetadata['provider']
        as String?;
    final linkedLabel = providerType == 'google' ? 'Google' : 'Email';

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          const SettingsSectionTitle('Appearance'),
          SettingsGroup(children: [
            SettingsTile(
              icon: isDarkMode
                  ? Icons.dark_mode_rounded
                  : Icons.light_mode_outlined,
              title: 'Dark mode',
              subtitle: isDarkMode ? 'Dark theme enabled' : 'Light theme enabled',
              switchValue: isDarkMode,
              onSwitchChanged: (v) {
                if (settings != null) {
                  settings.setDarkMode(v);
                } else {
                  setState(() => _darkMode = v);
                }
              },
            ),
          ]),

          const SettingsSectionTitle('Account'),
            SettingsGroup(children: [
              SettingsTile(
                icon: Icons.lock_outline_rounded,
                title: 'Change password',
                onTap: () {
                  final email = auth?.currentUser.email ?? '';
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ForgotPasswordPage(
                        initialEmail: email,
                        directChangeWhenSignedIn: !(auth?.isGuest ?? true),
                      ),
                    ),
                  );
                },
              ),
              SettingsTile(
                icon: Icons.link_rounded,
                title: 'Linked account',
                trailingText: linkedLabel,
                onTap: () => _snack('Signed in with $linkedLabel via Supabase.'),
              ),
            ]),

            const SettingsSectionTitle('Notifications'),
            SettingsGroup(children: [
              SettingsTile(
                icon: Icons.notifications_active_outlined,
                title: 'Push notifications',
                subtitle: _systemAllowed
                    ? 'Receive alerts for messages, offers, and updates'
                    : 'Permission off — tap to allow & sync this device',
                switchValue: pushEnabled,
                onSwitchChanged: _onPushToggle,
              ),
            ]),

            const SettingsSectionTitle('Trading preferences'),
            SettingsGroup(children: [
              SettingsTile(
                icon: Icons.payments_outlined,
                title: 'Accept cash offset by default',
                subtitle: 'Default setting when creating a new listing',
                switchValue: acceptCashOffset,
                onSwitchChanged: (v) => settings != null
                    ? settings.update(acceptCashOffset: v)
                    : setState(() => _acceptCashOffset = v),
              ),
            ]),

            const SettingsSectionTitle('Privacy'),
            SettingsGroup(children: [
              ListenableBuilder(
                listenable: BlockedUsersStore.instance,
                builder: (context, _) => SettingsTile(
                  icon: Icons.block_rounded,
                  title: 'Blocked accounts',
                  trailingText: '${BlockedUsersStore.instance.count}',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const BlockedAccountsPage(),
                    ),
                  ),
                ),
              ),
            ]),

            const SettingsSectionTitle('App'),
            const SettingsGroup(children: [
              SettingsTile(
                icon: Icons.info_outline_rounded,
                title: 'App version',
                trailingText: '1.0.0',
              ),
            ]),

            const SizedBox(height: 20),
            SettingsGroup(children: [
              SettingsTile(
                icon: Icons.delete_outline_rounded,
                title: 'Delete account',
                color: c.danger,
                onTap: _confirmDeleteAccount,
              ),
            ]),
        ],
      ),
    );
  }
}
