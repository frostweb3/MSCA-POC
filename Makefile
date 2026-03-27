.PHONY: setup gen-secret public-key wallet-set wallet balance transfer check-tx transfer-ownership verify-ownership

PYTHON = .venv/bin/python3

setup:
	python3 -m venv .venv
	.venv/bin/pip install -r requirements.txt -q

gen-secret:
	@echo "Generating 32-byte entity secret..."
	@openssl rand -hex 32

public-key:
	@bash scripts/01_get_public_key.sh

wallet-set:
	@bash scripts/02_create_wallet_set.sh

wallet:
	@bash scripts/03_create_msca_wallet.sh

balance:
	@bash scripts/04_check_balance.sh

transfer:
	@bash scripts/05_transfer_usdc.sh $(AMOUNT)

check-tx:
	@bash scripts/06_check_transaction.sh $(TX_ID)

transfer-ownership:
	@bash scripts/07_transfer_ownership.sh

verify-ownership:
	@bash scripts/08_verify_ownership_revoked.sh

ciphertext:
	@$(PYTHON) scripts/gen_ciphertext.py
