import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../billing.dart';
import 'ad_config.dart';
import 'ads_init.dart';

/// Interstitial at a natural break (after a record is saved), at most once
/// every 3 minutes; app-open only on warm resume after 15 seconds away,
/// never cold start, 4-hour expiry, 30-second cooldown after any
/// fullscreen ad. Pro gets neither. One load in flight per format and no
/// retry loop: a failed load waits for the next natural trigger, so
/// requests are never inflated.
class FullscreenAds {
  FullscreenAds._();

  static InterstitialAd? _interstitial;
  static AppOpenAd? _appOpen;
  static DateTime? _appOpenLoadedAt;
  static DateTime? _lastInterstitialShownAt;
  static bool _loadingInterstitial = false;
  static bool _loadingAppOpen = false;
  static bool _showing = false;

  static bool get _eligible =>
      !kIsWeb &&
      AdConfig.isConfigured &&
      AdsInit.adsReady.value &&
      !Billing.isPro.value;

  static void preload() {
    if (!_eligible) return;
    _loadInterstitial();
    _loadAppOpen();
  }

  static void _loadInterstitial() {
    if (_interstitial != null || _loadingInterstitial || !_eligible) return;
    _loadingInterstitial = true;
    InterstitialAd.load(
      adUnitId: AdConfig.interstitialUnitId,
      request: AdConfig.nonPersonalized,
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _loadingInterstitial = false;
          _interstitial = ad;
          debugPrint('${AdsInit.logTag}: interstitial loaded');
        },
        onAdFailedToLoad: (error) {
          _loadingInterstitial = false;
          debugPrint(
              '${AdsInit.logTag}: interstitial load failed ${error.code}');
        },
      ),
    );
  }

  static void _loadAppOpen() {
    if (_appOpen != null || _loadingAppOpen || !_eligible) return;
    _loadingAppOpen = true;
    AppOpenAd.load(
      adUnitId: AdConfig.appOpenUnitId,
      request: AdConfig.nonPersonalized,
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          _loadingAppOpen = false;
          _appOpen = ad;
          _appOpenLoadedAt = clock.now();
          debugPrint('${AdsInit.logTag}: appOpen loaded');
        },
        onAdFailedToLoad: (error) {
          _loadingAppOpen = false;
          debugPrint('${AdsInit.logTag}: appOpen load failed ${error.code}');
        },
      ),
    );
  }

  static void maybeShowInterstitial() {
    if (!_eligible || _showing) return;
    final last = _lastInterstitialShownAt;
    if (last != null &&
        clock.now().difference(last) < const Duration(minutes: 3)) {
      return;
    }
    final ad = _interstitial;
    if (ad == null) {
      _loadInterstitial();
      return;
    }
    _interstitial = null;
    _showing = true;
    _lastInterstitialShownAt = clock.now();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        AdsInit.lastFullscreenDismissedAt = clock.now();
        _showing = false;
        ad.dispose();
        _loadInterstitial();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        _showing = false;
        ad.dispose();
        _loadInterstitial();
      },
    );
    debugPrint('${AdsInit.logTag}: interstitial showing');
    ad.show();
  }

  static void maybeShowAppOpen(Duration backgroundFor) {
    if (!_eligible || _showing) return;
    if (backgroundFor < const Duration(seconds: 15)) return;
    final dismissed = AdsInit.lastFullscreenDismissedAt;
    if (dismissed != null &&
        clock.now().difference(dismissed) <
            const Duration(seconds: 30)) {
      return;
    }
    final ad = _appOpen;
    final loadedAt = _appOpenLoadedAt;
    if (ad == null || loadedAt == null) {
      _loadAppOpen();
      return;
    }
    if (clock.now().difference(loadedAt) > const Duration(hours: 4)) {
      ad.dispose();
      _appOpen = null;
      _loadAppOpen();
      return;
    }
    _appOpen = null;
    _showing = true;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        AdsInit.lastFullscreenDismissedAt = clock.now();
        _showing = false;
        ad.dispose();
        _loadAppOpen();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        _showing = false;
        ad.dispose();
        _loadAppOpen();
      },
    );
    debugPrint('${AdsInit.logTag}: appOpen showing');
    ad.show();
  }
}
