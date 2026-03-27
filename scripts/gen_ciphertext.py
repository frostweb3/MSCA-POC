#!/usr/bin/env python3
"""
Generate Entity Secret Ciphertext for Circle API requests.

Usage:
    .venv/bin/python3 scripts/gen_ciphertext.py

Reads ENTITY_SECRET and ENTITY_PUBLIC_KEY from .env.
Prints a fresh ciphertext — required for every API call that uses entitySecretCiphertext.
"""

import base64
import sys
from pathlib import Path

from Crypto.Cipher import PKCS1_OAEP
from Crypto.Hash import SHA256
from Crypto.PublicKey import RSA
from dotenv import load_dotenv
import os

load_dotenv(Path(__file__).parent.parent / ".env")

ENTITY_SECRET = os.getenv("ENTITY_SECRET", "")
PUBLIC_KEY = os.getenv("ENTITY_PUBLIC_KEY", "").replace("\\n", "\n")

if not ENTITY_SECRET:
    print("ERROR: ENTITY_SECRET not set in .env", file=sys.stderr)
    sys.exit(1)

if not PUBLIC_KEY:
    print("ERROR: ENTITY_PUBLIC_KEY not set in .env", file=sys.stderr)
    sys.exit(1)

entity_secret = bytes.fromhex(ENTITY_SECRET)
if len(entity_secret) != 32:
    print("ERROR: ENTITY_SECRET must be 32 bytes (64 hex chars)", file=sys.stderr)
    sys.exit(1)

public_key = RSA.import_key(PUBLIC_KEY)
cipher = PKCS1_OAEP.new(key=public_key, hashAlgo=SHA256)
encrypted = cipher.encrypt(entity_secret)
ciphertext = base64.b64encode(encrypted).decode()

print(ciphertext)
