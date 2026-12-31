import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Apple-submit preparation guard: pinned ios_publish, real GAD id in
/// Release (test id only in Debug), SKAdNetworkItems, no ATT, review
/// notes present. Fails CI if any of it is removed.
void main() {
  test('apple submit preparation is pinned', () {
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    expect(plist, contains('GADApplicationIdentifier'));
    expect(plist, contains(r'$(ADMOB_APP_ID_IOS)'));
    expect(plist, contains('SKAdNetworkItems'));
    expect(plist, contains('cstr6suwn9.skadnetwork'));
    expect('SKAdNetworkIdentifier'.allMatches(plist).length,
        greaterThanOrEqualTo(50));
    expect(plist, isNot(contains('NSUserTrackingUsageDescription')));
    expect(plist, contains('ITSAppUsesNonExemptEncryption'));

    final release =
        File('ios/Flutter/Release.xcconfig').readAsStringSync();
    expect(release, contains('ADMOB_APP_ID_IOS=ca-app-pub-1953373847953177~7377280061'));
    final debug = File('ios/Flutter/Debug.xcconfig').readAsStringSync();
    expect(debug,
        contains('ADMOB_APP_ID_IOS=ca-app-pub-3940256099942544~1458002511'));

    final publish =
        File('.github/workflows/ios_publish.yml').readAsStringSync();
    expect(publish, contains('BUNDLE_ID: com.roidnet.giftplanner'));
    expect(publish, contains('ZJCMV85R8V'));
    expect(publish, contains('proja30411c0'));
    expect(publish, contains('RC_IOS_KEY'));
    expect(publish, isNot(contains('allowProvisioningUpdates archive')));
    expect(publish, contains('default: false'));

    final adConfig = File('lib/core/ads/ad_config.dart').readAsStringSync();
    expect(adConfig, contains('ca-app-pub-1953373847953177~7377280061'));

    final notes = File('docs/app-review-notes.txt').readAsStringSync();
    expect(notes.length, greaterThan(400));
    expect(notes, contains('Restore Purchases'));
  });
}
