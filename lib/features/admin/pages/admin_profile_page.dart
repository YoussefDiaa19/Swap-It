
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
              foregroundColor: SwapColors.danger,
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
    final user = maybeWatch<AuthProvider>(context)?.currentUser ?? _adminUser;
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Colors.white,

      // App bar
      appBar: AppBar(
        backgroundColor: Colors.white,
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
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: SwapColors.ink,
                ),
              ),
            ),
            if (user.isVerified) ...[
              const SizedBox(width: 4),
              const Icon(
                Icons.verified,
                size: 17,
                color: SwapColors.ink,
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
                  // Admin profile header
                  ProfileHeader(
                    user: user,
                    onAvatarTap: _openEditProfile,
                  ),

                  const SizedBox(height: 20),

                  // Admin role card
                  _buildAdminRoleCard(),

                  const SizedBox(height: 20),

                  // Account information
                  _buildSectionTitle('Account Information'),

                  const SizedBox(height: 12),

                  _buildAccountInformation(),

                  const SizedBox(height: 20),

                  // About section
                  _buildSectionTitle('About'),

                  const SizedBox(height: 12),

                  _buildAboutCard(),

                  const SizedBox(height: 20),

                  // Account status
                  _buildSectionTitle('Account Status'),

                  const SizedBox(height: 12),

                  _buildStatusCard(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------ UI sections

  Widget _buildAdminRoleCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SwapColors.fill,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.admin_panel_settings_rounded,
              size: 26,
              color: SwapColors.ink,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Platform Administrator',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: SwapColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Managing the SwapIt platform',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: SwapColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.verified,
            color: SwapColors.success,
            size: 21,
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w800,
        color: SwapColors.ink,
      ),
    );
  }

  Widget _buildAccountInformation() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 6,
      ),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          _InfoTile(
            icon: Icons.person_outline_rounded,
            label: 'Full Name',
            value: _adminUser.fullName,
          ),
          _buildDivider(),
          _InfoTile(
            icon: Icons.alternate_email_rounded,
            label: 'Username',
            value: '@${_adminUser.username}',
          ),
          _buildDivider(),
          _InfoTile(
            icon: Icons.email_outlined,
            label: 'Email Address',
            value: _adminUser.email,
          ),
          _buildDivider(),
          _InfoTile(
            icon: Icons.location_on_outlined,
            label: 'Location',
            value: _adminUser.location,
          ),
          _buildDivider(),
          _InfoTile(
            icon: Icons.calendar_today_outlined,
            label: 'Member Since',
            value: _adminUser.memberSince,
          ),
        ],
      ),
    );
  }

  Widget _buildAboutCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Text(
        _adminUser.bio.isEmpty
            ? 'No bio added yet.'
            : _adminUser.bio,
        style: const TextStyle(
          fontSize: 14,
          height: 1.5,
          color: SwapColors.inkSoft,
        ),
      ),
    );
  }

  Widget _buildStatusCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                Icons.verified_user_outlined,
                color: SwapColors.success,
                size: 22,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Verified Administrator',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: SwapColors.ink,
                  ),
                ),
              ),
              _StatusBadge(
                label: _adminUser.isVerified ? 'Verified' : 'Unverified',
                isVerified: _adminUser.isVerified,
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildDivider(),
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(
                Icons.shield_outlined,
                color: SwapColors.ink,
                size: 22,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Trust Level',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: SwapColors.ink,
                  ),
                ),
              ),
              Text(
                'LEVEL ${_adminUser.trustLevel}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: SwapColors.muted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return const Divider(
      height: 1,
      color: SwapColors.border,
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: SwapColors.border),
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: SwapColors.muted,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: SwapColors.muted,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: SwapColors.ink,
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

class _StatusBadge extends StatelessWidget {
  final String label;
  final bool isVerified;

  const _StatusBadge({
    required this.label,
    required this.isVerified,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: isVerified
            ? const Color(0xFFDCFCE7)
            : const Color(0xFFFEE2E2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: isVerified
              ? SwapColors.success
              : SwapColors.danger,
        ),
      ),
    );
  }
}
