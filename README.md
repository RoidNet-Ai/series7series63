# Series & SIE Prep (com.roidnet.series7series63)

Practice questions and timed mock exams for three FINRA / NASAA exams:
SIE, Series 7 and Series 63. Flutter, offline-first, English.

- Topic practice for each exam, per-exam mock exams at the published question
  count, time limit and pass mark (SIE 75 q / 105 min / 70%, Series 7 125 q /
  225 min / 72%, Series 63 60 q / 75 min / 72%; see `AppConfig.tracks`).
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
  a release build without ids shows no ads.
- CI: `ci.yml` (analyze, test, build), `android_release.yml` (manual signed
  release), `screenshots.yml` (renders screenshots).
