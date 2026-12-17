#!/usr/bin/env bash
# Upload a package to the Chrome Web Store and submit it for review,
# using the official Chrome Web Store API v2 with plain curl.
# https://developer.chrome.com/docs/webstore/using-api
#
#   scripts/publish-chrome.sh dist/simple-suspender-chrome-<version>.zip
#
# Required environment (GitHub secrets):
#   CWS_CLIENT_ID, CWS_CLIENT_SECRET, CWS_REFRESH_TOKEN  OAuth client + refresh token
#   CWS_PUBLISHER_ID                                     Developer Dashboard > Account
#   CWS_EXTENSION_ID                                     the 32-letter item id
# Optional:
#   CWS_CANCEL_PENDING=true   cancel a submission still in review first, so this
#                             package replaces it (the store refuses uploads
#                             while an item is in review)
set -euo pipefail
zip_file="${1:?usage: $0 <package.zip>}"
: "${CWS_CLIENT_ID:?missing}" "${CWS_CLIENT_SECRET:?missing}" "${CWS_REFRESH_TOKEN:?missing}"
: "${CWS_PUBLISHER_ID:?missing}" "${CWS_EXTENSION_ID:?missing}"

api="https://chromewebstore.googleapis.com"
item="publishers/$CWS_PUBLISHER_ID/items/$CWS_EXTENSION_ID"

token_response="$(curl -sS https://oauth2.googleapis.com/token \
  --data-urlencode "client_id=$CWS_CLIENT_ID" \
  --data-urlencode "client_secret=$CWS_CLIENT_SECRET" \
  --data-urlencode "refresh_token=$CWS_REFRESH_TOKEN" \
  --data-urlencode "grant_type=refresh_token")"
if ! token="$(echo "$token_response" | jq -er .access_token)"; then
  # Only Google's error code and description are printed, never the credentials.
  echo "::error::Google OAuth token request failed: $(echo "$token_response" | jq -c '{error, error_description}' 2>/dev/null || echo 'unreadable response')"
  echo "invalid_grant: the refresh token is expired, revoked, or was issued to a different OAuth client than CWS_CLIENT_ID."
  echo "invalid_client: CWS_CLIENT_ID / CWS_CLIENT_SECRET are wrong. See PUBLISHING.md to regenerate."
  exit 1
fi
echo "::add-mask::$token"
auth=(-H "Authorization: Bearer $token")

if [[ "${CWS_CANCEL_PENDING:-false}" == "true" ]]; then
  echo "Current status:"
  curl -fsS "${auth[@]}" "$api/v2/$item:fetchStatus" | jq '{submittedItemRevisionStatus, publishedItemRevisionStatus}'
  echo "Cancelling the pending submission (if any) ..."
  curl -fsS "${auth[@]}" -X POST -H "Content-Type: application/json" -d '{}' \
    "$api/v2/$item:cancelSubmission" > /dev/null
  echo "Cancelled."
fi

echo "Uploading $zip_file ..."
upload="$(curl -sS "${auth[@]}" -X POST -T "$zip_file" "$api/upload/v2/$item:upload")"
echo "$upload" | jq .
state="$(echo "$upload" | jq -r '.uploadState // empty')"

# Large uploads can finish asynchronously; poll until done (max ~5 minutes).
for _ in $(seq 30); do
  [[ "$state" == "IN_PROGRESS" || "$state" == "UPLOAD_IN_PROGRESS" ]] || break
  sleep 10
  state="$(curl -fsS "${auth[@]}" "$api/v2/$item:fetchStatus" | jq -r '.lastAsyncUploadState // empty')"
  echo "upload state: $state"
done
if [[ "$state" != "SUCCEEDED" ]]; then
  echo "::error::Chrome Web Store upload did not succeed (state: ${state:-unknown})"
  exit 1
fi

echo "Submitting for review ..."
publish="$(curl -sS "${auth[@]}" -X POST -H "Content-Type: application/json" -d '{}' \
  "$api/v2/$item:publish")"
echo "$publish" | jq .
if echo "$publish" | jq -e '.error' >/dev/null; then
  echo "::error::Chrome Web Store publish request failed"
  exit 1
fi
echo "Submitted. Review status: https://chrome.google.com/webstore/devconsole"
