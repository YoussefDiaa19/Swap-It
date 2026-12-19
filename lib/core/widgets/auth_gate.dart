import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../features/admin/admin_nav_wrapper.dart';
import '../../features/auth/forgot_password_page.dart';
import '../../features/profile/location_setup_page.dart';
import '../state/auth_provider.dart';
import 'main_nav_wrapper.dart';

/// Root destination switch for SwapIt.
///
/// Reactively transitions between:
/// - [ForgotPasswordPage] when a password-recovery deep link opens the app
/// - [AdminNavWrapper] for platform administrators
/// - [LocationSetupPage] when a signed-in user has not set their location yet
/// - [MainNavWrapper] for normal browsing & authenticated usage
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final pendingRecovery =
        context.select<AuthProvider, bool>((a) => a.pendingPasswordRecovery);
    final isAdmin = context.select<AuthProvider, bool>((a) => a.isAdmin);
    final needsLocation =
        context.select<AuthProvider, bool>((a) => a.needsLocation);

    if (pendingRecovery) {
      return const ForgotPasswordPage(directChangeWhenSignedIn: true);
    }
    if (isAdmin) return const AdminNavWrapper();
    if (needsLocation) return const LocationSetupPage();
    return const MainNavWrapper();
  }
}
