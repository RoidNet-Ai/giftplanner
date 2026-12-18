# Gift Planner: Occasions & Budget

A gift list by person and occasion: the idea, the budget, the date, whether it was bought and whether it was given, with the whole year's spending in one total.

مخطط الهدايا: المناسبات والميزانية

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
- Ads and purchases are wired but inert until their ids exist: an empty id means
  no ad is requested and billing stays unconfigured.
