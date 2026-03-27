# Circle MSCA — Creation & Ownership Delegation POC

A step-by-step proof of concept for creating a **Modular Smart Contract Account (MSCA)** using the Circle Programmable Wallets API and transferring ownership to an externally-managed EOA.

**What this demonstrates:**
- Creating a developer-controlled MSCA on EVM testnet
- Deploying it on-chain via a first token transfer
- Transferring sole ownership to a user's EOA
- Proving Circle retains zero authority after handoff

> **Network:** ETH-Sepolia testnet
> **Standards:** ERC-4337 (account abstraction) · ERC-6900 (modular plugins)

---

## Table of Contents

1. [Prerequisites](#1-prerequisites)
2. [Project Setup](#2-project-setup)
3. [Console Setup — Circle Developer Account](#3-console-setup--circle-developer-account)
4. [Generate Entity Secret](#4-generate-entity-secret)
5. [Fetch Entity Public Key](#5-fetch-entity-public-key)
6. [Register the Entity Secret Ciphertext](#6-register-the-entity-secret-ciphertext)
7. [Create a Wallet Set](#7-create-a-wallet-set)
8. [Create the MSCA Wallet](#8-create-the-msca-wallet)
9. [Fund the Wallet](#9-fund-the-wallet)
10. [Test Transfer — Deploys MSCA On-Chain](#10-test-transfer--deploys-msca-on-chain)
11. [Transfer Ownership to an External EOA](#11-transfer-ownership-to-an-external-eoa)
12. [Verify EOA Control via Foundry](#12-verify-eoa-control-via-foundry)
13. [Verify Circle API is Locked Out](#13-verify-circle-api-is-locked-out)
14. [Makefile Reference](#14-makefile-reference)
15. [Project Structure](#15-project-structure)
16. [Contract Addresses](#16-contract-addresses)
17. [Troubleshooting](#17-troubleshooting)

---

## 1. Prerequisites

Install the following tools before you begin.

### System Tools

| Tool | Version | Install |
|------|---------|---------|
| Python | 3.9+ | [python.org](https://www.python.org/downloads/) |
| OpenSSL | any | Ships with macOS / Linux. Windows: [slproweb.com](https://slproweb.com/products/Win32OpenSSL.html) |
| curl | any | Ships with macOS / Linux |
| Foundry (`cast`) | latest | See below |

**Install Foundry** (provides `cast`, `forge`, `anvil`):

```bash
curl -L https://foundry.paradigm.xyz | bash
source ~/.zshenv        # or ~/.bashrc on Linux
foundryup
cast --version          # should print: cast x.x.x
```

### Circle Developer Account

1. Sign up at [console.circle.com](https://console.circle.com)
2. Ensure you are on the **Testnet** environment (toggle in the top-right)
3. Navigate to **Keys** → **Create a key** → select **API Key**
4. Copy the generated key — it starts with `TEST_API_KEY:`

---

## 2. Project Setup

```bash
# Clone and enter the project
git clone https://github.com/frostweb3/MSCA-POC
cd MSCA-POC

# Create the Python virtual environment and install dependencies
make setup

# Copy the environment template
cp .env.example .env
```

Open `.env` and fill in `CIRCLE_API_KEY` with the key from the console. Leave all other fields blank for now — each step below tells you exactly which value to add and when.

```bash
# .env — minimum to start
CIRCLE_API_KEY=TEST_API_KEY:xxxxxxxx:xxxxxxxx
CIRCLE_BASE_URL=https://api.circle.com
```

> **Never commit `.env`** — it is already listed in `.gitignore`.
> Use `.env.example` as the safe, committed template.

---

## 3. Console Setup — Circle Developer Account

Before any API call can be made you must register your Entity Secret in the Circle Developer Console. This is a **one-time setup** per project.

**What is the Entity Secret?**
A 32-byte random value that proves you own this developer entity. Circle never stores the raw value — only the RSA-encrypted *ciphertext* of it. Every API call that moves funds requires a fresh ciphertext derived from this secret.

---

## 4. Generate Entity Secret

```bash
make gen-secret
```

This runs `openssl rand -hex 32` and prints a 64-character hex string. Copy the output into `.env`:

```bash
ENTITY_SECRET=<your-64-char-hex-string>
```

> **Store this value permanently.** If you lose it you lose access to every wallet created under this entity. Do not regenerate unless starting a brand-new entity.

---

## 5. Fetch Entity Public Key

Circle uses RSA-OAEP asymmetric encryption. Your entity has a public key on Circle's servers that you use to encrypt the Entity Secret before each API call.

```bash
make public-key
```

**Expected response:**

```json
{
  "data": {
    "publicKey": "-----BEGIN PUBLIC KEY-----\nMIICIjAN...\n-----END PUBLIC KEY-----\n",
    "entityId": "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"
  }
}
```

Copy the full `publicKey` value (including the `-----BEGIN` / `-----END` lines) into `.env`, wrapped in **double quotes**:

```bash
ENTITY_PUBLIC_KEY="-----BEGIN PUBLIC KEY-----\nMIICIjAN...\n-----END PUBLIC KEY-----\n"
```

> **The quotes are required.** The PEM header contains spaces (`PUBLIC KEY`) which break shell `source` without them.

---

## 6. Register the Entity Secret Ciphertext

This step ties your Entity Secret to your Circle account. It only needs to be done **once**.

**Step 6a — Generate a ciphertext:**

```bash
make ciphertext
```

`scripts/gen_ciphertext.py` encrypts your Entity Secret with the public key (RSA-OAEP + SHA-256) and prints a base64 string. Copy the full output.

**Step 6b — Register in the console:**

1. Go to [console.circle.com](https://console.circle.com) → **Configurator**
2. Paste the ciphertext into the **Entity Secret Ciphertext** field
3. Click **Register** — you should see a green confirmation

Registration is complete. You do not need to repeat this step.

> **Note:** `make ciphertext` generates a *fresh* ciphertext every run. This is intentional — each ciphertext is single-use per API request. The scripts handle this automatically.

---

## 7. Create a Wallet Set

A Wallet Set is the top-level container that groups wallets under your entity. You need exactly one before creating any wallets.

```bash
make wallet-set
```

**Expected response (truncated):**

```json
{
  "data": {
    "walletSet": {
      "id": "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx",
      "name": "MSCA POC Wallet Set"
    }
  }
}
```

Copy the `id` into `.env`:

```bash
WALLET_SET_ID=<wallet-set-id-from-response>
```

---

## 8. Create the MSCA Wallet

This creates a Smart Contract Account (`accountType: SCA`) on ETH-Sepolia. The wallet exists in Circle's system but is **not yet deployed on-chain** — that happens on the first outbound transaction.

```bash
make wallet
```

**Expected response (truncated):**

```json
{
  "data": {
    "wallets": [
      {
        "id": "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx",
        "address": "0xYourMSCAAddressHere",
        "accountType": "SCA",
        "blockchain": "ETH-SEPOLIA",
        "state": "LIVE"
      }
    ]
  }
}
```

Add both values to `.env`:

```bash
WALLET_ID=<wallet-id-from-response>
MSCA_ADDRESS=<msca-address-from-response>
```

---

## 9. Fund the Wallet

The MSCA address needs testnet ETH (for gas) and testnet USDC (for the test transfer).

**Get Sepolia ETH:**
- [sepoliafaucet.com](https://sepoliafaucet.com) (requires Alchemy account)
- [faucet.quicknode.com/ethereum/sepolia](https://faucet.quicknode.com/ethereum/sepolia)

**Get Sepolia USDC:**
- [faucet.circle.com](https://faucet.circle.com) — select **USDC** + **ETH Sepolia**, paste your `MSCA_ADDRESS`

**Verify the balance:**

```bash
make balance
```

Look for both `ETH-SEPOLIA` (native) and `USDC` in `tokenBalances`. Copy the USDC token `id`:

```json
{
  "token": {
    "id": "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx",
    "symbol": "USDC"
  },
  "amount": "20"
}
```

Add to `.env`:

```bash
USDC_TOKEN_ID=<usdc-token-id-from-balance>
RECIPIENT_ADDRESS=0xYourRecipientAddressHere
```

`RECIPIENT_ADDRESS` can be any Sepolia address you control (e.g. your MetaMask testnet address).

---

## 10. Test Transfer — Deploys MSCA On-Chain

The first outbound transaction **deploys the MSCA contract on-chain**. Until this step, the MSCA address is pre-computed but not live on the blockchain.

```bash
make transfer
# Optionally override the amount:
make transfer AMOUNT=0.05
```

The script submits the transfer, then polls until the on-chain `txHash` is available:

```
[1/30] state=INITIATED  txHash=pending
[2/30] state=SENT       txHash=pending
[3/30] state=CONFIRMED  txHash=0xabc123...

✅ Transaction confirmed!
   Tx Hash  : 0xabc123...
   Etherscan: https://sepolia.etherscan.io/tx/0xabc123...
```

Open the Etherscan link and confirm the `To` address shows **Contract** — the MSCA is now deployed on-chain.

---

## 11. Transfer Ownership to an External EOA

This calls `transferNativeOwnership(address)` on the MSCA, passing your EOA address. After this transaction confirms, Circle's managed key has **zero signing authority** over the wallet.

**Add your EOA to `.env`:**

```bash
EXTERNAL_OWNER_ADDRESS=0xYourEOAAddressHere
```

This must be an address whose private key you hold. It becomes the sole, irrevocable owner.

**Run the transfer:**

```bash
make transfer-ownership
```

The script polls until confirmed and prints the tx hash and Etherscan link:

```
✅ Ownership transfer confirmed!
   Tx Hash  : 0xaecb92...
   Etherscan: https://sepolia.etherscan.io/tx/0xaecb92...
```

---

## 12. Verify EOA Control via Foundry

Prove the EOA can command the MSCA directly — no Circle API in the loop. This sends a 1-unit USDC transfer *through* the MSCA, signed only by the EOA's private key.

**Add the private key to `.env`:**

```bash
OWNER_PRIVATE_KEY=0xYourPrivateKeyHere
```

> Use a **testnet-only key**. Never paste a mainnet private key into `.env`.

**Run the cast command (or use the Makefile shortcut):**

```bash
source .env

cast send \
  --gas-limit 1000000 \
  --private-key $OWNER_PRIVATE_KEY \
  --rpc-url $RPC_URL \
  $MSCA_ADDRESS \
  "execute(address,uint256,bytes)" \
  $USDC_CONTRACT_ADDRESS \
  0 \
  $(cast calldata "transfer(address,uint256)" $RECIPIENT_ADDRESS 1)
```

A successful response includes `status: 1 (success)` and a `transactionHash`. The EOA controls the MSCA.

---

## 13. Verify Circle API is Locked Out

Attempt another transfer via the Circle API — it must fail. If ownership was transferred correctly, Circle can no longer sign for this wallet.

```bash
make verify-ownership
```

**Expected error response:**

```json
{
  "code": 155512,
  "message": "The owner of the SCA wallet can not be found in the system, the ownership is transferred to an external wallet.",
  "errors": [
    {
      "error": "invalid_value",
      "message": "SCA wallet without owner wallet"
    }
  ]
}
```

`code 155512` confirms Circle has zero residual control. **The POC is complete.**

---

## 14. Makefile Reference

| Command | Description |
|---------|-------------|
| `make setup` | Create Python venv + install dependencies |
| `make gen-secret` | Generate a new 32-byte entity secret |
| `make public-key` | Fetch entity public key from Circle API |
| `make ciphertext` | Print a fresh entity secret ciphertext |
| `make wallet-set` | Create a new wallet set |
| `make wallet` | Create a new MSCA wallet on ETH-Sepolia |
| `make balance` | Check token balances for the MSCA |
| `make transfer` | Transfer 0.01 USDC (deploys MSCA on-chain) |
| `make transfer AMOUNT=1` | Transfer a custom USDC amount |
| `make check-tx TX_ID=<id>` | Check Circle transaction status + tx hash |
| `make transfer-ownership` | Transfer MSCA ownership to `EXTERNAL_OWNER_ADDRESS` |
| `make verify-ownership` | Confirm Circle API can no longer control the wallet |

---

## 15. Project Structure

```
MSCA-POC/
├── .env                             # Local secrets — never committed
├── .env.example                     # Committed template for new developers
├── .gitignore
├── Makefile                         # All runnable commands
├── requirements.txt                 # Python dependencies (pycryptodome, python-dotenv)
├── README.md                        # This file
│
├── scripts/
│   ├── gen_ciphertext.py            # RSA-OAEP encrypts entity secret → ciphertext
│   ├── 01_get_public_key.sh         # Fetch entity public key from Circle API
│   ├── 02_create_wallet_set.sh      # Create a wallet set
│   ├── 03_create_msca_wallet.sh     # Create SCA wallet (accountType: SCA)
│   ├── 04_check_balance.sh          # Query token balances
│   ├── 05_transfer_usdc.sh          # USDC transfer + poll for on-chain tx hash
│   ├── 06_check_transaction.sh      # Check any transaction by Circle TX ID
│   ├── 07_transfer_ownership.sh     # transferNativeOwnership() + poll
│   └── 08_verify_ownership_revoked.sh  # Confirm Circle is locked out
│
└── demo/
    └── index.html                   # Self-contained interactive demo (open in browser)
```

**Key files explained:**

- **`gen_ciphertext.py`** — Uses `pycryptodome` to RSA-OAEP + SHA-256 encrypt the entity secret with the Circle public key. Called automatically by every script that requires `entitySecretCiphertext`. Produces a unique ciphertext on every execution.
- **`.env.example`** — Safe to commit. Contains all required variable names with empty values and inline comments.
- **`demo/index.html`** — Fully self-contained single-page demo. Double-click to open in any browser — no server or build step needed.

---

## 16. Contract Addresses

| Contract | Network | Address |
|----------|---------|---------|
| MSCA Factory | Mainnet + Sepolia | `0xf61023061ed45fa9eAC4D2670649cE1FD37ce536` |
| MSCA Implementation | Mainnet + Sepolia | `0xD206aC7fEf53d83ED4563E770b28Dba90D0D9eC8` |
| USDC | ETH Sepolia | `0x1c7D4B196Cb0C7B01d743Fbc6116a902379C7238` |

---

## 17. Troubleshooting

### `PUBLIC: command not found` when sourcing `.env`

The `ENTITY_PUBLIC_KEY` PEM value contains spaces and must be wrapped in double quotes:

```bash
# Wrong
ENTITY_PUBLIC_KEY=-----BEGIN PUBLIC KEY-----\nMIIC...

# Correct
ENTITY_PUBLIC_KEY="-----BEGIN PUBLIC KEY-----\nMIIC...\n-----END PUBLIC KEY-----\n"
```

### `401 Invalid credentials`

`CIRCLE_API_KEY` is missing or wrong. Verify it exactly matches the key shown at [console.circle.com](https://console.circle.com) → Keys.

### `tokenId uuid_format` error on transfer

`USDC_TOKEN_ID` is empty in `.env`. Run `make balance` and copy the USDC token `id` field.

### `destinationAddress may not be empty`

`RECIPIENT_ADDRESS` is missing in `.env`. Add any Sepolia address.

### `cast` error: `insufficient funds`

The EOA at `EXTERNAL_OWNER_ADDRESS` has no Sepolia ETH. Fund it from a faucet before running the `cast` command.

### `cast` error: `522 Connection timed out` on RPC

`rpc.sepolia.org` is unreliable. Switch to a stable public RPC in `.env`:

```bash
RPC_URL=https://1rpc.io/sepolia
```

### Circle returns `code 155512` before ownership transfer

The wallet ownership was already transferred in a previous run. Check the MSCA on Etherscan to confirm the current owner.

---

## Security Notes

- **Never commit `.env`** — it contains your Entity Secret and optionally a private key.
- **Entity Secret is permanent** — treat it like a root credential. Back it up in a secrets manager before going to production.
- **`OWNER_PRIVATE_KEY`** — use a dedicated testnet-only burner key. Never reuse a mainnet key.
- On mainnet, use a proper secrets manager (AWS SSM, HashiCorp Vault, GitHub Secrets) instead of `.env` files.

---

## Additional Resources

- [Circle Programmable Wallets Docs](https://developers.circle.com/wallets)
- [MSCA Account Types](https://developers.circle.com/wallets/account-types#modular-smart-contract-accounts-msca)
- [Circle API Reference](https://developers.circle.com/reference)
- [Postman Collection — Developer-Controlled Wallets](https://developers.circle.com/wallets/docs/postman-collection)
- [ERC-4337 Specification](https://eips.ethereum.org/EIPS/eip-4337)
- [ERC-6900 Specification](https://eips.ethereum.org/EIPS/eip-6900)
- [Sepolia USDC Faucet](https://faucet.circle.com)
- [Sepolia Etherscan](https://sepolia.etherscan.io)
