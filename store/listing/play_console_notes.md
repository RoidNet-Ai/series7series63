# Google Play listing notes (Series & SIE Prep)

Written with flutter-android-store-listing, as the user chose (keyword density, emoji headers, check-mark bullets). Claims stay factual: counts are real (1,205 questions: 206 SIE, 580 Series 7, 419 Series 63), no pass-rate or "best" claims.

Keywords (volumes from keywords.roidnet.com, Google Ads data, US, monthly, fetched 2026-11-27):
- Primary: "series 7 exam" 22,200 (CPC 9.22, LOW)
- Secondary: "sie exam" 33,100; "series 63 exam" 1,900; "series 7 practice test" 5,400; "series 63 practice test" 1,300; "sie exam prep" 5,400; "finra exam" 1,900; "sie practice test" 1,000
- Saudi Arabia (2682) volumes for the same terms: 0 to 70 per month. The Arabic listing has no demand evidence; US is the market.
Counts in full description (en): "series 7 exam" 15, "sie exam" 12, "series 63 exam" 11, "practice test" 8.

Categories (in order): Education, Finance, Books & Reference
Tags (English): Test preparation, Study guide, Education, Investment, Finance, Personal finance

Subscription metadata (read from lib/core/billing: product ids pro_monthly, pro_yearly, pro_lifetime; entitlement pro). Base plan ids are for the user to confirm in Play Console:
- pro_monthly (11/40), Name "Pro - Monthly" (13/55), base plan "pro-monthly-plan" (16/63)
- pro_yearly (10/40), Name "Pro - Yearly" (12/55), base plan "pro-yearly-plan" (15/63)
- pro_lifetime (12/40) one-time product, Name "Pro - Lifetime" (14/55)
Prices are set by the user in the console.

Pricing decision (2026-11-30, evidence gathered live):
- Achievable (course leader, web): SIE $99, Series 7 $199, one-year access each (https://achievable.me/pricing.md).
- GoFINRA (app/web Q-bank, closest app comp): $9.99/month, all five FINRA exams (https://gofinra.com/en/pricing).
- LearnZapp (mobile): securities app price not published in search results; their ISC2 app runs $16.99/month or $139.99/year (https://academy.tieronedefense.com/resources/cissp-prep-tools-compared, checked 2026-09-15 by that page).
- Pocket Prep (mobile): $20.99/month, $124.99/year (same comparison page).
Recommended price points (USD, US is the market): pro_monthly $9.99, pro_yearly $49.99, pro_lifetime $99.99. Basis: app-tier comps cluster at $9.99-20.99/month, course-tier at $99-199 one-time; we cover three exams in one app. A weekly plan at $4.99 was also recommended to the user (short-run option); the standing plan set is monthly + yearly + lifetime, so pro_weekly is not in code or this catalog until the user confirms it.
Displayed prices always come from the store at runtime; nothing price-related is hardcoded in the UI.

iOS (flutter-ios-store-listing): name "Series 7 63 SIE Exam Prep 2027" (28), subtitle "FINRA and NASAA practice tests" (30), keyword field 98 chars with no word repeated from name or subtitle, no pricing in the description (renewal terms go in the IAP metadata and in the app).

Keyword cross-check: anthonyhayes.io/keyword-intent is the upstream data source behind keywords.roidnet.com (the tool's page calls that API), so it is the same Google Ads data and not an independent check. Its direct API returned 502 on 2026-11-27; the roidnet proxy answered. No differences could be measured.

Update 2026-11-27 (user): keywords repeat naturally, no forced density counts, no keyword lists, no caps for ranking. The Play full description was rewritten that way; the count lines above are superseded.
