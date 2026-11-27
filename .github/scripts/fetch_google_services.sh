#!/usr/bin/env bash
# Fetches android/app/google-services.json from the Firebase Management API.
# Needs env FIREBASE_SA_JSON (service account key). Never prints the key or the file.
set -euo pipefail
PROJECT="${FIREBASE_PROJECT:-roidnet-ai}"
PKG="${ANDROID_PACKAGE:-com.roidnet.series7series63}"
: "${FIREBASE_SA_JSON:?FIREBASE_SA_JSON secret is missing}"
KEY="$(mktemp)"
trap 'rm -f "$KEY"' EXIT
printf '%s' "$FIREBASE_SA_JSON" > "$KEY"
if ! jq -e . "$KEY" >/dev/null 2>&1; then
  # The secret may hold base64-encoded JSON.
  printf '%s' "$FIREBASE_SA_JSON" | base64 -d > "$KEY" 2>/dev/null || true
  jq -e .type "$KEY" >/dev/null 2>&1 || { echo "FIREBASE_SA_JSON is neither JSON nor base64 JSON"; exit 1; }
fi
gcloud auth activate-service-account --key-file="$KEY" >/dev/null 2>&1 || { echo "gcloud auth failed"; exit 1; }
TOKEN=$(gcloud auth print-access-token --scopes=https://www.googleapis.com/auth/cloud-platform,https://www.googleapis.com/auth/firebase 2>/dev/null || gcloud auth print-access-token)
echo "::add-mask::$TOKEN"
API=https://firebase.googleapis.com/v1beta1
APP=$(curl -sS --fail-with-body -H "Authorization: Bearer $TOKEN" "$API/projects/$PROJECT/androidApps" \
  | jq -r --arg p "$PKG" '[.apps[]? | select(.packageName==$p) | .appId][0] // empty')
[ -n "$APP" ] || { echo "Android app $PKG is not registered in Firebase project $PROJECT"; exit 1; }
curl -sS --fail-with-body -H "Authorization: Bearer $TOKEN" "$API/projects/$PROJECT/androidApps/$APP/config" \
  | jq -r '.configFileContents' | base64 -d > android/app/google-services.json
# The file holds one client per app in the shared project, so look for ours, not client[0].
jq -e --arg p "$PKG" 'any(.client[]; .client_info.android_client_info.package_name == $p)' android/app/google-services.json >/dev/null || { echo "No client for $PKG in the fetched config"; exit 1; }
echo "google-services.json written for $PKG (project $PROJECT)"
