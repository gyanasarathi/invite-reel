import 'package:shared_preferences/shared_preferences.dart';

import 'ad_config.dart';

/// Remembers which premium templates a user unlocked by watching an ad.
class Unlocks {
  static const _prefix = 'unlock_';

  static Future<bool> isUnlocked(String templateId) async {
    final prefs = await SharedPreferences.getInstance();
    final until = prefs.getInt('$_prefix$templateId') ?? 0;
    return DateTime.now().millisecondsSinceEpoch < until;
  }

  static Future<void> unlock(String templateId) async {
    final prefs = await SharedPreferences.getInstance();
    final until = DateTime.now().add(AdConfig.unlockDuration).millisecondsSinceEpoch;
    await prefs.setInt('$_prefix$templateId', until);
  }
}
