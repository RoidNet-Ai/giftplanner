import 'dart:async';

import 'package:clock/clock.dart';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../billing.dart';
import 'ad_config.dart';
import 'ads_init.dart';

/// One rewarded ad; resolves true only when the reward was earned.
/// Never throws and never unlocks on failure or dismissal. One cached ad,
/// one load in flight, no retry loop.
class RewardedAds {
  RewardedAds._();

  static RewardedAd? _cached;
  static bool _loading = false;

  static bool get _eligible =>
      !kIsWeb && AdConfig.isConfigured && !Billing.isPro.value;

  /// Preload so the rewarded entry is ready before free exhaustion.
  static void preload() {
    if (!_eligible || !AdsInit.adsReady.value || _cached != null || _loading) {
      return;
    }
    _loading = true;
    RewardedAd.load(
      adUnitId: AdConfig.rewardedUnitId,
      request: AdConfig.nonPersonalized,
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _loading = false;
          _cached = ad;
          debugPrint('${AdsInit.logTag}: rewarded loaded');
        },
        onAdFailedToLoad: (error) {
          _loading = false;
          debugPrint('${AdsInit.logTag}: rewarded load failed ${error.code}');
        },
      ),
    );
  }

  static Future<bool> show() async {
    if (!_eligible) return false;
    if (!AdsInit.adsReady.value) {
      try {
        await AdsInit.whenReady().timeout(const Duration(seconds: 10));
      } catch (_) {
        return false;
      }
      if (!AdsInit.adsReady.value) return false;
    }
    final done = Completer<bool>();
    var earned = false;
    void finish(bool value) {
      if (!done.isCompleted) done.complete(value);
    }

    void wire(RewardedAd ad) {
      ad.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (ad) {
          AdsInit.lastFullscreenDismissedAt = clock.now();
          ad.dispose();
          finish(earned);
          preload();
        },
        onAdFailedToShowFullScreenContent: (ad, error) {
          ad.dispose();
          finish(false);
        },
      );
      ad.show(onUserEarnedReward: (_, _) {
        debugPrint('${AdsInit.logTag}: rewarded earned');
        earned = true;
      });
    }

    final cached = _cached;
    if (cached != null) {
      _cached = null;
      wire(cached);
      return done.future;
    }
    try {
      await RewardedAd.load(
        adUnitId: AdConfig.rewardedUnitId,
        request: AdConfig.nonPersonalized,
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            debugPrint('${AdsInit.logTag}: rewarded loaded');
            wire(ad);
          },
          onAdFailedToLoad: (error) {
            debugPrint('${AdsInit.logTag}: rewarded load failed ${error.code}');
            finish(false);
          },
        ),
      );
    } catch (e) {
      debugPrint('${AdsInit.logTag}: rewarded threw $e');
      finish(false);
    }
    return done.future;
  }
}
