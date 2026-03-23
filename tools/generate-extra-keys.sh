#!/usr/bin/env bash
# generate-extra-keys.sh — Generate additional signing keys for GrapheneOS builds
#
# Usage:
#   ./tools/generate-extra-keys.sh <keys-dir>
#
# Generates keys recommended by GrapheneOS official build docs but not in the
# base set: gmscompat_lib, nfc, and an SSH ed25519 signing key for factory images.

set -euo pipefail

KEYS_DIR="${1:?Usage: generate-extra-keys.sh <keys-dir>}"

if [ ! -d "$KEYS_DIR" ]; then
    echo "Error: $KEYS_DIR does not exist. Run generate-keys.sh first."
    exit 1
fi

SUBJECT='/C=US/ST=State/L=City/O=GrapheneOS-Mod/OU=Android/CN=Android'

echo "==> Generating extra signing keys in $KEYS_DIR"

for key in gmscompat_lib nfc; do
    if [ -f "$KEYS_DIR/$key.pk8" ]; then
        echo "  [skip] $key already exists"
        continue
    fi
    echo "  [gen]  $key"
    openssl genrsa 4096 2>/dev/null | openssl pkcs8 -topk8 -nocrypt -out "$KEYS_DIR/$key.pk8"
    openssl req -new -x509 -sha256 -key "$KEYS_DIR/$key.pk8" \
        -out "$KEYS_DIR/$key.x509.pem" \
        -days 10000 -subj "$SUBJECT" 2>/dev/null
done

# SSH ed25519 key for signing factory images (GrapheneOS requirement)
if [ ! -f "$KEYS_DIR/id_ed25519" ]; then
    echo "  [gen]  id_ed25519 (factory image signing)"
    ssh-keygen -t ed25519 -f "$KEYS_DIR/id_ed25519" -N '' -q
else
    echo "  [skip] id_ed25519 already exists"
fi

echo ""
echo "==> Extra keys generated in: $KEYS_DIR"
ls -la "$KEYS_DIR/"
