/// Client-side form validators for the auth & profile forms.
///
/// These only check the shape of the input. Real checks (email already
/// registered, wrong password, ...) will come from Supabase later.
class AuthValidators {
  AuthValidators._();

  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final RegExp _usernameRegex = RegExp(r'^[a-zA-Z0-9_]{3,20}$');

  static String? email(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Email is required';
    if (!_emailRegex.hasMatch(text)) return 'Enter a valid email address';
    return null;
  }

  static String? password(String? value) {
    final text = value ?? '';
    if (text.isEmpty) return 'Password is required';
    if (text.length < 8) return 'Use at least 8 characters';
    return null;
  }

  static String? username(String? value) {
    final text = (value ?? '').trim().replaceFirst('@', '');
    if (text.isEmpty) return 'Username is required';
    if (!_usernameRegex.hasMatch(text)) {
      return '3–20 characters: letters, numbers or _';
    }
    return null;
  }

  static String? Function(String?) required(String fieldName) {
    return (value) =>
        (value == null || value.trim().isEmpty) ? '$fieldName is required' : null;
  }
}
