# App Privacy / Data Safety answers (Series 7, 63 & SIE Prep)

Enter these in App Store Connect (App Privacy) and Play Console (Data Safety,
or import store/data_safety.csv). They match the app as built: no account,
progress stored on device, AdMob ads, RevenueCat purchases, Firebase
Analytics/Crashlytics, Firestore remote config.

- Data used to track you: Device ID (IDFA via AdMob, ATT-gated).
- Data linked to you: none.
- Data not linked to you: Device ID (ads, app functionality), Purchase
  History (app functionality), Product Interaction (analytics), Crash Data
  (app functionality).
- Play Data Safety: collects and shares Device/other IDs (advertising),
  collects Purchase history and App interactions and Crash logs; encrypted in
  transit; no account creation; data deletion via support email.
- Advertising ID declaration: yes, used for advertising (AdMob).
- Target audience: 18+ (professional exam prep, not directed at children).
