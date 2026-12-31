import 'package:flutter/foundation.dart';

/// What this app sells. One thing: a one-time lifetime unlock
/// (pro_lifetime, 6.99 USD), plus the same unlock at a discount
/// (pro_lifetime_discount, 4.99 USD) shown when the first
/// paywall is closed. No subscription: the records are the user's own and
/// there is no server to pay for. Free stays generous; the unlock removes
/// all ads and lifts the free record limit.
///
/// The RevenueCat SDK key comes from the build (RC_ANDROID_KEY / RC_IOS_KEY).
/// No key in this file: an empty key leaves billing unconfigured, which
/// fails closed.
class IapConfig {
  IapConfig._();

  static const String entitlementId = 'pro';
  static const String defaultOfferingId = 'default';

  /// Fleet naming: `pro_<period>` on Google Play, and the same id behind the
  /// bundle prefix on the App Store. Billing matches either shape.
  static const String lifetime = 'pro_lifetime';
  static const String lifetimeDiscount = 'pro_lifetime_discount';
  static const List<String> productIds = [lifetime, lifetimeDiscount];

  static const String _androidDefine = String.fromEnvironment('RC_ANDROID_KEY', defaultValue: 'goog_MDcxOVIqRRzysYPRGihAhlgAEtR');
  static const String _iosDefine = String.fromEnvironment('RC_IOS_KEY', defaultValue: 'appl_aFquZDIGAHWzuxlmGmgpTfbezvT');

  static String get revenueCatApiKeyAndroid => _androidDefine.trim();
  static String get revenueCatApiKeyIos => _iosDefine.trim();

  static String get revenueCatApiKey => defaultTargetPlatform == TargetPlatform.iOS
      ? revenueCatApiKeyIos
      : revenueCatApiKeyAndroid;
}
