#!/usr/bin/env bash
# sign-build.sh — Sign the AOSP build with custom AVB + release keys
#
# Usage:
#   KEYS_DIR=/path/to/keys ./tools/sign-build.sh [dist-dir]
#
# Prerequisites:
#   - Full AOSP build completed (m dist)
#   - Keys generated via generate-keys.sh
#   - Run inside the AOSP source tree (or Docker container at /src)
#
# Outputs:
#   - signed-target_files.zip   (signed target files archive)
#   - signed-ota.zip            (signed OTA update package)
#
# The signing process:
#   1. sign_target_files_apks — re-signs all APKs + partitions with custom keys
#   2. ota_from_target_files   — generates OTA from signed target files
#   3. AVB signing              — embeds custom vbmeta chain

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

KEYS_DIR="${KEYS_DIR:?Set KEYS_DIR to the path containing signing keys (see generate-keys.sh)}"
DIST_DIR="${1:-out/dist}"
DEVICE="frankel"

# Validate keys exist
for key in releasekey platform shared media networkstack; do
    if [ ! -f "$KEYS_DIR/$key.pk8" ] || [ ! -f "$KEYS_DIR/$key.x509.pem" ]; then
        echo "ERROR: Missing key file: $KEYS_DIR/$key.pk8 or $KEYS_DIR/$key.x509.pem"
        echo "       Run: ./tools/generate-keys.sh $KEYS_DIR"
        exit 1
    fi
done

if [ ! -f "$KEYS_DIR/avb.pem" ]; then
    echo "ERROR: Missing AVB key: $KEYS_DIR/avb.pem"
    exit 1
fi

# Find the target files zip
TARGET_FILES=$(find "$DIST_DIR" -name "*-target_files-*.zip" -type f | head -1)
if [ -z "$TARGET_FILES" ]; then
    echo "ERROR: No target_files zip found in $DIST_DIR"
    echo "       Run: m dist DIST_DIR=$DIST_DIR -j\$(nproc)"
    exit 1
fi

echo "==> Signing target files: $TARGET_FILES"
echo "    Keys: $KEYS_DIR"

# Step 1: Sign target files with custom keys
SIGNED_TARGET="$DIST_DIR/signed-target_files.zip"
echo "==> Step 1/3: sign_target_files_apks"
build/tools/releasetools/sign_target_files_apks \
    -o \
    -d "$KEYS_DIR" \
    --avb_vbmeta_key "$KEYS_DIR/avb.pem" \
    --avb_vbmeta_algorithm SHA256_RSA4096 \
    --avb_boot_key "$KEYS_DIR/avb.pem" \
    --avb_boot_algorithm SHA256_RSA4096 \
    --avb_system_key "$KEYS_DIR/avb.pem" \
    --avb_system_algorithm SHA256_RSA4096 \
    --avb_vendor_key "$KEYS_DIR/avb.pem" \
    --avb_vendor_algorithm SHA256_RSA4096 \
    "$TARGET_FILES" \
    "$SIGNED_TARGET"

echo "==> Step 1 complete: $SIGNED_TARGET"

# Step 2: Generate signed OTA
SIGNED_OTA="$DIST_DIR/signed-ota.zip"
echo "==> Step 2/3: ota_from_target_files"
build/tools/releasetools/ota_from_target_files \
    -k "$KEYS_DIR/releasekey" \
    "$SIGNED_TARGET" \
    "$SIGNED_OTA"

echo "==> Step 2 complete: $SIGNED_OTA"

# Step 3: Verify signatures
echo "==> Step 3/3: Verification"
if command -v avbtool &>/dev/null; then
    echo "    Checking vbmeta signature..."
    # Extract and verify vbmeta from signed target files
    TMPDIR=$(mktemp -d)
    unzip -q "$SIGNED_TARGET" IMAGES/vbmeta.img -d "$TMPDIR" 2>/dev/null || true
    if [ -f "$TMPDIR/IMAGES/vbmeta.img" ]; then
        avbtool verify_image --image "$TMPDIR/IMAGES/vbmeta.img" && echo "    vbmeta: VERIFIED" || echo "    vbmeta: VERIFY FAILED"
    fi
    rm -rf "$TMPDIR"
fi

echo ""
echo "==> Signing complete"
echo "    Signed target files : $SIGNED_TARGET"
echo "    Signed OTA          : $SIGNED_OTA"
echo ""
echo "    Flash OTA: adb sideload $SIGNED_OTA"
echo "    Or extract images:  unzip $SIGNED_TARGET IMAGES/\\*"
