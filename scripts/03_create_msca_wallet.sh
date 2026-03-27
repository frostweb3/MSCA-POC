#!/usr/bin/env bash
# Create an MSCA (SCA) wallet on ETH-SEPOLIA.
# Save the returned walletId and address into WALLET_ID and MSCA_ADDRESS in .env.
set -euo pipefail
source "$(dirname "$0")/../.env"

CIPHERTEXT=$(.venv/bin/python3 scripts/gen_ciphertext.py)
IDEMPOTENCY_KEY=$(python3 -c "import uuid; print(uuid.uuid4())")

curl --silent --request POST \
  --url "${CIRCLE_BASE_URL}/v1/w3s/developer/wallets" \
  --header 'accept: application/json' \
  --header 'content-type: application/json' \
  --header "authorization: Bearer ${CIRCLE_API_KEY}" \
  --data "{
    \"idempotencyKey\": \"${IDEMPOTENCY_KEY}\",
    \"accountType\": \"SCA\",
    \"blockchains\": [\"ETH-SEPOLIA\"],
    \"count\": 1,
    \"entitySecretCiphertext\": \"${CIPHERTEXT}\",
    \"walletSetId\": \"${WALLET_SET_ID}\"
  }" | python3 -m json.tool
