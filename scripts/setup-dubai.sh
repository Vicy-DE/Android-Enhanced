#!/usr/bin/env bash
# setup-dubai.sh — Set up the Motorola Edge 30 (dubai) device tree for building
#
# Usage:
#   ./scripts/setup-dubai.sh <source-tree>
#
# This script:
#   1. Clones the LineageOS device tree, kernel, and common repos
#   2. Adapts the device tree for GrapheneOS/AOSP build system
#   3. Sets up vendor blob extraction
#   4. Creates the lunch target for dubai
#
# Prerequisites:
#   - AOSP/GrapheneOS source tree must be synced at <source-tree>
#   - git must be available

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(dirname "$SCRIPT_DIR")"

SRC="${1:?Usage: setup-dubai.sh <source-tree>}"

if [ ! -d "$SRC/build/make" ]; then
    echo "ERROR: $SRC does not appear to be a valid AOSP source tree."
    echo "       Expected to find $SRC/build/make/"
    exit 1
fi

LINEAGE_BRANCH="lineage-23.2"

echo "==> Setting up Motorola Edge 30 (dubai) device tree"
echo "    Source tree: $SRC"
echo "    LineageOS branch: $LINEAGE_BRANCH"
echo ""

# --- 1. Clone device tree ---
DEVICE_DIR="$SRC/device/motorola/dubai"
if [ -d "$DEVICE_DIR" ]; then
    echo "  [skip] Device tree already exists at $DEVICE_DIR"
else
    echo "  [clone] device/motorola/dubai"
    git clone --depth 1 -b "$LINEAGE_BRANCH" \
        https://github.com/LineageOS/android_device_motorola_dubai.git \
        "$DEVICE_DIR"
fi

# --- 2. Clone common device tree ---
COMMON_DIR="$SRC/device/motorola/sm7325-common"
if [ -d "$COMMON_DIR" ]; then
    echo "  [skip] Common device tree already exists at $COMMON_DIR"
else
    echo "  [clone] device/motorola/sm7325-common"
    git clone --depth 1 -b "$LINEAGE_BRANCH" \
        https://github.com/LineageOS/android_device_motorola_sm7325-common.git \
        "$COMMON_DIR"
fi

# --- 3. Clone kernel source ---
KERNEL_DIR="$SRC/kernel/motorola/sm7325"
if [ -d "$KERNEL_DIR" ]; then
    echo "  [skip] Kernel source already exists at $KERNEL_DIR"
else
    echo "  [clone] kernel/motorola/sm7325"
    git clone --depth 1 -b "$LINEAGE_BRANCH" \
        https://github.com/LineageOS/android_kernel_motorola_sm7325.git \
        "$KERNEL_DIR"
fi

# --- 4. Clone hardware/motorola ---
HW_DIR="$SRC/hardware/motorola"
if [ -d "$HW_DIR" ]; then
    echo "  [skip] hardware/motorola already exists"
else
    echo "  [clone] hardware/motorola"
    git clone --depth 1 -b "$LINEAGE_BRANCH" \
        https://github.com/LineageOS/android_hardware_motorola.git \
        "$HW_DIR" 2>/dev/null || echo "  [warn] hardware/motorola repo not found — may not be needed"
fi

# --- 5. Set up vendor blobs directory ---
VENDOR_DIR="$SRC/vendor/motorola/dubai"
if [ -d "$VENDOR_DIR" ]; then
    echo "  [skip] Vendor directory already exists at $VENDOR_DIR"
else
    echo "  [info] Vendor blobs not present."
    echo "         To extract from a LineageOS build or device:"
    echo "         cd $DEVICE_DIR && ./extract-files.sh"
    echo "         Or extract from a LineageOS installable ZIP:"
    echo "         See https://wiki.lineageos.org/extracting_blobs_from_zips.html"
    mkdir -p "$VENDOR_DIR"
fi

# --- 6. Adapt device tree for AOSP/GrapheneOS (remove LineageOS-specific deps) ---
echo ""
echo "  [patch] Adapting device tree for AOSP build system..."

# Remove lineage SDK dependencies if present
if [ -f "$DEVICE_DIR/AndroidProducts.mk" ]; then
    # Check for lineage_ prefix in product makefiles
    if grep -q "lineage_dubai" "$DEVICE_DIR/AndroidProducts.mk" 2>/dev/null; then
        echo "    - Adapting AndroidProducts.mk (lineage_dubai → dubai)"
        sed -i 's/lineage_dubai/dubai/g' "$DEVICE_DIR/AndroidProducts.mk"
    fi
fi

# Create our own product makefile if lineage_dubai.mk exists
if [ -f "$DEVICE_DIR/lineage_dubai.mk" ] && [ ! -f "$DEVICE_DIR/dubai.mk" ]; then
    echo "    - Creating dubai.mk from lineage_dubai.mk"
    cp "$DEVICE_DIR/lineage_dubai.mk" "$DEVICE_DIR/dubai.mk"
    # Remove LineageOS-specific inherits
    sed -i '/vendor\/lineage/d' "$DEVICE_DIR/dubai.mk"
    sed -i '/lineage_dubai/d' "$DEVICE_DIR/dubai.mk"
    # Replace with AOSP equivalents
    if ! grep -q 'full_base_telephony' "$DEVICE_DIR/dubai.mk"; then
        sed -i '1i $(call inherit-product, $(SRC_TARGET_DIR)/product/full_base_telephony.mk)' "$DEVICE_DIR/dubai.mk"
    fi
fi

echo ""
echo "==> Setup complete!"
echo ""
echo "Next steps:"
echo "  1. Extract vendor blobs (if not already done):"
echo "     cd $DEVICE_DIR && ./extract-files.sh"
echo ""
echo "  2. Build:"
echo "     cd $SRC"
echo "     source build/envsetup.sh"
echo "     lunch dubai-userdebug"
echo "     m -j\$(nproc)"
echo ""
echo "  3. Flash:"
echo "     ./scripts/flash-dubai.sh --images $SRC/out/target/product/dubai"
