#!/usr/bin/env bash
# Check balance of MSCA wallet. Requires WALLET_ID in .env.
set -euo pipefail
source "$(dirname "$0")/../.env"

curl --silent --request GET \
  --url "${CIRCLE_BASE_URL}/v1/w3s/wallets/${WALLET_ID}/balances" \
  --header 'accept: application/json' \
  --header "authorization: Bearer ${CIRCLE_API_KEY}" | python3 -m json.tool
