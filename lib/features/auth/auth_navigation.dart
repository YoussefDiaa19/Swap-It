import 'package:flutter/material.dart';
import '../../core/state/auth_provider.dart';
import '../../core/state/provider_ext.dart';
import '../../core/widgets/auth_gate.dart';
import '../admin/admin_nav_wrapper.dart';
import 'sign_in_page.dart';

/// Central place for "enter app" / "leave app" navigation.
class AuthNavigation {
  AuthNavigation._();

  /// Replaces the whole navigation stack with the reactive [AuthGate] shell
  /// (which enforces mandatory [LocationSetupPage] if location is unset).
  static void enterApp(BuildContext context, {String? message}) {
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AuthGate()),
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

  /// Signs out from Supabase Auth / local state and shows the Sign In screen.
  static Future<void> signOut(BuildContext context) async {
    final nav = Navigator.of(context, rootNavigator: true);
    final auth = maybeRead<AuthProvider>(context);
    if (auth != null) {
      await auth.signOut();
    }
    nav.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const SignInPage()),
      (_) => false,
    );
  }
}
