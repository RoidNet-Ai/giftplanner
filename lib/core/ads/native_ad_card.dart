import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

import 'ad_config.dart';
import 'ads_init.dart';
import '../billing.dart';

/// Native ad in a list, labelled Ad / إعلان, rendered by the app's own
/// platform factory (id `listTile`) so the main image/video asset shows
/// in a real MediaView bound to mediaContent. Collapses until loaded,
/// on failure, and for Pro.
class NativeAdCard extends StatefulWidget {
  const NativeAdCard({super.key, required this.lang});
  final String lang;

  @override
  State<NativeAdCard> createState() => _NativeAdCardState();
}

class _NativeAdCardState extends State<NativeAdCard> {
  NativeAd? _ad;
  bool _loaded = false;
  bool _requested = false;

  Future<void> _load() async {
    if (_requested || !mounted || kIsWeb || Billing.isPro.value) {
      return;
    }
    if (!AdConfig.isConfigured) return;
    _requested = true;
    try {
      final ad = NativeAd(
        adUnitId: AdConfig.nativeUnitId,
        factoryId: 'listTile',
        request: const AdRequest(nonPersonalizedAds: true),
        listener: NativeAdListener(
          onAdLoaded: (_) {
            debugPrint('${AdsInit.logTag}: native loaded');
            if (mounted) setState(() => _loaded = true);
          },
          onAdFailedToLoad: (ad, error) {
            debugPrint('${AdsInit.logTag}: native ${error.code}');
            ad.dispose();
            _ad = null;
            },
        ),
      );
      _ad = ad;
      debugPrint('${AdsInit.logTag}: native requesting');
      await ad.load();
    } catch (e) {
      debugPrint('${AdsInit.logTag}: native load threw $e');
    }
  }

  @override
  void initState() {
    super.initState();
    AdsInit.whenReady().then((_) {
      if (mounted) _load();
    });
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (!_loaded || ad == null || Billing.isPro.value) {
      return const SizedBox.shrink();
    }
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                widget.lang == 'ar' ? 'إعلان' : 'Ad',
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(color: Colors.white, fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(height: 300, child: AdWidget(ad: ad)),
          ],
        ),
      ),
    );
  }
}
