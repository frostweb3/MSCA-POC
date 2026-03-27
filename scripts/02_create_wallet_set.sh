#!/usr/bin/env bash
# Create a Wallet Set. Save the returned walletSetId into WALLET_SET_ID in .env.
set -euo pipefail
source "$(dirname "$0")/../.env"

CIPHERTEXT=$(.venv/bin/python3 scripts/gen_ciphertext.py)
IDEMPOTENCY_KEY=$(python3 -c "import uuid; print(uuid.uuid4())")

curl --silent --request POST \
  --url "${CIRCLE_BASE_URL}/v1/w3s/developer/walletSets" \
  --header 'accept: application/json' \
  --header 'content-type: application/json' \
  --header "authorization: Bearer ${CIRCLE_API_KEY}" \
  --data "{
    \"idempotencyKey\": \"${IDEMPOTENCY_KEY}\",
    \"name\": \"LendSpring Phase1 WalletSet\",
    \"entitySecretCiphertext\": \"${CIPHERTEXT}\"
  }" | python3 -m json.tool
