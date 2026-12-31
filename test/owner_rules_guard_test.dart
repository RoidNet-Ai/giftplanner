import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Owner rules guard: double-back exit, five ad formats with no duplicate
/// banner requests, discount paywall, Latin digits, contact by market,
/// native MediaView factories, no template residue.
void main() {
  String read(String path) => File(path).readAsStringSync();
  String allLib() => Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .map((f) => f.readAsStringSync())
      .join('\n');

  test('double back on home, tab returns home first', () {
    final app = read('lib/app.dart');
    expect(app.contains('PopScope'), isTrue);
    expect(app.contains('canPop: false'), isTrue);
    expect(app.contains("s.t('exitAgain')"), isTrue);
    expect(app.contains('Duration(seconds: 2)'), isTrue);
    expect(app.contains('SystemNavigator.pop()'), isTrue);
    final l10n = read('lib/core/l10n.dart');
    expect(l10n.contains('Press back again to exit'), isTrue);
    expect(l10n.contains('اضغط مرة ثانية للخروج'), isTrue);
  });

  test('five ad formats wired, one banner only, Pro removes all', () {
    final lib = allLib();
    for (final token in [
      'BannerAdBar',
      'InterstitialAd.load',
      'AppOpenAd.load',
      'NativeAd(',
      'RewardedAd.load',
      'maybeShowInterstitial',
      'maybeShowAppOpen',
      'NativeAdCard',
      'RewardedAds.show',
    ]) {
      expect(lib.contains(token), isTrue, reason: token);
    }
    // Exactly one BannerAdBar placement (the shell, above the bottom bar):
    // a second placement in a kept-alive tab would inflate requests.
    final placements = 'const BannerAdBar()'.allMatches(lib).length;
    expect(placements, 1);
    expect(read('lib/app.dart').contains('height: 64'), isTrue);
    // Loading guards: no duplicate in-flight loads, no retry loops.
    expect(lib.contains('_loadingInterstitial'), isTrue);
    expect(lib.contains('_loadingAppOpen'), isTrue);
    expect(lib.contains('nonPersonalizedAds: true'), isTrue);
  });

  test('native ad uses real MediaView on both platforms', () {
    final kt = Directory('android/app/src/main/kotlin')
        .listSync(recursive: true)
        .whereType<File>()
        .map((f) => f.readAsStringSync())
        .join('\n');
    expect(kt.contains('MediaView'), isTrue);
    expect(kt.contains('registerNativeAdFactory'), isTrue);
    final swift = read('ios/Runner/AppDelegate.swift');
    expect(swift.contains('MediaView()'), isTrue);
    expect(swift.contains('mediaContent'), isTrue);
    expect(swift.contains('registerNativeAdFactory'), isTrue);
  });

  test('paywall close shows real discount product, restore visible', () {
    final paywall = read('lib/ui/paywall.dart');
    expect(paywall.contains('discount: true'), isTrue);
    expect(paywall.contains('proRestore'), isTrue);
    final iap = read('lib/core/iap_config.dart');
    expect(iap.contains("'pro_lifetime'"), isTrue);
    expect(iap.contains("'pro_lifetime_discount'"), isTrue);
    final settings = read('lib/ui/settings_page.dart');
    expect(settings.contains('restorePurchases'), isTrue);
  });

  test('Latin digits only, no Turkish number, no residue', () {
    final lib = allLib();
    expect(RegExp(r'[٠-٩]').hasMatch(lib), isFalse);
    expect(lib.contains('905510185488'), isFalse);
    for (final bad in ['odometer', 'mileage', 'freeVehicles', 'vehicle']) {
      expect(lib.toLowerCase().contains(bad), isFalse, reason: bad);
    }
    final plist = read('ios/Runner/Info.plist');
    expect(plist.toLowerCase().contains('odometer'), isFalse);
    expect(plist.contains('NSUserTrackingUsageDescription'), isFalse);
    expect(plist.contains('GADApplicationIdentifier'), isTrue);
  });

  test('contact by market: Arabic WhatsApp, English email first', () {
    final settings = read('lib/ui/settings_page.dart');
    expect(settings.contains('whatsappUrl'), isTrue);
    expect(settings.contains('emailUrl'), isTrue);
    expect(settings.contains('rateApp'), isTrue);
    final config = read('lib/core/app_config.dart');
    expect(config.contains('info@roidnet.com'), isTrue);
    expect(config.contains('أرغب في الاستفسار عن خدمات تطوير التطبيقات'),
        isTrue);
  });

  test('free limit visible, rewarded entry before exhaustion, Pro unblocked',
      () {
    final records = read('lib/ui/records_page.dart');
    expect(records.contains('rewardedWatch'), isTrue);
    expect(records.contains('freeCount'), isTrue);
    final store = read('lib/data/store.dart');
    expect(store.contains('!Billing.isPro.value'), isTrue);
    expect(store.contains('addRewardedExtra'), isTrue);
  });
}
