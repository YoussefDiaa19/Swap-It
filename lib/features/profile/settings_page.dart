import 'package:flutter/material.dart';
import '../../core/config/supabase_config.dart';
import '../../core/state/auth_provider.dart';
import '../../core/state/blocked_users_store.dart';
import '../../core/state/provider_ext.dart';
import '../../core/state/settings_provider.dart';
import '../../core/theme/swap_colors.dart';
import '../auth/forgot_password_page.dart';
import 'blocked_accounts_page.dart';
import 'widgets/settings_widgets.dart';

/// Settings screen backed by [SettingsProvider] (`SharedPreferences`)
/// and [BlockedUsersStore]. Only functional, wired preferences are shown.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  // Fallback local state when rendered standalone without MultiProvider.
  bool _offerAlerts = true;
  bool _messageAlerts = true;
  bool _acceptCashOffset = true;

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _confirmDeleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete account?'),
        content: const Text(
          'This permanently removes your profile, listings and chat history. '
          'Items currently in escrow must be completed first.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: SwapColors.danger),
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
    final settings = maybeWatch<SettingsProvider>(context);
    final auth = maybeWatch<AuthProvider>(context);

    final offerAlerts = settings?.offerAlerts ?? _offerAlerts;
    final messageAlerts = settings?.messageAlerts ?? _messageAlerts;
    final acceptCashOffset = settings?.acceptCashOffset ?? _acceptCashOffset;

    final providerType = SupabaseConfig
            .clientOrNull?.auth.currentUser?.appMetadata['provider']
        as String?;
    final linkedLabel = providerType == 'google' ? 'Google' : 'Email';
    final isVerified = auth?.currentUser.isVerified ?? false;

    return Theme(
      data: Theme.of(context).copyWith(switchTheme: monochromeSwitchTheme),
      child: Scaffold(
        appBar: AppBar(title: const Text('Settings')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          children: [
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
              SettingsTile(
                icon: Icons.verified_user_outlined,
                title: 'Verification status',
                trailingText: isVerified ? 'Verified' : 'Standard',
                onTap: () => _snack(
                  isVerified
                      ? 'Your SwapIt account is verified.'
                      : 'Complete verified swaps to build trust.',
                ),
              ),
            ]),

            const SettingsSectionTitle('Notifications'),
            SettingsGroup(children: [
              SettingsTile(
                icon: Icons.local_offer_outlined,
                title: 'New swap offers',
                switchValue: offerAlerts,
                onSwitchChanged: (v) => settings != null
                    ? settings.update(offerAlerts: v)
                    : setState(() => _offerAlerts = v),
              ),
              SettingsTile(
                icon: Icons.chat_bubble_outline_rounded,
                title: 'Chat messages',
                switchValue: messageAlerts,
                onSwitchChanged: (v) => settings != null
                    ? settings.update(messageAlerts: v)
                    : setState(() => _messageAlerts = v),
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
                color: SwapColors.danger,
                onTap: _confirmDeleteAccount,
              ),
            ]),
          ],
        ),
      ),
    );
  }
}
