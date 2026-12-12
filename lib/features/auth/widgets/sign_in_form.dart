import 'package:flutter/material.dart';
import '../../../core/theme/swap_colors.dart';
import '../auth_navigation.dart';
import '../auth_validators.dart';
import 'auth_buttons.dart';
import 'auth_text_field.dart';

/// The Sign In content from the mockup (logo, title, social buttons,
/// email + password, "Continue with Email", sign-up link).
///
/// It is a plain widget so it can live both inside the full
/// [SignInPage] and inside the bottom sheet from `showSignInSheet`.
class SignInForm extends StatefulWidget {
  final VoidCallback onSignedIn;
  final VoidCallback? onAdminSignedIn;
  final VoidCallback onSignUpTap;

  /// When set, an ✕ button is shown (used by the bottom sheet).
  final VoidCallback? onClose;

  /// When set, a "Continue as guest" link is shown.
  final VoidCallback? onGuestTap;

  const SignInForm({
    super.key,
    required this.onSignedIn,
    this.onAdminSignedIn,
    required this.onSignUpTap,
    this.onClose,
    this.onGuestTap,
  });

  @override
  State<SignInForm> createState() => _SignInFormState();
}

class _SignInFormState extends State<SignInForm> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  static const String _adminEmail = 'admin@gmail.com';
  static const String _adminPassword = '12345678';

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    // TODO(supabase): replace with supabase.auth.signInWithPassword(...)
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;

    final email = _emailController.text.trim().toLowerCase();
    final password = _passwordController.text;

    if (email == _adminEmail) {
      if (password != _adminPassword) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Incorrect password for admin account.')),
        );
        return;
      }
      setState(() => _isLoading = false);
      if (widget.onAdminSignedIn != null) {
        widget.onAdminSignedIn!();
      } else {
        AuthNavigation.enterAdmin(context);
      }
      return;
    }

    setState(() => _isLoading = false);
    widget.onSignedIn();
  }

  void _onSocialTap(SocialProvider provider) {
    final name = provider == SocialProvider.google ? 'Google' : 'Apple';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$name sign-in will work once Supabase auth is connected.'),
      ),
    );
  }

  Future<void> _onForgotPassword() async {
    final controller = TextEditingController(text: _emailController.text);
    final sent = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Enter your email and we'll send you a reset link.",
              style: TextStyle(color: SwapColors.muted),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(hintText: 'alex@example.com'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Send link'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (sent == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('If that email exists, a reset link is on its way.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: AutofillGroup(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Logo + optional close button
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    color: SwapColors.fill,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.swap_horiz_rounded,
                    color: SwapColors.ink,
                    size: 22,
                  ),
                ),
                const Spacer(),
                if (widget.onClose != null)
                  IconButton.filledTonal(
                    tooltip: 'Close',
                    onPressed: widget.onClose,
                    style: IconButton.styleFrom(
                      backgroundColor: SwapColors.fill,
                      foregroundColor: SwapColors.ink,
                    ),
                    icon: const Icon(Icons.close_rounded, size: 18),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'Sign in to SwapIt',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: SwapColors.ink,
                letterSpacing: -0.6,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Log in to propose fair trades, message owners directly, and unlock your vault.',
              style: TextStyle(
                fontSize: 14,
                color: SwapColors.muted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),

            SocialAuthButton(
              provider: SocialProvider.google,
              onPressed: () => _onSocialTap(SocialProvider.google),
            ),
            const SizedBox(height: 10),
            SocialAuthButton(
              provider: SocialProvider.apple,
              onPressed: () => _onSocialTap(SocialProvider.apple),
            ),
            const SizedBox(height: 18),
            const OrDivider(),
            const SizedBox(height: 16),

            AuthTextField(
              label: 'Email',
              hint: 'alex@example.com',
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              validator: AuthValidators.email,
            ),
            const SizedBox(height: 14),
            AuthTextField(
              label: 'Password',
              hint: '••••••••',
              controller: _passwordController,
              isPassword: true,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              validator: AuthValidators.password,
              onFieldSubmitted: (_) => _submit(),
              labelTrailing: GestureDetector(
                onTap: _onForgotPassword,
                child: const Text(
                  'Forgot?',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: SwapColors.inkSoft,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),

            AuthPrimaryButton(
              label: 'Continue with Email',
              isLoading: _isLoading,
              onPressed: _submit,
            ),
            const SizedBox(height: 8),
            AuthSwitchPrompt(
              prompt: "Don't have an account?",
              action: 'Sign up',
              onTap: widget.onSignUpTap,
            ),
            if (widget.onGuestTap != null)
              TextButton(
                onPressed: widget.onGuestTap,
                style: TextButton.styleFrom(foregroundColor: SwapColors.muted),
                child: const Text('Continue as guest'),
              ),
          ],
        ),
      ),
    );
  }
}
