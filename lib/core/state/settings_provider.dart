import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists active user Settings preferences locally via [SharedPreferences].
class SettingsProvider extends ChangeNotifier {
  static const _kOfferAlerts = 'settings_offer_alerts';
  static const _kMessageAlerts = 'settings_message_alerts';
  static const _kAcceptCashOffset = 'settings_accept_cash_offset';

  bool offerAlerts = true;
  bool messageAlerts = true;
  bool acceptCashOffset = true;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      offerAlerts = prefs.getBool(_kOfferAlerts) ?? offerAlerts;
      messageAlerts = prefs.getBool(_kMessageAlerts) ?? messageAlerts;
      acceptCashOffset = prefs.getBool(_kAcceptCashOffset) ?? acceptCashOffset;
      notifyListeners();
    } on MissingPluginException {
      // Safe fallback in VM tests.
    } catch (e) {
      debugPrint('Failed to load settings: $e');
    }
  }

  Future<void> update({
    bool? offerAlerts,
    bool? messageAlerts,
    bool? acceptCashOffset,
  }) async {
    if (offerAlerts != null) this.offerAlerts = offerAlerts;
    if (messageAlerts != null) this.messageAlerts = messageAlerts;
    if (acceptCashOffset != null) this.acceptCashOffset = acceptCashOffset;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kOfferAlerts, this.offerAlerts);
      await prefs.setBool(_kMessageAlerts, this.messageAlerts);
      await prefs.setBool(_kAcceptCashOffset, this.acceptCashOffset);
    } on MissingPluginException {
      // Safe fallback in VM tests.
    }
  }
}
