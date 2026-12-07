# Series & SIE Prep (com.roidnet.series7series63)

Practice questions and timed mock exams for three FINRA / NASAA exams:
SIE, Series 7 and Series 63. Flutter, offline-first, English.

- Topic practice for each exam, per-exam mock exams at the published question
  count, time limit and pass mark (SIE 75 q / 105 min / 70%, Series 7 125 q /
  225 min / 72%, Series 63 60 q / 75 min / 43 of 60; see `AppConfig.tracks`).
- Missed-question queue, bookmarks, search, diagnostic test, stats by topic.
- No pass-probability claims anywhere: the app shows the user's own accuracy
  next to the pass mark.
- Question bank: original questions only. Source of truth is the plain-text
  bank in `tools/bank/*.txt` (one question per line); run
  `python3 tools/build_bank.py` to regenerate `assets/questions/*.json`.
  Each question has an explanation and a rule or outline reference.
- Billing: RevenueCat, keys passed at build time
  (`--dart-define=RC_ANDROID_KEY=... --dart-define=RC_IOS_KEY=...`); without
  keys nothing is gated.
- Ads: AdMob banner ids passed at build time
  (`--dart-define=ADMOB_BANNER_ANDROID=... --dart-define=ADMOB_BANNER_IOS=...`,
  Android app id via `-PADMOB_APP_ID=...`). Debug builds use Google test ids;
  a release build without ids shows no banner.
- CI: `ci.yml` (analyze, test, build), `android_release.yml` (manual signed
  release), `screenshots.yml` (renders screenshots).

## Monetization (RevenueCat)

Entitlement id: `pro`. Offering: `default` (current), plus optional `welcome`.

| Package | Store product id contains | Type |
| --- | --- | --- |
| Weekly | `pro_weekly` | auto-renewing subscription |
| Monthly | `pro_monthly` | auto-renewing subscription |
| Yearly | `pro_yearly` | auto-renewing subscription |
| Lifetime | `pro_lifetime` | one-time (non-consumable) purchase |

Full product ids are `com.roidnet.series7series63.<product>`; Google appends the base plan id to subscription ids, which is why matching uses "contains". All three attach to the `pro` entitlement. Prices come from the store at runtime; none are hardcoded. Decided console price points (USD, confirmed by the user 2026-11-30): weekly $4.99, monthly $9.99, yearly $49.99, lifetime $99.99; evidence and rationale in store/listing/play_console_notes.md.

Plan set choice, from competitor listings read on 2026-11-27: Tuli "Series 7 Exam Center" App Store lists an all-exams subscription at $9.99 per month; Cargo Teleport "Series 7 Exam Pro" lists a monthly subscription at $9.99 and a lifetime version at $24.99; Learnzapp offers 1, 3, 6 and 12 month plans at $24.99, $59.99, $99.99 and $149.99 (App Store). No weekly plan was seen on these competitors; the user still decided to include one at $4.99 (2026-11-30). Exam prep is short-term, so monthly is the default; the paywall pre-selects it when the user says the test is soon.

Renewal terms are shown on the paywall (store price, automatic renewal, cancel in store settings). The paywall never says "free trial" itself; any introductory price comes from the store and its terms are shown by the store before purchase.

## RevenueCat keys
Public RevenueCat SDK keys (not secrets) are in `revenuecat.dart_defines.json`. Build with `flutter build ... --dart-define-from-file=revenuecat.dart_defines.json`; the code reads `RC_IOS_KEY` / `RC_ANDROID_KEY` via `String.fromEnvironment`. For CI, pass the same two values as dart-defines.
