#!/usr/bin/env bash
# Upload a package to Microsoft Edge Add-ons and submit it for certification,
# using the official Edge Add-ons REST API (v1.1, API-key auth) with plain curl.
# https://learn.microsoft.com/microsoft-edge/extensions-chromium/publish/api/using-addons-api
#
#   scripts/publish-edge.sh dist/simple-suspender-edge-<version>.zip
#
# Required environment (GitHub secrets):
#   EDGE_PRODUCT_ID   Partner Center > the extension > Overview (Product ID)
#   EDGE_CLIENT_ID    Partner Center > Publish API
#   EDGE_API_KEY      Partner Center > Publish API (expires; renew there)
set -euo pipefail
zip_file="${1:?usage: $0 <package.zip>}"
: "${EDGE_PRODUCT_ID:?missing}" "${EDGE_CLIENT_ID:?missing}" "${EDGE_API_KEY:?missing}"

api="https://api.addons.microsoftedge.microsoft.com/v1/products/$EDGE_PRODUCT_ID/submissions"
auth=(-H "Authorization: ApiKey $EDGE_API_KEY" -H "X-ClientID: $EDGE_CLIENT_ID")

# POST, then return the operation id from the Location header.
start_operation() {
  local headers
  headers="$(curl -fsS -D - -o /dev/null "${auth[@]}" -X POST "$@")"
  echo "$headers" | tr -d '\r' | awk 'tolower($1)=="location:" {print $2}' | sed 's|.*/||'
}

# Poll an operation until it leaves InProgress (max ~10 minutes).
wait_for() {
  local url="$1" body status
  for _ in $(seq 60); do
    body="$(curl -fsS "${auth[@]}" "$url")"
    status="$(echo "$body" | jq -r .status)"
    [[ "$status" != "InProgress" ]] && break
    sleep 10
  done
  echo "$body" | jq .
  [[ "$status" == "Succeeded" ]]
}

echo "Uploading $zip_file ..."
op="$(start_operation -H "Content-Type: application/zip" -T "$zip_file" "$api/draft/package")"
if ! wait_for "$api/draft/package/operations/$op"; then
  echo "::error::Edge Add-ons upload failed"
  exit 1
fi

echo "Submitting for certification ..."
notes="Automated release from ${GITHUB_SERVER_URL:-https://github.com}/${GITHUB_REPOSITORY:-VehpuS/simple-cross-browser-suspender}. Source is unminified and identical to the repository at this tag."
op="$(start_operation -H "Content-Type: application/json" \
  --data "$(jq -n --arg n "$notes" '{notes: $n}')" "$api")"
if ! wait_for "$api/operations/$op"; then
  echo "::error::Edge Add-ons publish failed"
  exit 1
fi
echo "Submitted. Status: https://partner.microsoft.com/dashboard/microsoftedge/overview"
