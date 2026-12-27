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
command -v gcloud >/dev/null || { echo "gcloud is not on this runner"; exit 1; }
if ! gcloud auth activate-service-account --key-file="$KEY" 2>/tmp/gcloud.err; then
  echo "the FIREBASE_SA_JSON secret could not authenticate: $(head -3 /tmp/gcloud.err | tr '\n' ' ')"
  exit 1
fi
if ! TOKEN=$(gcloud auth print-access-token); then
  echo "gcloud authenticated but printed no access token"; exit 1
fi
echo "::add-mask::$TOKEN"
API=https://firebase.googleapis.com/v1beta1
APP=$(curl -fsS -H "Authorization: Bearer $TOKEN" "$API/projects/$PROJECT/androidApps" \
  | jq -r --arg p "$PKG" '[.apps[]? | select(.packageName==$p) | .appId][0] // empty')
[ -n "$APP" ] || { echo "Android app $PKG is not registered in Firebase project $PROJECT"; exit 1; }
curl -fsS -H "Authorization: Bearer $TOKEN" "$API/projects/$PROJECT/androidApps/$APP/config" \
  | jq -r '.configFileContents' | base64 -d > android/app/google-services.json
# A config can carry more than one client, and client[0] is not always this
# app's - the trace on 27 December showed the write succeeding and this check
# failing on a file that was correct. Ask whether the package is in the file,
# not whether it is first.
jq -e --arg p "$PKG" '[.client[]? | select(.client_info.android_client_info.package_name == $p)] | length > 0' android/app/google-services.json >/dev/null \
  || { echo "google-services.json was written but carries no client for $PKG"; exit 1; }
echo "google-services.json written for $PKG (project $PROJECT)"
