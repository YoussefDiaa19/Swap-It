import 'package:flutter/material.dart';
import '../../../core/state/auth_provider.dart';
import '../../../core/state/provider_ext.dart';
import '../../../core/theme/swap_colors.dart';
import '../auth_navigation.dart';
import '../auth_validators.dart';
import '../forgot_password_page.dart';
import 'auth_buttons.dart';
import 'auth_text_field.dart';

/// The Sign In content (logo, title, social buttons, email + password,
/// Forgot Password navigation, "Continue with Email", sign-up link).
class SignInForm extends StatefulWidget {
  final VoidCallback onSignedIn;
  final VoidCallback? onAdminSignedIn;
  final VoidCallback onSignUpTap;
  final VoidCallback? onClose;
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
  bool _awaitingOAuth = false;
  bool _oauthHandled = false;
  String? _errorText;
  AuthProvider? _watchedAuth;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = maybeRead<AuthProvider>(context);
    if (_watchedAuth != auth) {
      _watchedAuth?.removeListener(_onAuthStateChanged);
      _watchedAuth = auth;
      _watchedAuth?.addListener(_onAuthStateChanged);
    }
  }

  void _onAuthStateChanged() {
    final auth = _watchedAuth;
    if (!mounted || auth == null || !_awaitingOAuth || _oauthHandled) return;
    if (!auth.isGuest) {
      _oauthHandled = true;
      _awaitingOAuth = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (auth.isAdmin) {
          if (widget.onAdminSignedIn != null) {
            widget.onAdminSignedIn!();
          } else {
            AuthNavigation.enterAdmin(context);
          }
        } else {
          widget.onSignedIn();
        }
      });
    }
  }

  @override
  void dispose() {
    _watchedAuth?.removeListener(_onAuthStateChanged);
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorText = null;
    });

    final auth = maybeRead<AuthProvider>(context);
    if (auth != null) {
      final result = await auth.signIn(
        email: _emailController.text,
        password: _passwordController.text,
      );
      if (!mounted) return;
      setState(() => _isLoading = false);

      switch (result) {
        case AuthResult.admin:
          if (widget.onAdminSignedIn != null) {
            widget.onAdminSignedIn!();
          } else {
            AuthNavigation.enterAdmin(context);
          }
        case AuthResult.user:
          widget.onSignedIn();
        case AuthResult.error:
          setState(() {
            _errorText = auth.errorMessage ?? 'Invalid email or password.';
          });
      }
      return;
    }

    // Fallback when SignInPage is tested standalone without MultiProvider.
    await Future<void>.delayed(const Duration(milliseconds: 200));
    if (!mounted) return;
    final email = _emailController.text.trim().toLowerCase();
    final password = _passwordController.text;

    if (email == AuthProvider.adminEmail) {
      if (password != AuthProvider.adminPassword) {
        setState(() {
          _isLoading = false;
          _errorText = 'Incorrect password for admin account.';
        });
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

  Future<void> _onSocialTap(SocialProvider provider) async {
    if (provider == SocialProvider.google) {
      final auth = maybeRead<AuthProvider>(context);
      if (auth != null) {
        _awaitingOAuth = true;
        final ok = await auth.signInWithGoogle();
        if (!ok && mounted) {
          _awaitingOAuth = false;
          setState(() {
            _errorText =
                auth.errorMessage ?? 'Could not launch Google Sign-In.';
          });
        }
        return;
      }
    }
    final name = provider == SocialProvider.google ? 'Google' : 'Apple';
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$name OAuth sign-in can be enabled in Supabase Providers.'),
      ),
    );
  }

  void _onForgotPassword() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ForgotPasswordPage(
          initialEmail: _emailController.text.trim(),
        ),
      ),
    );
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

            if (_errorText != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFECACA)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      size: 18,
                      color: SwapColors.danger,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _errorText!,
                        style: const TextStyle(
                          fontSize: 13,
                          color: SwapColors.danger,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            SocialAuthButton(
              provider: SocialProvider.google,
              onPressed: () => _onSocialTap(SocialProvider.google),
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
                    decoration: TextDecoration.underline,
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
