#!/usr/bin/env bash
# Fetch your entity's public key from Circle.
# Copy the value into ENTITY_PUBLIC_KEY in .env.
set -euo pipefail
source "$(dirname "$0")/../.env"

curl --silent --request GET \
  --url "${CIRCLE_BASE_URL}/v1/w3s/config/entity/publicKey" \
  --header 'accept: application/json' \
  --header "authorization: Bearer ${CIRCLE_API_KEY}" | python3 -m json.tool
