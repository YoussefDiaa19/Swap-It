import 'package:flutter/material.dart';
import '../../core/theme/swap_colors.dart';
import '../profile/legal_page.dart';
import 'auth_navigation.dart';
import 'auth_validators.dart';
import 'widgets/auth_buttons.dart';
import 'widgets/auth_text_field.dart';

/// Sign Up placeholder: name, username, email, password (+confirm) and
/// a terms checkbox. Validation is local; no account is really created.
class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key});

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    // TODO(supabase): replace with supabase.auth.signUp(...) + insert profile row
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    setState(() => _isLoading = false);
    AuthNavigation.enterApp(
      context,
      message: 'Welcome to SwapIt, ${_nameController.text.trim().split(' ').first}!',
    );
  }

  void _onSocialTap(SocialProvider provider) {
    final name = provider == SocialProvider.google ? 'Google' : 'Apple';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$name sign-up will work once Supabase auth is connected.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _formKey,
                child: AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Create your account',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: SwapColors.ink,
                          letterSpacing: -0.6,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Join SwapIt to list your gear, save favorites and trade with verified people.',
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
                        label: 'Full name',
                        hint: 'Alex Morgan',
                        controller: _nameController,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.name],
                        validator: AuthValidators.required('Full name'),
                      ),
                      const SizedBox(height: 14),
                      AuthTextField(
                        label: 'Username',
                        hint: 'alex_trades',
                        prefixText: '@',
                        controller: _usernameController,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.newUsername],
                        validator: AuthValidators.username,
                      ),
                      const SizedBox(height: 14),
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
                        hint: 'At least 8 characters',
                        controller: _passwordController,
                        isPassword: true,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.newPassword],
                        validator: AuthValidators.password,
                      ),
                      const SizedBox(height: 14),
                      AuthTextField(
                        label: 'Confirm password',
                        hint: 'Repeat your password',
                        controller: _confirmController,
                        isPassword: true,
                        textInputAction: TextInputAction.done,
                        validator: (value) => value != _passwordController.text
                            ? 'Passwords do not match'
                            : null,
                        onFieldSubmitted: (_) => _submit(),
                      ),
                      const SizedBox(height: 10),
                      _TermsCheckbox(
                        onOpenTerms: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => LegalPage.terms()),
                        ),
                      ),
                      const SizedBox(height: 16),
                      AuthPrimaryButton(
                        label: 'Create Account',
                        isLoading: _isLoading,
                        onPressed: _submit,
                      ),
                      const SizedBox(height: 8),
                      AuthSwitchPrompt(
                        prompt: 'Already have an account?',
                        action: 'Sign in',
                        onTap: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Checkbox that takes part in form validation (must be ticked).
class _TermsCheckbox extends StatelessWidget {
  final VoidCallback onOpenTerms;

  const _TermsCheckbox({required this.onOpenTerms});

  @override
  Widget build(BuildContext context) {
    return FormField<bool>(
      initialValue: false,
      validator: (value) =>
          value == true ? null : 'Please accept the terms to continue',
      builder: (field) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Checkbox(
                value: field.value ?? false,
                activeColor: SwapColors.ink,
                onChanged: field.didChange,
              ),
              const Expanded(
                child: Text(
                  'I agree to the Terms & Conditions and Privacy Policy',
                  style: TextStyle(fontSize: 13, color: SwapColors.inkSoft),
                ),
              ),
              TextButton(
                onPressed: onOpenTerms,
                style: TextButton.styleFrom(foregroundColor: SwapColors.ink),
                child: const Text('Read'),
              ),
            ],
          ),
          if (field.hasError)
            Padding(
              padding: const EdgeInsets.only(left: 12),
              child: Text(
                field.errorText!,
                style: const TextStyle(fontSize: 12, color: SwapColors.danger),
              ),
            ),
        ],
      ),
    );
  }
}
