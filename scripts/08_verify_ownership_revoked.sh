#!/usr/bin/env bash
# Verify Circle no longer controls the MSCA by attempting a transfer — it should fail with 403/unauthorized.
# Requires WALLET_ID, USDC_TOKEN_ID, RECIPIENT_ADDRESS in .env.
set -euo pipefail
source "$(dirname "$0")/../.env"

CIPHERTEXT=$(.venv/bin/python3 scripts/gen_ciphertext.py)
IDEMPOTENCY_KEY=$(python3 -c "import uuid; print(uuid.uuid4())")

echo "Attempting transfer via Circle API (should fail after ownership transfer)..."

RESPONSE=$(curl --silent --request POST \
  --url "${CIRCLE_BASE_URL}/v1/w3s/developer/transactions/transfer" \
  --header 'accept: application/json' \
  --header 'content-type: application/json' \
  --header "authorization: Bearer ${CIRCLE_API_KEY}" \
  --data "{
    \"idempotencyKey\": \"${IDEMPOTENCY_KEY}\",
    \"walletId\": \"${WALLET_ID}\",
    \"tokenId\": \"${USDC_TOKEN_ID}\",
    \"destinationAddress\": \"${RECIPIENT_ADDRESS}\",
    \"amounts\": [\"0.001\"],
    \"feeLevel\": \"MEDIUM\",
    \"entitySecretCiphertext\": \"${CIPHERTEXT}\"
  }")

echo "$RESPONSE" | python3 -m json.tool

echo ""
echo "If ownership was transferred correctly, the response above should contain an error."
