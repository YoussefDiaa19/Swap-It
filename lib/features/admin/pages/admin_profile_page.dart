import 'package:flutter/material.dart';
import '../../../core/theme/swap_colors.dart';
import '../../auth/auth_navigation.dart';
import '../../profile/edit_profile_page.dart';
import '../../profile/help_support_page.dart';
import '../../profile/legal_page.dart';
import '../../profile/models/user_profile.dart';
import '../../profile/settings_page.dart';
import '../../profile/widgets/profile_drawer.dart';

/// Admin "My Profile" page.
///
/// Includes the top-right hamburger menu (`Icons.menu_rounded`) opening the
/// same [ProfileDrawer] (Edit Profile, Settings, Privacy Policy, Terms,
/// Help & Support, and Log Out) as the regular user profile page.
///
/// Teammate owner: build the Admin profile body content inside `body:`.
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
  );

  Future<void> _push(Widget page) {
    return Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  void _fromDrawer(VoidCallback action) {
    _scaffoldKey.currentState?.closeEndDrawer();
    action();
  }

  Future<void> _openEditProfile() async {
    final updated = await Navigator.of(context).push<UserProfile>(
      MaterialPageRoute(builder: (_) => EditProfilePage(user: _adminUser)),
    );
    if (updated != null && mounted) {
      setState(() => _adminUser = updated);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Profile updated')));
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
            style: TextButton.styleFrom(foregroundColor: SwapColors.danger),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) AuthNavigation.signOut(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Colors.white,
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
                '@${_adminUser.username}',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: SwapColors.ink,
                ),
              ),
            ),
            if (_adminUser.isVerified) ...[
              const SizedBox(width: 4),
              const Icon(Icons.verified, size: 17, color: SwapColors.ink),
            ],
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Menu',
            icon: const Icon(Icons.menu_rounded),
            onPressed: () => _scaffoldKey.currentState?.openEndDrawer(),
          ),
          const SizedBox(width: 4),
        ],
      ),
      endDrawer: ProfileDrawer(
        user: _adminUser,
        onEditProfile: () => _fromDrawer(_openEditProfile),
        onSettings: () => _fromDrawer(() => _push(const SettingsPage())),
        onPrivacyPolicy: () => _fromDrawer(() => _push(LegalPage.privacy())),
        onTerms: () => _fromDrawer(() => _push(LegalPage.terms())),
        onHelp: () => _fromDrawer(() => _push(const HelpSupportPage())),
        onLogOut: () => _fromDrawer(_confirmLogOut),
      ),
      body: const SafeArea(
        child: Center(
          child: Text(
            'My Profile',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: SwapColors.ink,
            ),
          ),
        ),
      ),
    );
  }
}
