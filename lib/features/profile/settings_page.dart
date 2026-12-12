import 'package:flutter/material.dart';
import '../../core/state/blocked_users_store.dart';
import '../../core/theme/swap_colors.dart';
import 'blocked_accounts_page.dart';
import 'widgets/settings_widgets.dart';

/// Settings screen opened from the profile drawer.
///
/// Every toggle is local UI state for now; they map 1:1 to columns a
/// `user_settings` table could hold once the backend is connected.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  // Notifications
  bool _offerAlerts = true;
  bool _messageAlerts = true;
  bool _wishlistMatches = true;
  bool _emailDigest = false;

  // Trading defaults
  bool _acceptCashOffset = true;
  bool _wildcardProposals = false;
  String _tradeRadius = '25 km';

  // Privacy
  bool _showLocation = true;
  bool _showOnlineStatus = true;

  static const List<String> _radiusOptions = [
    '5 km',
    '10 km',
    '25 km',
    '50 km',
    'Anywhere',
  ];

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickRadius() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (ctx) => SafeArea(
        child: RadioGroup<String>(
          groupValue: _tradeRadius,
          onChanged: (value) => Navigator.pop(ctx, value),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text(
                  'Trade radius',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
              for (final option in _radiusOptions)
                RadioListTile<String>(
                  value: option,
                  title: Text(option),
                  activeColor: SwapColors.ink,
                ),
            ],
          ),
        ),
      ),
    );
    if (choice != null) setState(() => _tradeRadius = choice);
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
      _snack('Account deletion will be available once the backend is connected.');
    }
  }

  @override
  Widget build(BuildContext context) {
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
                onTap: () => _snack('Password reset email will be sent via Supabase.'),
              ),
              SettingsTile(
                icon: Icons.link_rounded,
                title: 'Linked accounts',
                trailingText: 'Google',
                onTap: () => _snack('Managing linked accounts comes with Supabase auth.'),
              ),
              SettingsTile(
                icon: Icons.verified_user_outlined,
                title: 'Identity verification',
                trailingText: 'Level 3',
                onTap: () => _snack('You are fully verified.'),
              ),
            ]),

            const SettingsSectionTitle('Notifications'),
            SettingsGroup(children: [
              SettingsTile(
                icon: Icons.local_offer_outlined,
                title: 'New swap offers',
                switchValue: _offerAlerts,
                onSwitchChanged: (v) => setState(() => _offerAlerts = v),
              ),
              SettingsTile(
                icon: Icons.chat_bubble_outline_rounded,
                title: 'Chat messages',
                switchValue: _messageAlerts,
                onSwitchChanged: (v) => setState(() => _messageAlerts = v),
              ),
              SettingsTile(
                icon: Icons.auto_awesome_outlined,
                title: 'Wishlist matches',
                subtitle: 'When someone lists an item you are looking for',
                switchValue: _wishlistMatches,
                onSwitchChanged: (v) => setState(() => _wishlistMatches = v),
              ),
              SettingsTile(
                icon: Icons.mail_outline_rounded,
                title: 'Weekly email digest',
                switchValue: _emailDigest,
                onSwitchChanged: (v) => setState(() => _emailDigest = v),
              ),
            ]),

            const SettingsSectionTitle('Trading preferences'),
            SettingsGroup(children: [
              SettingsTile(
                icon: Icons.payments_outlined,
                title: 'Accept cash offset by default',
                subtitle: 'Let traders balance value differences',
                switchValue: _acceptCashOffset,
                onSwitchChanged: (v) => setState(() => _acceptCashOffset = v),
              ),
              SettingsTile(
                icon: Icons.shuffle_rounded,
                title: 'Wildcard proposals',
                subtitle: 'Allow offers outside your wishlist',
                switchValue: _wildcardProposals,
                onSwitchChanged: (v) => setState(() => _wildcardProposals = v),
              ),
              SettingsTile(
                icon: Icons.near_me_outlined,
                title: 'Trade radius',
                trailingText: _tradeRadius,
                onTap: _pickRadius,
              ),
            ]),

            const SettingsSectionTitle('Privacy'),
            SettingsGroup(children: [
              SettingsTile(
                icon: Icons.location_on_outlined,
                title: 'Show my location on listings',
                switchValue: _showLocation,
                onSwitchChanged: (v) => setState(() => _showLocation = v),
              ),
              SettingsTile(
                icon: Icons.circle_outlined,
                title: 'Show online status',
                switchValue: _showOnlineStatus,
                onSwitchChanged: (v) => setState(() => _showOnlineStatus = v),
              ),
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
                icon: Icons.language_rounded,
                title: 'Language',
                trailingText: 'English',
              ),
              SettingsTile(
                icon: Icons.dark_mode_outlined,
                title: 'Dark mode',
                subtitle: 'Coming soon',
                switchValue: false,
              ),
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
