#!/usr/bin/env bash
# build-dubai.sh — Build the custom ROM for Motorola Edge 30 (dubai)
#
# Usage:
#   ./scripts/build-dubai.sh [options]
#
# Options:
#   --clean        Clean build (rm -r out)
#   --module <m>   Build only a specific module (e.g., SystemUI, Settings, Updater)
#   --variant <v>  Build variant: userdebug (default), user, eng
#   --sign         Sign the build after completion (requires KEYS_DIR)
#   --magisk       Embed Magisk into boot image
#   --jobs <n>     Number of parallel jobs (default: nproc)
#   --skip-sync    Skip repo sync step
#
# Environment:
#   KEYS_DIR       Path to signing keys (required for --sign)
#   MAGISK_VERSION Magisk version tag (default: v28.1)
#   SRC_DIR        Source tree path (default: ~/grapheneos)

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(dirname "$SCRIPT_DIR")"

# Defaults
CLEAN=false
MODULE=""
VARIANT="userdebug"
SIGN=false
MAGISK=false
JOBS=$(nproc)
SKIP_SYNC=false
SRC_DIR="${SRC_DIR:-$HOME/grapheneos}"

usage() {
    echo "Usage: $0 [--clean] [--module <m>] [--variant <v>] [--sign] [--magisk] [--jobs <n>] [--skip-sync]"
    exit 1
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --clean)     CLEAN=true; shift ;;
        --module)    MODULE="$2"; shift 2 ;;
        --variant)   VARIANT="$2"; shift 2 ;;
        --sign)      SIGN=true; shift ;;
        --magisk)    MAGISK=true; shift ;;
        --jobs)      JOBS="$2"; shift 2 ;;
        --skip-sync) SKIP_SYNC=true; shift ;;
        *)           usage ;;
    esac
done

echo "======================================"
echo " Build: Motorola Edge 30 (dubai)"
echo " Variant: $VARIANT"
echo " Jobs: $JOBS"
echo " Source: $SRC_DIR"
echo "======================================"
echo ""

cd "$SRC_DIR"

# Step 1: Sync (optional)
if [ "$SKIP_SYNC" = false ]; then
    echo "==> Step 1/7: Repo sync"
    repo sync -c -j4 --force-sync --no-clone-bundle --no-tags
else
    echo "==> Step 1/7: Sync skipped"
fi

# Step 2: Clean (optional)
if [ "$CLEAN" = true ]; then
    echo "==> Step 2/7: Clean build"
    rm -rf out
else
    echo "==> Step 2/7: Incremental build (use --clean for full rebuild)"
fi

# Step 3: Setup environment
echo "==> Step 3/7: Setup build environment"
source build/envsetup.sh

# Step 4: Select target
echo "==> Step 4/7: lunch dubai-$VARIANT"
lunch "dubai-cur-$VARIANT" 2>/dev/null || lunch "dubai-$VARIANT"

# Step 5: Build
START=$(date +%s)
if [ -n "$MODULE" ]; then
    echo "==> Step 5/7: Building module: $MODULE"
    m "$MODULE" -j"$JOBS"
else
    echo "==> Step 5/7: Full build"
    m target-files-package -j"$JOBS"
fi
END=$(date +%s)
ELAPSED=$(( END - START ))
echo "  Build completed in $(( ELAPSED / 60 ))m $(( ELAPSED % 60 ))s"

# Step 6: Magisk (optional)
if [ "$MAGISK" = true ] && [ -z "$MODULE" ]; then
    echo "==> Step 6/7: Embedding Magisk into boot image"
    MAGISK_VERSION="${MAGISK_VERSION:-v28.1}" "$REPO_ROOT/tools/build-magisk.sh" \
        "out/target/product/dubai/boot.img"
else
    echo "==> Step 6/7: Magisk skipped"
fi

# Step 7: Sign (optional)
if [ "$SIGN" = true ] && [ -z "$MODULE" ]; then
    echo "==> Step 7/7: Signing build"
    if [ -z "${KEYS_DIR:-}" ]; then
        echo "ERROR: KEYS_DIR not set. Run: export KEYS_DIR=~/keys/dubai"
        exit 1
    fi
    KEYS_DIR="$KEYS_DIR" "$REPO_ROOT/tools/sign-build.sh" out/dist
else
    echo "==> Step 7/7: Signing skipped (use --sign with KEYS_DIR)"
fi

echo ""
echo "======================================"
echo " Build complete!"
echo " Output: $SRC_DIR/out/target/product/dubai/"
if [ "$SIGN" = true ]; then
    echo " Signed OTA: $SRC_DIR/out/dist/signed-ota.zip"
fi
echo "======================================"
