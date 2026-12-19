import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Central configuration and safe accessor for the SwapIt Supabase project.
class SupabaseConfig {
  SupabaseConfig._();

  static const String url = 'https://nqzwaeqfsioivqimqrpl.supabase.co';
  static const String publishableKey =
      'sb_publishable_MY5kSV6tvfyPpg2I68gaoQ_CEIIfs75';

  static bool _initialized = false;

  static bool get isInitialized => _initialized;

  /// Initializes Supabase once at app startup.
  static Future<void> initialize() async {
    if (_initialized) return;
    try {
      await Supabase.initialize(
        url: url,
        publishableKey: publishableKey,
      );
      _initialized = true;
    } catch (e) {
      debugPrint('Supabase initialization failed: $e');
    }
  }

  /// Returns the initialized [SupabaseClient], or `null` inside widget tests
  /// where `SupabaseConfig.initialize()` was not called.
  static SupabaseClient? get clientOrNull {
    if (!_initialized) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }
}
