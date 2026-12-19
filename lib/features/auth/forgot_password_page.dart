import 'package:flutter/material.dart';
import '../../core/state/auth_provider.dart';
import '../../core/state/provider_ext.dart';
import '../../core/theme/swap_colors.dart';
import 'auth_validators.dart';
import 'widgets/auth_buttons.dart';
import 'widgets/auth_text_field.dart';

enum _ForgotStep { requestEmail, emailSent, directChange, done }

/// Password reset & change-password screen using Supabase Reset Password
/// deep links on Android (when signed out) and direct password update
/// (when signed in or returning from a recovery deep link).
class ForgotPasswordPage extends StatefulWidget {
  final String initialEmail;
  final bool directChangeWhenSignedIn;

  const ForgotPasswordPage({
    super.key,
    this.initialEmail = '',
    this.directChangeWhenSignedIn = false,
  });

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _emailFormKey = GlobalKey<FormState>();
  final _passwordFormKey = GlobalKey<FormState>();

  late final TextEditingController _emailController =
      TextEditingController(text: widget.initialEmail);
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  late _ForgotStep _step = widget.directChangeWhenSignedIn
      ? _ForgotStep.directChange
      : _ForgotStep.requestEmail;
  bool _isLoading = false;
  String? _errorText;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _sendResetLink() async {
    FocusScope.of(context).unfocus();
    if (!_emailFormKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorText = null;
    });

    final auth = maybeRead<AuthProvider>(context);
    bool ok = true;
    String? error;

    if (auth != null) {
      ok = await auth.sendPasswordResetEmail(_emailController.text);
      error = auth.errorMessage;
    } else {
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      if (ok) {
        _step = _ForgotStep.emailSent;
        _errorText = null;
      } else {
        _errorText = error ?? 'Could not send reset link.';
      }
    });
  }

  Future<void> _updatePasswordDirectly() async {
    FocusScope.of(context).unfocus();
    if (!_passwordFormKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorText = null;
    });

    final auth = maybeRead<AuthProvider>(context);
    bool ok = true;
    String? error;

    if (auth != null) {
      ok = await auth.updatePassword(_passwordController.text);
      error = auth.errorMessage;
    } else {
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      if (ok) {
        _step = _ForgotStep.done;
        _errorText = null;
      } else {
        _errorText = error ?? 'Could not update password. Try again.';
      }
    });
  }

  void _exitPage() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      maybeRead<AuthProvider>(context)?.clearPasswordRecovery();
    }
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
          onPressed: _exitPage,
        ),
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: switch (_step) {
                _ForgotStep.requestEmail => _buildEmailStep(),
                _ForgotStep.emailSent => _buildEmailSentStep(),
                _ForgotStep.directChange => _buildDirectPasswordStep(),
                _ForgotStep.done => _buildSuccessState(),
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _errorBanner() {
    if (_errorText == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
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
    );
  }

  Widget _buildEmailStep() {
    return Form(
      key: _emailFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: SwapColors.fill,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.lock_reset_rounded,
                color: SwapColors.ink,
                size: 22,
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Reset your password',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: SwapColors.ink,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            "Enter the email tied to your SwapIt account and we'll send you a reset link. Open the link on this Android phone to set your new password.",
            style: TextStyle(
              fontSize: 14,
              color: SwapColors.muted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 22),
          _errorBanner(),
          AuthTextField(
            label: 'Email',
            hint: 'alex@example.com',
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.email],
            validator: AuthValidators.email,
            onFieldSubmitted: (_) => _sendResetLink(),
          ),
          const SizedBox(height: 20),
          AuthPrimaryButton(
            label: 'Send Reset Link',
            isLoading: _isLoading,
            onPressed: _sendResetLink,
          ),
        ],
      ),
    );
  }

  Widget _buildEmailSentStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: Color(0xFFECFDF5),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.mark_email_read_outlined,
              color: SwapColors.success,
              size: 32,
            ),
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Check your email',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: SwapColors.ink,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'We sent a password reset link to ${_emailController.text.trim()}. Open the email on this Android device and tap "Reset Password" to choose a new password.',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 14,
            color: SwapColors.muted,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 24),
        AuthPrimaryButton(
          label: 'Back to Sign In',
          onPressed: _exitPage,
        ),
        const SizedBox(height: 10),
        TextButton(
          onPressed: () => setState(() => _step = _ForgotStep.requestEmail),
          style: TextButton.styleFrom(foregroundColor: SwapColors.inkSoft),
          child: const Text('Try another email'),
        ),
      ],
    );
  }

  Widget _buildDirectPasswordStep() {
    return Form(
      key: _passwordFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Set new password',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: SwapColors.ink,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Enter a strong new password for your SwapIt account.',
            style: TextStyle(
              fontSize: 13.5,
              color: SwapColors.muted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 20),
          _errorBanner(),
          AuthTextField(
            label: 'New Password',
            hint: 'At least 8 characters',
            controller: _passwordController,
            isPassword: true,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.newPassword],
            validator: AuthValidators.password,
          ),
          const SizedBox(height: 14),
          AuthTextField(
            label: 'Confirm New Password',
            hint: 'Repeat your new password',
            controller: _confirmController,
            isPassword: true,
            textInputAction: TextInputAction.done,
            validator: (value) => value != _passwordController.text
                ? 'Passwords do not match'
                : null,
            onFieldSubmitted: (_) => _updatePasswordDirectly(),
          ),
          const SizedBox(height: 20),
          AuthPrimaryButton(
            label: 'Update Password',
            isLoading: _isLoading,
            onPressed: _updatePasswordDirectly,
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessState() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: Color(0xFFECFDF5),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_circle_outline_rounded,
              color: SwapColors.success,
              size: 32,
            ),
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Password updated',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: SwapColors.ink,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Your password has been updated. You can now use your new password on SwapIt.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            color: SwapColors.muted,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 24),
        AuthPrimaryButton(
          label: 'Done',
          onPressed: _exitPage,
        ),
      ],
    );
  }
}
