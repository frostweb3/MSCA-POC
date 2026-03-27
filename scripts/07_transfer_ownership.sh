#!/usr/bin/env bash
# Transfer MSCA ownership to an external EOA.
# Requires WALLET_ID, MSCA_ADDRESS, EXTERNAL_OWNER_ADDRESS in .env.
set -euo pipefail
source "$(dirname "$0")/../.env"

CIPHERTEXT=$(.venv/bin/python3 scripts/gen_ciphertext.py)
IDEMPOTENCY_KEY=$(python3 -c "import uuid; print(uuid.uuid4())")

echo "Transferring ownership of ${MSCA_ADDRESS} to ${EXTERNAL_OWNER_ADDRESS}..."

RESPONSE=$(curl --silent --request POST \
  --url "${CIRCLE_BASE_URL}/v1/w3s/developer/transactions/contractExecution" \
  --header 'accept: application/json' \
  --header 'content-type: application/json' \
  --header "authorization: Bearer ${CIRCLE_API_KEY}" \
  --data "{
    \"abiParameters\": [\"${EXTERNAL_OWNER_ADDRESS}\"],
    \"idempotencyKey\": \"${IDEMPOTENCY_KEY}\",
    \"abiFunctionSignature\": \"transferNativeOwnership(address)\",
    \"contractAddress\": \"${MSCA_ADDRESS}\",
    \"refId\": \"Transfer ownership to user EOA\",
    \"walletId\": \"${WALLET_ID}\",
    \"entitySecretCiphertext\": \"${CIPHERTEXT}\",
    \"feeLevel\": \"MEDIUM\"
  }")

echo "$RESPONSE" | python3 -m json.tool

TX_ID=$(echo "$RESPONSE" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d['data']['id'])" 2>/dev/null || true)

if [[ -z "$TX_ID" ]]; then
  echo "Could not extract transaction ID — see response above." >&2
  exit 1
fi

echo ""
echo "Circle Transaction ID: ${TX_ID}"
echo "Polling for on-chain tx hash..."

TX_HASH=""
for i in $(seq 1 30); do
  TX_RESPONSE=$(curl --silent --request GET \
    --url "${CIRCLE_BASE_URL}/v1/w3s/transactions/${TX_ID}" \
    --header 'accept: application/json' \
    --header "authorization: Bearer ${CIRCLE_API_KEY}")

  TX_HASH=$(echo "$TX_RESPONSE" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d['data']['transaction'].get('txHash',''))" 2>/dev/null || true)
  STATE=$(echo "$TX_RESPONSE" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d['data']['transaction'].get('state',''))" 2>/dev/null || true)

  echo "  [${i}/30] state=${STATE} txHash=${TX_HASH:-pending}"

  if [[ -n "$TX_HASH" && "$TX_HASH" != "None" ]]; then
    break
  fi

  if [[ "$STATE" == "FAILED" || "$STATE" == "CANCELLED" ]]; then
    echo "Transaction ended in state: ${STATE}" >&2
    exit 1
  fi

  sleep 3
done

echo ""
if [[ -n "$TX_HASH" && "$TX_HASH" != "None" ]]; then
  echo "✅ Ownership transfer confirmed!"
  echo "   Tx Hash  : ${TX_HASH}"
  echo "   Etherscan: https://sepolia.etherscan.io/tx/${TX_HASH}"
else
  echo "⏳ Tx hash not yet available. Check later with:"
  echo "   make check-tx TX_ID=${TX_ID}"
fi
