import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists active user Settings preferences locally via [SharedPreferences].
class SettingsProvider extends ChangeNotifier {
  static const _kPushNotifications = 'settings_push_notifications';
  static const _kAcceptCashOffset = 'settings_accept_cash_offset';
  static const _kThemeMode = 'settings_theme_mode';

  bool pushNotificationsEnabled = true;
  bool acceptCashOffset = true;
  ThemeMode themeMode = ThemeMode.light;

  bool get isDarkMode => themeMode == ThemeMode.dark;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      pushNotificationsEnabled =
          prefs.getBool(_kPushNotifications) ?? pushNotificationsEnabled;
      acceptCashOffset = prefs.getBool(_kAcceptCashOffset) ?? acceptCashOffset;
      final savedTheme = prefs.getString(_kThemeMode);
      if (savedTheme == 'dark') {
        themeMode = ThemeMode.dark;
      } else if (savedTheme == 'light') {
        themeMode = ThemeMode.light;
      }
      notifyListeners();
    } on MissingPluginException {
      // Safe fallback in VM tests.
    } catch (e) {
      debugPrint('Failed to load settings: $e');
    }
  }

  /// Toggles between [ThemeMode.light] and [ThemeMode.dark].
  Future<void> toggleTheme() => setDarkMode(themeMode == ThemeMode.light);

  /// Updates the active [ThemeMode] and persists it locally.
  Future<void> setDarkMode(bool isDark) async {
    final next = isDark ? ThemeMode.dark : ThemeMode.light;
    if (themeMode == next) return;
    themeMode = next;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kThemeMode, isDark ? 'dark' : 'light');
    } on MissingPluginException {
      // Safe fallback in VM tests.
    }
  }

  Future<void> update({
    bool? pushNotificationsEnabled,
    bool? acceptCashOffset,
  }) async {
    if (pushNotificationsEnabled != null) {
      this.pushNotificationsEnabled = pushNotificationsEnabled;
    }
    if (acceptCashOffset != null) this.acceptCashOffset = acceptCashOffset;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kPushNotifications, this.pushNotificationsEnabled);
      await prefs.setBool(_kAcceptCashOffset, this.acceptCashOffset);
    } on MissingPluginException {
      // Safe fallback in VM tests.
    }
  }
}
