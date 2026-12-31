# Apple submit preparation: giftplanner

Prepared for immediate Apple submission once Muhammad orders it and the
image gaps below are filled. Nothing has been submitted by this change.

- Bundle: `com.roidnet.giftplanner` (version 1.1.0+2 in pubspec.yaml).
- Build/upload: `.github/workflows/ios_publish.yml` (adapted from the
  proven ibsdiary template). Manual signing pinned to the existing
  distribution certificate ZJCMV85R8V; never creates/revokes a
  certificate; no automatic/cloud signing. Default `upload=false`
  (build + IPA verify only); dispatch with `upload=true` to upload to
  App Store Connect/TestFlight and attach to the editable version with
  releaseType AFTER_APPROVAL. It never submits for review.
- RevenueCat: project `proja30411c0`, App Store app for `com.roidnet.giftplanner`.
  The iOS public key is fetched in CI and passed as `RC_IOS_KEY`
  (never printed); the build fails closed unless the ASC key,
  subscription key and vendor number are configured. Push/verify them
  with `.github/workflows/revenuecat_credentials.yml` (audit|apply).
- AdMob: real iOS app id `ca-app-pub-1953373847953177~7377280061` pinned in
  `lib/core/ads/ad_config.dart` and `ios/Flutter/Release.xcconfig`
  (`ADMOB_APP_ID_IOS`, so `GADApplicationIdentifier` resolves in
  Release; Debug uses Google's test id). All five iOS units are pinned
  in code and re-verified live in CI. `SKAdNetworkItems` (Google list,
  50 identifiers) is in `ios/Runner/Info.plist`; no ATT prompt and no
  `NSUserTrackingUsageDescription` (non-personalised ads).
- Privacy manifest: `NSPrivacyTracking=false`, empty tracking domains,
  9 collected types, all Not Linked / Tracking No; the IPA check in
  ios_publish re-proves this on the exact build.
- App Review Notes: `docs/app-review-notes.txt` exists (purpose,
  audience, no-account access, free/paid, Restore Purchases, products,
  external services, regional differences). Paste/PATCH it into App
  Review Information before submitting; verify by ASC read-back.
- Guard: `test/apple_submit_guard_test.dart`.

## Store image gaps (exact, in repo today)

Apple phone 1290x2796: ar 5/10, en 5/10 (missing 06-10 each). iPad: ar 0/10, en 0/10. Header 3840x1646: ar/en missing. Search 3840x2560: ar/en missing. Play phone ar/en 5/8, feature ar/en present 1024x500.

Apple needs 10 phone + 10 iPad screenshots per locale (ar, en), plus
header and search assets per locale, before submission. Image work is
Omar personal's lane; do not submit until the set is complete and
visually reviewed.
