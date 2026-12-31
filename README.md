# Gift Budget Planner

A gift list by person and occasion: the idea, the budget, the date, whether it was bought and whether it was given, with the whole year's spending in one total.

مخطط ميزانية الهدايا

## What it is

The idea you had in June is gone by December. This keeps a list per person: what you thought of, what it costs, when it is needed, and what you have already bought, so the last week before a birthday is not a panic and the year has a number.

## Build

```
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

## Store identity

- Package: `com.roidnet.giftplanner`
- Repo: `giftplanner`
- Version 1.1.0+2. All five ad formats are wired (banner above the bottom
  bar, interstitial after a saved record, app-open on return from
  background, native in the records list labelled as an ad, rewarded for
  5 extra free records); Pro removes all ads. One-time Pro
  `pro_lifetime` 6.99 USD, discount `pro_lifetime_discount`
  4.99 USD shown when the first paywall is closed. Free
  limit 15 records, visible in the app. AdMob ids are pinned
  by CI from the live records named `giftplanner`; no store submission before
  Muhammad's APK test.
