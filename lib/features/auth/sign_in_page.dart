import 'package:flutter/material.dart';
import '../../core/theme/swap_colors.dart';
import 'auth_navigation.dart';
import 'sign_up_page.dart';
import 'widgets/sign_in_form.dart';

/// Full-screen Sign In (shown after logging out).
class SignInPage extends StatelessWidget {
  const SignInPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: SignInForm(
                onSignedIn: () =>
                    AuthNavigation.enterApp(context, message: 'Welcome back!'),
                onAdminSignedIn: () => AuthNavigation.enterAdmin(context),
                onSignUpTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SignUpPage()),
                ),
                onGuestTap: () => AuthNavigation.enterApp(context),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shows the Sign In form as a bottom sheet over the current screen,
/// exactly like the mockup (e.g. from the home "Sign in to swap" banner).
///
/// Resolves to `true` if the user signed in.
Future<bool?> showSignInSheet(BuildContext context) {
  final c = context.swapColors;
  final navigator = Navigator.of(context);
  final rootNavigator = Navigator.of(context, rootNavigator: true);
  final messenger = ScaffoldMessenger.of(context);
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: c.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        0,
        24,
        24 + MediaQuery.viewInsetsOf(sheetContext).bottom,
      ),
      child: SingleChildScrollView(
        child: SignInForm(
          onClose: () => Navigator.pop(sheetContext),
          onSignedIn: () => Navigator.pop(sheetContext, true),
          onAdminSignedIn: () {
            Navigator.pop(sheetContext);
            AuthNavigation.enterAdmin(
              context,
              rootNavigator: rootNavigator,
              messenger: messenger,
            );
          },
          onSignUpTap: () {
            Navigator.pop(sheetContext);
            navigator.push(
              MaterialPageRoute(builder: (_) => const SignUpPage()),
            );
          },
        ),
      ),
    ),
  );
}
