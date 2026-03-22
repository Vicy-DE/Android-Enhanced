#!/usr/bin/env bash
# generate-keys.sh — Generate Android signing key set (AVB + release keys)
#
# Usage:
#   ./tools/generate-keys.sh <output-dir>
#
# Generates all keys needed for a signed GrapheneOS build:
#   - Release keys (releasekey, platform, shared, media, networkstack, sdk_sandbox, bluetooth)
#   - AVB key (avb.pem / avb_pkmd.bin)
#
# SECURITY: Store the output directory on an encrypted volume.
#           Never commit keys to the source tree.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(dirname "$SCRIPT_DIR")"

KEYS_DIR="${1:?Usage: generate-keys.sh <output-dir>}"
mkdir -p "$KEYS_DIR"

# Subject for the signing certificates
SUBJECT='/C=US/ST=State/L=City/O=GrapheneOS-Mod/OU=Android/CN=Android'

echo "==> Generating Android release keys in $KEYS_DIR"

# Release keys used by sign_target_files_apks
RELEASE_KEYS=(releasekey platform shared media networkstack sdk_sandbox bluetooth)

for key in "${RELEASE_KEYS[@]}"; do
    if [ -f "$KEYS_DIR/$key.pk8" ]; then
        echo "  [skip] $key already exists"
        continue
    fi
    echo "  [gen]  $key"
    # AOSP's make_key generates .pk8 (private) and .x509.pem (certificate)
    # It prompts for a password — use empty password for automated builds
    # For production, use a password-protected key and supply it at sign time
    openssl genrsa 4096 2>/dev/null | openssl pkcs8 -topk8 -nocrypt -out "$KEYS_DIR/$key.pk8"
    openssl req -new -x509 -sha256 -key "$KEYS_DIR/$key.pk8" \
        -out "$KEYS_DIR/$key.x509.pem" \
        -days 10000 -subj "$SUBJECT" 2>/dev/null
done

# AVB (Android Verified Boot) key
if [ ! -f "$KEYS_DIR/avb.pem" ]; then
    echo "  [gen]  avb (Android Verified Boot)"
    openssl genrsa -out "$KEYS_DIR/avb.pem" 4096 2>/dev/null

    # Extract the public key in the format expected by avbtool
    # This requires avbtool from the AOSP tree — skip if not available
    if command -v avbtool &>/dev/null; then
        avbtool extract_public_key --key "$KEYS_DIR/avb.pem" \
            --output "$KEYS_DIR/avb_pkmd.bin"
        echo "  [gen]  avb_pkmd.bin (public key metadata)"
    else
        echo "  [info] avbtool not found — run extract_public_key inside AOSP tree:"
        echo "         avbtool extract_public_key --key $KEYS_DIR/avb.pem --output $KEYS_DIR/avb_pkmd.bin"
    fi
else
    echo "  [skip] avb already exists"
fi

echo ""
echo "==> Keys generated in: $KEYS_DIR"
echo ""
echo "Files:"
ls -la "$KEYS_DIR/"
echo ""
echo "IMPORTANT: Store these keys securely. Never commit to source control."
echo "           Set KEYS_DIR=$KEYS_DIR when running sign-build.sh"
