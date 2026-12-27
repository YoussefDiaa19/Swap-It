
import 'package:flutter/material.dart';

import '../../../core/state/auth_provider.dart';
import '../../../core/state/provider_ext.dart';
import '../../../core/theme/swap_colors.dart';
import '../../auth/auth_navigation.dart';
import '../../profile/edit_profile_page.dart';
import '../../profile/help_support_page.dart';
import '../../profile/legal_page.dart';
import '../../profile/models/user_profile.dart';
import '../../profile/settings_page.dart';
import '../../profile/widgets/profile_drawer.dart';
import '../../profile/widgets/profile_header.dart';

class AdminProfilePage extends StatefulWidget {
  const AdminProfilePage({super.key});

  @override
  State<AdminProfilePage> createState() => _AdminProfilePageState();
}

class _AdminProfilePageState extends State<AdminProfilePage> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  UserProfile _adminUser = const UserProfile(
    fullName: 'SwapIt Admin',
    username: 'admin',
    email: 'admin@gmail.com',
    location: 'SwapIt HQ',
    memberSince: 'Admin',
    bio: 'Platform Administrator',
    isVerified: true,
    trustLevel: 3,
  );

  // ------------------------------------------------ navigation

  Future<void> _push(Widget page) {
    return Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => page),
    );
  }

  void _fromDrawer(VoidCallback action) {
    _scaffoldKey.currentState?.closeEndDrawer();
    action();
  }

  UserProfile get _currentAdmin =>
      maybeRead<AuthProvider>(context)?.currentUser ?? _adminUser;

  Future<void> _openEditProfile() async {
    final updated = await Navigator.of(context).push<UserProfile>(
      MaterialPageRoute(
        builder: (_) => EditProfilePage(user: _currentAdmin),
      ),
    );

    if (updated != null && mounted) {
      if (maybeRead<AuthProvider>(context) == null) {
        setState(() => _adminUser = updated);
      }
      _showSnack('Profile updated');
    }
  }

  Future<void> _confirmLogOut() async {
    final c = context.swapColors;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text(
          'You will be returned to the Sign In screen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(
              foregroundColor: c.danger,
            ),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      AuthNavigation.signOut(context);
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message)),
      );
  }

  // ------------------------------------------------ build

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    final user = maybeWatch<AuthProvider>(context)?.currentUser ?? _adminUser;
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: c.background,

      // App bar
      appBar: AppBar(
        backgroundColor: c.background,
        automaticallyImplyLeading: false,
        centerTitle: false,
        titleSpacing: 16,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                '@${user.username}',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: c.ink,
                ),
              ),
            ),
            if (user.isVerified) ...[
              const SizedBox(width: 4),
              Icon(
                Icons.verified,
                size: 17,
                color: c.ink,
              ),
            ],
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Menu',
            icon: const Icon(Icons.menu_rounded),
            onPressed: () {
              _scaffoldKey.currentState?.openEndDrawer();
            },
          ),
          const SizedBox(width: 4),
        ],
      ),

      // Same drawer used by the regular profile page
      endDrawer: ProfileDrawer(
        user: user,
        onEditProfile: () => _fromDrawer(_openEditProfile),
        onSettings: () => _fromDrawer(
          () => _push(const SettingsPage()),
        ),
        onPrivacyPolicy: () => _fromDrawer(
          () => _push(LegalPage.privacy()),
        ),
        onTerms: () => _fromDrawer(
          () => _push(LegalPage.terms()),
        ),
        onHelp: () => _fromDrawer(
          () => _push(const HelpSupportPage()),
        ),
        onLogOut: () => _fromDrawer(_confirmLogOut),
      ),

      // Profile body
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ProfileHeader(
                    user: user,
                    onAvatarTap: _openEditProfile,
                  ),
                  const SizedBox(height: 20),
                  _buildAdminRoleCard(c),
                  const SizedBox(height: 20),
                  _buildSectionTitle(c, 'Account Information'),
                  const SizedBox(height: 12),
                  _buildAccountInformation(c),
                  const SizedBox(height: 20),
                  _buildSectionTitle(c, 'About'),
                  const SizedBox(height: 12),
                  _buildAboutCard(c),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------ UI sections

  Widget _buildAdminRoleCard(SwapPalette c) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.fill,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.admin_panel_settings_rounded,
              size: 26,
              color: c.ink,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Platform Administrator',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: c.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Managing the SwapIt platform',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: c.muted,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.verified,
            color: c.success,
            size: 21,
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(SwapPalette c, String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w800,
        color: c.ink,
      ),
    );
  }

  Widget _buildAccountInformation(SwapPalette c) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 6,
      ),
      decoration: _cardDecoration(c),
      child: Column(
        children: [
          _InfoTile(
            icon: Icons.person_outline_rounded,
            label: 'Full Name',
            value: _adminUser.fullName,
          ),
          _buildDivider(c),
          _InfoTile(
            icon: Icons.alternate_email_rounded,
            label: 'Username',
            value: '@${_adminUser.username}',
          ),
          _buildDivider(c),
          _InfoTile(
            icon: Icons.email_outlined,
            label: 'Email Address',
            value: _adminUser.email,
          ),
          _buildDivider(c),
          _InfoTile(
            icon: Icons.location_on_outlined,
            label: 'Location',
            value: _adminUser.location,
          ),
          _buildDivider(c),
          _InfoTile(
            icon: Icons.calendar_today_outlined,
            label: 'Member Since',
            value: _adminUser.memberSince,
          ),
        ],
      ),
    );
  }

  Widget _buildAboutCard(SwapPalette c) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(c),
      child: Text(
        _adminUser.bio.isEmpty ? 'No bio added yet.' : _adminUser.bio,
        style: TextStyle(
          fontSize: 14,
          height: 1.5,
          color: c.inkSoft,
        ),
      ),
    );
  }

  Widget _buildDivider(SwapPalette c) {
    return Divider(
      height: 1,
      color: c.border,
    );
  }

  BoxDecoration _cardDecoration(SwapPalette c) {
    return BoxDecoration(
      color: c.surface,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: c.border),
    );
  }
}

// ------------------------------------------------ reusable widgets

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: c.muted,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: c.muted,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: c.ink,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
