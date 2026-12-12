import 'package:flutter/material.dart';
import '../../core/widgets/main_nav_wrapper.dart';
import '../admin/admin_nav_wrapper.dart';
import 'sign_in_page.dart';

/// Central place for "enter app" / "leave app" navigation so the Supabase
/// session handling can be added in one spot later.
class AuthNavigation {
  AuthNavigation._();

  /// Replaces the whole navigation stack with the main app shell.
  static void enterApp(BuildContext context, {String? message}) {
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const MainNavWrapper()),
      (_) => false,
    );
    if (message != null) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  /// Replaces the whole navigation stack with the Admin shell.
  static void enterAdmin(
    BuildContext context, {
    NavigatorState? rootNavigator,
    ScaffoldMessengerState? messenger,
    String? message = 'Signed in as Admin',
  }) {
    final nav = rootNavigator ?? Navigator.of(context, rootNavigator: true);
    final msg = messenger ?? ScaffoldMessenger.of(context);
    nav.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AdminNavWrapper()),
      (_) => false,
    );
    if (message != null) {
      msg.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  /// Clears the stack and shows the Sign In screen.
  // TODO(supabase): call supabase.auth.signOut() before navigating.
  static void signOut(BuildContext context) {
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const SignInPage()),
      (_) => false,
    );
  }
}
