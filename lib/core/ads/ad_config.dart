import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// The AdMob identifiers this app is wired to.
///
/// Real ids are pinned here by CI from the live AdMob records named
/// `giftplanner` (Android and iOS, five units each) by exact name and platform;
/// dart-defines may override. Google test ids are used only in proof
/// builds (ADMOB_PROOF and not release), so a release build can never
/// serve test ads. An empty or malformed id disables that format instead
/// of requesting an ad that cannot earn.
class AdConfig {
  AdConfig._();

  static const String testPublisher = 'ca-app-pub-3940256099942544';
  static const bool proofMode =
      bool.fromEnvironment('ADMOB_PROOF') && !kReleaseMode;
  static const bool captureMode =
      bool.fromEnvironment('CAPTURE_MODE') && !kReleaseMode;

  /// Every request asks for non-personalised ads: the listing declares no
  /// tracking and there is no ATT prompt.
  static const AdRequest nonPersonalized =
      AdRequest(nonPersonalizedAds: true);

  // Pinned by .github/scripts/pin_admob.py; do not edit by hand.
  static const String _pinnedAppAndroid = 'ca-app-pub-1953373847953177~6938984727';
  static const String _pinnedAppIos = 'ca-app-pub-1953373847953177~7377280061';
  static const String _pinnedBannerAndroid = 'ca-app-pub-1953373847953177/8227327308';
  static const String _pinnedBannerIos = 'ca-app-pub-1953373847953177/1686658046';
  static const String _pinnedInterstitialAndroid = 'ca-app-pub-1953373847953177/6855224246';
  static const String _pinnedInterstitialIos = 'ca-app-pub-1953373847953177/2975000625';
  static const String _pinnedRewardedAndroid = 'ca-app-pub-1953373847953177/8690361733';
  static const String _pinnedRewardedIos = 'ca-app-pub-1953373847953177/8060494709';
  static const String _pinnedNativeAndroid = 'ca-app-pub-1953373847953177/2667878863';
  static const String _pinnedNativeIos = 'ca-app-pub-1953373847953177/8850143830';
  static const String _pinnedAppOpenAndroid = 'ca-app-pub-1953373847953177/7728633857';
  static const String _pinnedAppOpenIos = 'ca-app-pub-1953373847953177/1035232994';

  static const String _envAppAndroid =
      String.fromEnvironment('ADMOB_APP_ID_ANDROID');
  static const String _envAppIos = String.fromEnvironment('ADMOB_APP_ID_IOS');
  static const String _envBannerAndroid =
      String.fromEnvironment('ADMOB_BANNER_ANDROID');
  static const String _envBannerIos =
      String.fromEnvironment('ADMOB_BANNER_IOS');
  static const String _envInterstitialAndroid =
      String.fromEnvironment('ADMOB_INTERSTITIAL_ANDROID');
  static const String _envInterstitialIos =
      String.fromEnvironment('ADMOB_INTERSTITIAL_IOS');
  static const String _envRewardedAndroid =
      String.fromEnvironment('ADMOB_REWARDED_ANDROID');
  static const String _envRewardedIos =
      String.fromEnvironment('ADMOB_REWARDED_IOS');
  static const String _envNativeAndroid =
      String.fromEnvironment('ADMOB_NATIVE_ANDROID');
  static const String _envNativeIos =
      String.fromEnvironment('ADMOB_NATIVE_IOS');
  static const String _envAppOpenAndroid =
      String.fromEnvironment('ADMOB_APP_OPEN_ANDROID');
  static const String _envAppOpenIos =
      String.fromEnvironment('ADMOB_APP_OPEN_IOS');

  static bool get isIos => defaultTargetPlatform == TargetPlatform.iOS;
  static String _real(String env, String pinned) =>
      env.isNotEmpty ? env : pinned;
  static String _pick(String real, String testAndroid, String testIos) =>
      proofMode ? (isIos ? testIos : testAndroid) : real;

  static String get appId => _pick(
      isIos
          ? _real(_envAppIos, _pinnedAppIos)
          : _real(_envAppAndroid, _pinnedAppAndroid),
      'ca-app-pub-3940256099942544~3347511713',
      'ca-app-pub-3940256099942544~1458002511');
  static String get bannerUnitId => _pick(
      isIos
          ? _real(_envBannerIos, _pinnedBannerIos)
          : _real(_envBannerAndroid, _pinnedBannerAndroid),
      'ca-app-pub-3940256099942544/6300978111',
      'ca-app-pub-3940256099942544/2934735716');
  static String get interstitialUnitId => _pick(
      isIos
          ? _real(_envInterstitialIos, _pinnedInterstitialIos)
          : _real(_envInterstitialAndroid, _pinnedInterstitialAndroid),
      'ca-app-pub-3940256099942544/1033173712',
      'ca-app-pub-3940256099942544/4411468910');
  static String get rewardedUnitId => _pick(
      isIos
          ? _real(_envRewardedIos, _pinnedRewardedIos)
          : _real(_envRewardedAndroid, _pinnedRewardedAndroid),
      'ca-app-pub-3940256099942544/5224354917',
      'ca-app-pub-3940256099942544/1712485313');
  static String get nativeUnitId => _pick(
      isIos
          ? _real(_envNativeIos, _pinnedNativeIos)
          : _real(_envNativeAndroid, _pinnedNativeAndroid),
      'ca-app-pub-3940256099942544/2247696110',
      'ca-app-pub-3940256099942544/3986624511');
  static String get appOpenUnitId => _pick(
      isIos
          ? _real(_envAppOpenIos, _pinnedAppOpenIos)
          : _real(_envAppOpenAndroid, _pinnedAppOpenAndroid),
      'ca-app-pub-3940256099942544/9257395921',
      'ca-app-pub-3940256099942544/5575463023');

  static final RegExp _shape = RegExp(r'^ca-app-pub-\d{16}[~/]\d+$');
  static bool isUsable(String id) =>
      _shape.hasMatch(id) && (proofMode || !id.startsWith(testPublisher));

  static bool get isConfigured =>
      !captureMode &&
      isUsable(appId) &&
      isUsable(bannerUnitId) &&
      isUsable(interstitialUnitId) &&
      isUsable(rewardedUnitId) &&
      isUsable(nativeUnitId) &&
      isUsable(appOpenUnitId);
}
