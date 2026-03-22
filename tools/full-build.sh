#!/usr/bin/env bash
# full-build.sh — Complete build pipeline: compile, Magisk, sign
#
# Usage:
#   KEYS_DIR=/path/to/keys ./tools/full-build.sh
#
# Environment variables:
#   KEYS_DIR         (required) Path to signing keys (see generate-keys.sh)
#   MAGISK_VERSION   (optional) Magisk version tag, default: v28.1
#   DEVICE           (optional) Device codename, default: frankel
#   JOBS             (optional) Parallel jobs, default: $(nproc)
#   SKIP_SYNC        (optional) Set to 1 to skip repo sync
#   SKIP_MAGISK      (optional) Set to 1 to skip Magisk integration
#   DIST_DIR         (optional) Distribution output dir, default: out/dist
#
# Build order:
#   1. repo sync (unless SKIP_SYNC=1)
#   2. source build/envsetup.sh && lunch
#   3. m dist (full build + dist packages)
#   4. Compile Magisk & patch boot image (unless SKIP_MAGISK=1)
#   5. sign_target_files_apks with custom AVB + release keys
#   6. ota_from_target_files → signed OTA
#   7. Verification

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(dirname "$SCRIPT_DIR")"

KEYS_DIR="${KEYS_DIR:?Set KEYS_DIR to signing keys path (see tools/generate-keys.sh)}"
DEVICE="${DEVICE:-frankel}"
TARGET="${DEVICE}-userdebug"
JOBS="${JOBS:-$(nproc)}"
DIST_DIR="${DIST_DIR:-out/dist}"
MAGISK_VERSION="${MAGISK_VERSION:-v28.1}"
SKIP_SYNC="${SKIP_SYNC:-0}"
SKIP_MAGISK="${SKIP_MAGISK:-0}"

BUILD_START=$(date +%s)

echo "============================================"
echo "  GrapheneOS Mod — Full Build Pipeline"
echo "============================================"
echo "  Device      : $DEVICE"
echo "  Target      : $TARGET"
echo "  Jobs        : $JOBS"
echo "  Keys        : $KEYS_DIR"
echo "  Magisk      : $MAGISK_VERSION (skip=$SKIP_MAGISK)"
echo "  Sync        : skip=$SKIP_SYNC"
echo "  Dist dir    : $DIST_DIR"
echo "============================================"
echo ""

# Step 1: Repo sync
if [ "$SKIP_SYNC" != "1" ]; then
    echo "==> Step 1/7: repo sync"
    repo sync -c -j"$JOBS" --force-sync --no-clone-bundle --no-tags
    echo "    Sync complete"
else
    echo "==> Step 1/7: repo sync [SKIPPED]"
fi

# Step 2: Setup build environment
echo "==> Step 2/7: Setting up build environment"
source build/envsetup.sh
lunch "$TARGET"
echo "    Target: $TARGET"

# Step 3: Full build
echo "==> Step 3/7: Building (m dist -j$JOBS)"
m dist DIST_DIR="$DIST_DIR" -j"$JOBS"
echo "    Build complete"

# Step 4: Magisk integration
if [ "$SKIP_MAGISK" != "1" ]; then
    echo "==> Step 4/7: Magisk integration"
    MAGISK_VERSION="$MAGISK_VERSION" "$SCRIPT_DIR/build-magisk.sh" \
        "out/target/product/$DEVICE/boot.img"
    echo "    Magisk patched into boot image"

    # Rebuild dist after patching boot image
    echo "    Rebuilding dist with patched boot..."
    m dist DIST_DIR="$DIST_DIR" -j"$JOBS"
else
    echo "==> Step 4/7: Magisk integration [SKIPPED]"
fi

# Step 5 + 6: Sign build (handles signing + OTA generation)
echo "==> Step 5-6/7: Signing build"
KEYS_DIR="$KEYS_DIR" "$SCRIPT_DIR/sign-build.sh" "$DIST_DIR"

# Step 7: Verification summary
BUILD_END=$(date +%s)
BUILD_DURATION=$(( BUILD_END - BUILD_START ))
BUILD_MINUTES=$(( BUILD_DURATION / 60 ))

echo ""
echo "============================================"
echo "  Build Complete"
echo "============================================"
echo "  Duration : ${BUILD_MINUTES} minutes"
echo "  Device   : $DEVICE"
echo "  Magisk   : $MAGISK_VERSION"
echo ""
echo "  Outputs:"
echo "    Signed target files : $DIST_DIR/signed-target_files.zip"
echo "    Signed OTA          : $DIST_DIR/signed-ota.zip"
echo ""
echo "  Flash:"
echo "    adb sideload $DIST_DIR/signed-ota.zip"
echo "============================================"
