import 'dart:io';

/// AdMob ad unit IDs.
///
/// These are Google's official TEST IDs, safe to use while developing.
/// Before publishing, replace them with the IDs from your AdMob account
/// (and the App ID in AndroidManifest.xml / Info.plist). Never click your
/// own live ads: AdMob can suspend the account.
class AdConfig {
  static String get banner => Platform.isIOS
      ? 'ca-app-pub-3940256099942544/2934735716'
      : 'ca-app-pub-3940256099942544/6300978111';

  static String get interstitial => Platform.isIOS
      ? 'ca-app-pub-3940256099942544/4411468910'
      : 'ca-app-pub-3940256099942544/1033173712';

  static String get rewarded => Platform.isIOS
      ? 'ca-app-pub-3940256099942544/1712485313'
      : 'ca-app-pub-3940256099942544/5224354917';

  /// Show an interstitial after at most every Nth export, so ads don't
  /// annoy people right when they are happy with their video.
  static const interstitialEveryNExports = 2;

  /// How long a premium template stays unlocked after one rewarded ad.
  static const unlockDuration = Duration(hours: 24);
}
