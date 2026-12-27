import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../features/profile/models/user_profile.dart';
import '../config/supabase_config.dart';

enum AuthResult { user, admin, error }

enum SignUpResult { signedIn, needsEmailConfirmation, error }

/// Central authentication & user session state powered by Supabase Auth
/// (with clean fallback support for headless tests and local admin preview).
class AuthProvider extends ChangeNotifier {
  static const String adminEmail = 'admin@gmail.com';
  static const String adminPassword = '12345678';
  static const String loginRedirectUrl = 'io.supabase.swapit://login-callback/';
  static const String resetRedirectUrl = 'io.supabase.swapit://reset-callback/';

  UserProfile _currentUser = mockCurrentUser;
  bool _isGuest = true;
  bool _isAdmin = false;
  bool _isLoading = false;
  bool _profileLoaded = false;
  bool _pendingPasswordRecovery = false;
  String? _errorMessage;
  StreamSubscription<AuthState>? _authSub;

  AuthProvider() {
    _syncInitialSession();
    _listenToAuthChanges();
  }

  String? _pendingFcmToken;

  UserProfile get currentUser => _currentUser;
  String? get currentUserId => SupabaseConfig.clientOrNull?.auth.currentUser?.id;
  bool get isGuest => _isGuest;
  bool get isAuthenticated => !_isGuest;
  bool get isAdmin => _isAdmin;
  bool get isLoading => _isLoading;
  bool get needsLocation =>
      !_isGuest &&
      !_isAdmin &&
      _profileLoaded &&
      _currentUser.location.trim().isEmpty;
  bool get pendingPasswordRecovery => _pendingPasswordRecovery;
  String? get errorMessage => _errorMessage;

  void _syncInitialSession() {
    final client = SupabaseConfig.clientOrNull;
    final user = client?.auth.currentUser;
    if (user != null) {
      _applyAuthenticatedUser(user);
    }
  }

  void _listenToAuthChanges() {
    final client = SupabaseConfig.clientOrNull;
    if (client == null) return;

    _authSub = client.auth.onAuthStateChange.listen((data) {
      final event = data.event;
      final user = data.session?.user;

      if (event == AuthChangeEvent.passwordRecovery) {
        _pendingPasswordRecovery = true;
        notifyListeners();
        return;
      }

      if ((event == AuthChangeEvent.signedIn ||
              event == AuthChangeEvent.initialSession ||
              event == AuthChangeEvent.tokenRefreshed ||
              event == AuthChangeEvent.userUpdated) &&
          user != null) {
        _applyAuthenticatedUser(user);
      } else if (event == AuthChangeEvent.signedOut) {
        _isGuest = true;
        _isAdmin = false;
        _currentUser = mockCurrentUser;
        notifyListeners();
      }
    });
  }

  void _applyAuthenticatedUser(User user) {
    final email = (user.email ?? '').toLowerCase();
    _isGuest = false;
    _isAdmin = email == adminEmail;
    _profileLoaded = false;
    _currentUser = UserProfile(
      fullName: user.userMetadata?['full_name'] as String? ??
          email.split('@').first,
      username: user.userMetadata?['username'] as String? ??
          email.split('@').first,
      email: user.email ?? '',
      avatarUrl: user.userMetadata?['avatar_url'] as String?,
      location: '',
      memberSince: 'Member 2026',
      bio: '',
    );
    notifyListeners();
    _loadProfileFromSupabase(user);
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  void clearPasswordRecovery() {
    _pendingPasswordRecovery = false;
    notifyListeners();
  }

  Future<void> _loadProfileFromSupabase(User user) async {
    final client = SupabaseConfig.clientOrNull;
    if (client == null) return;
    try {
      var data = await client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      if (data == null) {
        await _ensureProfileRow(user);
        data = await client
            .from('profiles')
            .select()
            .eq('id', user.id)
            .maybeSingle();
      }

      if (data != null) {
        _currentUser = UserProfile(
          fullName: (data['full_name'] as String?)?.isNotEmpty == true
              ? data['full_name'] as String
              : _currentUser.fullName,
          username: (data['username'] as String?)?.isNotEmpty == true
              ? data['username'] as String
              : _currentUser.username,
          email: data['email'] as String? ?? (user.email ?? _currentUser.email),
          avatarUrl: data['avatar_url'] as String?,
          location: data['location'] as String? ?? '',
          memberSince: _currentUser.memberSince,
          bio: data['bio'] as String? ?? '',
          swapsCompleted: data['swaps_completed'] as int? ?? 0,
          rating: (data['rating'] as num?)?.toDouble() ?? 5.0,
          reviewsCount: data['reviews_count'] as int? ?? 0,
          isVerified: data['is_verified'] as bool? ?? false,
          trustLevel: data['trust_level'] as int? ?? 1,
        );
        _isAdmin = (data['role'] as String? ?? '') == 'admin' ||
            (user.email ?? '').toLowerCase() == adminEmail;
        if (_pendingFcmToken != null && _pendingFcmToken!.isNotEmpty) {
          await saveFcmToken(_pendingFcmToken!);
        }
      }
    } catch (e) {
      debugPrint('Profile sync skipped: $e');
    } finally {
      _profileLoaded = true;
      notifyListeners();
    }
  }

  /// Saves the mandatory location chosen by the user on [LocationSetupPage].
  Future<bool> saveLocation(String location) async {
    _errorMessage = null;
    final clean = location.trim();
    if (clean.isEmpty) {
      _errorMessage = 'Location cannot be empty.';
      notifyListeners();
      return false;
    }

    final client = SupabaseConfig.clientOrNull;
    final userId = client?.auth.currentUser?.id;
    if (client == null || userId == null) {
      _currentUser = _currentUser.copyWith(location: clean);
      notifyListeners();
      return true;
    }

    try {
      await client.from('profiles').update({
        'location': clean,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', userId);
      _currentUser = _currentUser.copyWith(location: clean);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Could not save location: $e';
      notifyListeners();
      return false;
    }
  }

  Future<void> _ensureProfileRow(User user, {String? preferredUsername}) async {
    final client = SupabaseConfig.clientOrNull;
    if (client == null) return;
    final email = (user.email ?? '').toLowerCase();
    final rawBase = (preferredUsername ??
            user.userMetadata?['username'] as String? ??
            email.split('@').first)
        .replaceFirst('@', '')
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9_]'), '_');
    final safeBase = rawBase.isEmpty ? 'trader' : rawBase;
    final suffix = user.id.replaceAll('-', '').substring(0, 4);
    final candidate = (preferredUsername != null &&
            !(await isUsernameTaken(safeBase)))
        ? safeBase
        : '${safeBase.substring(0, safeBase.length > 16 ? 16 : safeBase.length)}_$suffix';

    try {
      await client.from('profiles').upsert({
        'id': user.id,
        'email': email,
        'full_name': user.userMetadata?['full_name'] as String? ??
            email.split('@').first,
        'username': candidate,
        'role': email == adminEmail ? 'admin' : 'user',
        if (_pendingFcmToken != null) 'fcm_token': _pendingFcmToken,
      }, onConflict: 'id');
    } catch (e) {
      debugPrint('Ensure profile row warning: $e');
    }
  }

  /// Checks whether [username] is already claimed by another profile in Supabase.
  Future<bool> isUsernameTaken(String username) async {
    final clean = username.trim().replaceFirst('@', '').toLowerCase();
    if (clean.isEmpty) return false;
    final client = SupabaseConfig.clientOrNull;
    if (client == null) return false;

    try {
      var query = client
          .from('profiles')
          .select('id')
          .ilike('username', clean);
      final uid = client.auth.currentUser?.id;
      if (uid != null) {
        query = query.neq('id', uid);
      }
      final rows = await query.limit(1) as List<dynamic>;
      return rows.isNotEmpty;
    } catch (e) {
      debugPrint('Username availability check failed: $e');
      return false;
    }
  }

  /// Persists the device's Firebase Cloud Messaging token to `profiles.fcm_token`.
  Future<void> saveFcmToken(String token) async {
    if (token.isEmpty) return;
    _pendingFcmToken = token;
    final client = SupabaseConfig.clientOrNull;
    final userId = client?.auth.currentUser?.id;
    if (client == null || userId == null) return;

    try {
      await client.from('profiles').update({
        'fcm_token': token,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', userId);
    } catch (e) {
      debugPrint('Save FCM token skipped: $e');
    }
  }

  /// Clears the device's FCM token from `profiles` when notifications are disabled.
  Future<void> clearFcmToken() async {
    _pendingFcmToken = null;
    final client = SupabaseConfig.clientOrNull;
    final userId = client?.auth.currentUser?.id;
    if (client == null || userId == null) return;

    try {
      await client.from('profiles').update({
        'fcm_token': null,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', userId);
    } catch (e) {
      debugPrint('Clear FCM token skipped: $e');
    }
  }

  Future<AuthResult> signIn({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    if (normalizedEmail == adminEmail) {
      if (password != adminPassword) {
        _isLoading = false;
        _errorMessage = 'Incorrect password for admin account.';
        notifyListeners();
        return AuthResult.error;
      }

      final client = SupabaseConfig.clientOrNull;
      if (client != null) {
        try {
          await client.auth.signInWithPassword(
            email: normalizedEmail,
            password: password,
          );
        } catch (_) {
          // If admin@gmail.com hasn't been registered in Supabase Auth yet, provision it automatically.
          try {
            await client.auth.signUp(
              email: normalizedEmail,
              password: password,
              data: {
                'full_name': 'SwapIt Admin',
                'username': 'swapit_admin',
              },
            );
          } catch (e) {
            debugPrint('Admin Supabase session fallback: $e');
          }
        }
        final adminUser = client.auth.currentUser;
        if (adminUser != null) {
          await _ensureProfileRow(adminUser, preferredUsername: 'swapit_admin');
        }
      }

      _isGuest = false;
      _isAdmin = true;
      _currentUser = const UserProfile(
        fullName: 'SwapIt Admin',
        username: 'admin',
        email: adminEmail,
        location: 'SwapIt HQ',
        memberSince: 'Admin',
        bio: 'Platform Administrator',
        isVerified: true,
        trustLevel: 3,
      );
      _isLoading = false;
      notifyListeners();
      return AuthResult.admin;
    }

    final client = SupabaseConfig.clientOrNull;
    if (client == null) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
      _isGuest = false;
      _isAdmin = false;
      _profileLoaded = true;
      _currentUser = _currentUser.copyWith(email: normalizedEmail);
      _isLoading = false;
      notifyListeners();
      return AuthResult.user;
    }

    try {
      final response = await client.auth.signInWithPassword(
        email: normalizedEmail,
        password: password,
      );
      final user = response.user;
      if (user != null) {
        _applyAuthenticatedUser(user);
        await _loadProfileFromSupabase(user);
      }
      _isLoading = false;
      notifyListeners();
      return _isAdmin ? AuthResult.admin : AuthResult.user;
    } on AuthException catch (e) {
      _isLoading = false;
      _errorMessage = e.message;
      notifyListeners();
      return AuthResult.error;
    } catch (_) {
      _isLoading = false;
      _errorMessage = 'Unable to sign in. Check your internet connection.';
      notifyListeners();
      return AuthResult.error;
    }
  }

  /// Launches Google OAuth via Supabase Auth.
  Future<bool> signInWithGoogle() async {
    _errorMessage = null;
    final client = SupabaseConfig.clientOrNull;
    if (client == null) {
      _errorMessage = 'Supabase is not initialized.';
      notifyListeners();
      return false;
    }

    try {
      final launched = await client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: kIsWeb ? null : loginRedirectUrl,
      );
      if (!launched) {
        _errorMessage = 'Could not open Google Sign-In browser.';
        notifyListeners();
      }
      return launched;
    } on AuthException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return false;
    } catch (_) {
      _errorMessage =
          'Google Sign-In is not enabled in Supabase yet (Web Client ID & Secret required).';
      notifyListeners();
      return false;
    }
  }

  Future<SignUpResult> signUp({
    required String fullName,
    required String username,
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final cleanUsername = username.trim().replaceFirst('@', '');
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final client = SupabaseConfig.clientOrNull;
    if (client == null) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
      _isGuest = false;
      _isAdmin = false;
      _profileLoaded = true;
      _currentUser = UserProfile(
        fullName: fullName.trim(),
        username: cleanUsername,
        email: normalizedEmail,
        location: 'New Cairo (Fifth Settlement), Cairo',
        memberSince: 'Member 2026',
        bio: '',
      );
      _isLoading = false;
      notifyListeners();
      return SignUpResult.signedIn;
    }

    try {
      if (await isUsernameTaken(cleanUsername)) {
        _isLoading = false;
        _errorMessage =
            'Username @$cleanUsername is already taken. Choose another one.';
        notifyListeners();
        return SignUpResult.error;
      }

      final response = await client.auth.signUp(
        email: normalizedEmail,
        password: password,
        data: {
          'full_name': fullName.trim(),
          'username': cleanUsername,
        },
        emailRedirectTo: kIsWeb ? null : loginRedirectUrl,
      );

      final user = response.user;
      if (user != null && response.session != null) {
        await _ensureProfileRow(user, preferredUsername: cleanUsername);
        _applyAuthenticatedUser(user);
        await _loadProfileFromSupabase(user);
        _isLoading = false;
        notifyListeners();
        return SignUpResult.signedIn;
      }

      // Confirmation email is required in Supabase settings
      _isLoading = false;
      notifyListeners();
      return SignUpResult.needsEmailConfirmation;
    } on AuthException catch (e) {
      _isLoading = false;
      _errorMessage = e.message;
      notifyListeners();
      return SignUpResult.error;
    } catch (_) {
      _isLoading = false;
      _errorMessage = 'Could not create account. Please try again.';
      notifyListeners();
      return SignUpResult.error;
    }
  }

  /// Sends a password reset email through Supabase Auth.
  Future<bool> sendPasswordResetEmail(String email) async {
    final normalizedEmail = email.trim().toLowerCase();
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final client = SupabaseConfig.clientOrNull;
    if (client == null) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
      _isLoading = false;
      notifyListeners();
      return true;
    }

    try {
      await client.auth.resetPasswordForEmail(
        normalizedEmail,
        redirectTo: kIsWeb ? null : resetRedirectUrl,
      );
      _isLoading = false;
      notifyListeners();
      return true;
    } on AuthException catch (e) {
      _isLoading = false;
      _errorMessage = e.message;
      notifyListeners();
      return false;
    } catch (_) {
      _isLoading = false;
      _errorMessage = 'Failed to send reset email. Check your connection.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> updatePassword(String newPassword) async {
    final client = SupabaseConfig.clientOrNull;
    if (client == null) return true;
    try {
      await client.auth.updateUser(UserAttributes(password: newPassword));
      _pendingPasswordRecovery = false;
      notifyListeners();
      return true;
    } on AuthException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateProfile(UserProfile updated) async {
    _errorMessage = null;
    final cleanUsername = updated.username.trim().replaceFirst('@', '');
    final client = SupabaseConfig.clientOrNull;
    final userId = client?.auth.currentUser?.id;

    if (client == null || userId == null) {
      _currentUser = updated.copyWith(username: cleanUsername);
      notifyListeners();
      return true;
    }

    if (await isUsernameTaken(cleanUsername)) {
      _errorMessage =
          'Username @$cleanUsername is already taken by another user.';
      notifyListeners();
      return false;
    }

    String? finalAvatarUrl = updated.avatarUrl;
    if (finalAvatarUrl != null &&
        finalAvatarUrl.isNotEmpty &&
        !finalAvatarUrl.startsWith('http') &&
        !finalAvatarUrl.startsWith('assets/')) {
      final uploaded = await _uploadAvatarFile(client, userId, finalAvatarUrl);
      if (uploaded != null) {
        finalAvatarUrl = uploaded;
      }
    }

    final syncedUser = updated.copyWith(
      username: cleanUsername,
      avatarUrl: finalAvatarUrl,
    );

    try {
      await client.from('profiles').update({
        'full_name': syncedUser.fullName,
        'username': syncedUser.username,
        'location': syncedUser.location,
        'bio': syncedUser.bio,
        if (syncedUser.avatarUrl != null) 'avatar_url': syncedUser.avatarUrl,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', userId);
      _currentUser = syncedUser;
      notifyListeners();
      return true;
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        _errorMessage = 'That username is already taken. Please pick another.';
      } else {
        _errorMessage = e.message;
      }
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'Could not update profile: $e';
      notifyListeners();
      return false;
    }
  }

  Future<String?> _uploadAvatarFile(
    SupabaseClient client,
    String userId,
    String filePath,
  ) async {
    try {
      final file = File(filePath);
      if (!file.existsSync()) return null;
      final ext = filePath.split('.').last.toLowerCase();
      final objectPath =
          '$userId/avatar_${DateTime.now().millisecondsSinceEpoch}.${ext.isEmpty ? 'jpg' : ext}';
      final bytes = await file.readAsBytes();
      await client.storage.from('avatars').uploadBinary(
            objectPath,
            bytes,
            fileOptions: const FileOptions(),
          );
      return client.storage.from('avatars').getPublicUrl(objectPath);
    } catch (e) {
      debugPrint('Avatar upload skipped: $e');
      return null;
    }
  }

  Future<void> signOut() async {
    final client = SupabaseConfig.clientOrNull;
    if (client != null) {
      try {
        await client.auth.signOut();
      } catch (_) {}
    }
    _isGuest = true;
    _isAdmin = false;
    _profileLoaded = false;
    _currentUser = mockCurrentUser;
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}
