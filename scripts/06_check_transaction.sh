#!/usr/bin/env bash
# Check status of a transaction by ID.
# Usage: ./scripts/06_check_transaction.sh <TRANSACTION_ID>
set -euo pipefail
source "$(dirname "$0")/../.env"

TX_ID="${1:?Usage: $0 <TRANSACTION_ID>}"

RESPONSE=$(curl --silent --request GET \
  --url "${CIRCLE_BASE_URL}/v1/w3s/transactions/${TX_ID}" \
  --header 'accept: application/json' \
  --header "authorization: Bearer ${CIRCLE_API_KEY}")

echo "$RESPONSE" | python3 -m json.tool

TX_HASH=$(echo "$RESPONSE" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d['data']['transaction'].get('txHash',''))" 2>/dev/null || true)
STATE=$(echo "$RESPONSE" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d['data']['transaction'].get('state',''))" 2>/dev/null || true)

echo ""
echo "Circle Transaction ID : ${TX_ID}"
echo "State                 : ${STATE}"

if [[ -n "$TX_HASH" && "$TX_HASH" != "None" ]]; then
  echo "Tx Hash               : ${TX_HASH}"
  echo "Etherscan             : https://sepolia.etherscan.io/tx/${TX_HASH}"
else
  echo "Tx Hash               : (not yet available)"
fi
