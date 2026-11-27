# Firestore config/app_control (not created, content for the user)

Not written to Firestore. Shared project `roidnet-ai`, document `config/app_control`. AppUpdateService reads these fields, optionally nested under the key `com_roidnet_series7series63` (package name with underscores), then `android` or `ios`:

```json
{
  "com_roidnet_series7series63": {
    "latest_version": "1.0.0",
    "min_version": "1.0.0",
    "force_update": false,
    "store_url_android": "https://play.google.com/store/apps/details?id=com.roidnet.series7series63",
    "update_title_en": "Update available",
    "update_msg_en": "A new version is available with improvements. Please update.",
    "update_title_ar": "يتوفر تحديث",
    "update_msg_ar": "يتوفر إصدار جديد مع تحسينات. يرجى التحديث."
  }
}
```
If the document or the fields are missing, the app shows nothing. Read access for clients is needed in the Firestore rules (read-only on config/app_control).
