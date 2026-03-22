#!/usr/bin/env bash
# build-magisk.sh — Compile Magisk from source and embed into boot image
#
# Usage:
#   MAGISK_VERSION=v28.1 ./tools/build-magisk.sh [boot-image]
#
# This script:
#   1. Clones/updates Magisk source at the pinned version
#   2. Compiles magiskinit, magiskboot, magiskpolicy, su from source
#   3. Patches the boot image ramdisk to include Magisk
#
# Must be run inside the AOSP source tree after a successful build.
# The boot image is at out/target/product/frankel/boot.img by default.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(dirname "$SCRIPT_DIR")"

MAGISK_VERSION="${MAGISK_VERSION:-v28.1}"
MAGISK_REPO="https://github.com/topjohnwu/Magisk.git"
MAGISK_DIR="${MAGISK_DIR:-$REPO_ROOT/external/magisk}"
DEVICE="frankel"
BOOT_IMG="${1:-out/target/product/$DEVICE/boot.img}"

echo "==> Magisk Build & Integration"
echo "    Version : $MAGISK_VERSION"
echo "    Source  : $MAGISK_DIR"
echo "    Boot img: $BOOT_IMG"

# Step 1: Clone or update Magisk source
if [ -d "$MAGISK_DIR/.git" ]; then
    echo "==> Step 1/4: Updating Magisk source..."
    cd "$MAGISK_DIR"
    git fetch origin
    git checkout "$MAGISK_VERSION"
    git submodule update --init --recursive
    cd "$REPO_ROOT"
else
    echo "==> Step 1/4: Cloning Magisk source at $MAGISK_VERSION..."
    git clone --recurse-submodules --branch "$MAGISK_VERSION" \
        "$MAGISK_REPO" "$MAGISK_DIR"
fi

# Step 2: Build Magisk native binaries from source
echo "==> Step 2/4: Compiling Magisk native binaries..."
cd "$MAGISK_DIR"

# Magisk uses its own build system (Python + ndk-build / Gradle)
# Build the native components: magiskinit, magiskboot, magiskpolicy, su
if [ -f "build.py" ]; then
    # Modern Magisk build system
    python3 build.py -r native
    echo "    Native binaries compiled"
elif [ -f "gradlew" ]; then
    ./gradlew :native:build
    echo "    Native binaries compiled via Gradle"
else
    echo "ERROR: Unrecognized Magisk build system in $MAGISK_DIR"
    exit 1
fi

cd "$REPO_ROOT"

# Step 3: Locate compiled binaries
echo "==> Step 3/4: Locating compiled binaries..."
MAGISK_NATIVE_OUT="$MAGISK_DIR/native/out"
MAGISK_BIN=""

# Find the architecture-specific output
for arch_dir in "$MAGISK_NATIVE_OUT"/arm64-v8a "$MAGISK_NATIVE_OUT"/aarch64 "$MAGISK_DIR/out/arm64-v8a"; do
    if [ -d "$arch_dir" ]; then
        MAGISK_BIN="$arch_dir"
        break
    fi
done

if [ -z "$MAGISK_BIN" ]; then
    echo "ERROR: Cannot find compiled Magisk binaries"
    echo "       Expected at: $MAGISK_NATIVE_OUT/arm64-v8a"
    exit 1
fi

echo "    Binaries: $MAGISK_BIN"
for bin in magiskinit magiskboot magiskpolicy busybox; do
    if [ -f "$MAGISK_BIN/$bin" ]; then
        echo "    [OK] $bin"
    else
        echo "    [!!] $bin not found"
    fi
done

# Step 4: Patch boot image
echo "==> Step 4/4: Patching boot image with Magisk..."
if [ ! -f "$BOOT_IMG" ]; then
    echo "ERROR: Boot image not found: $BOOT_IMG"
    echo "       Build the OS first: m -j\$(nproc)"
    exit 1
fi

# Use magiskboot to unpack, patch, and repack
WORK_DIR=$(mktemp -d)
cp "$BOOT_IMG" "$WORK_DIR/boot.img"

cd "$WORK_DIR"

# Unpack boot image
"$MAGISK_BIN/magiskboot" unpack boot.img

# Patch ramdisk with magiskinit
# magiskinit replaces /init in the ramdisk
if [ -f ramdisk.cpio ]; then
    cp "$MAGISK_BIN/magiskinit" .
    "$MAGISK_BIN/magiskboot" cpio ramdisk.cpio \
        "add 0750 init magiskinit" \
        "mkdir 0750 overlay.d" \
        "mkdir 0750 overlay.d/sbin"

    # Add su binary and magiskpolicy to overlay
    if [ -f "$MAGISK_BIN/magiskpolicy" ]; then
        "$MAGISK_BIN/magiskboot" cpio ramdisk.cpio \
            "add 0755 overlay.d/sbin/magiskpolicy $MAGISK_BIN/magiskpolicy"
    fi
fi

# Repack boot image
"$MAGISK_BIN/magiskboot" repack boot.img patched-boot.img

cd "$REPO_ROOT"

# Replace original boot image with patched version
cp "$WORK_DIR/patched-boot.img" "$BOOT_IMG"
rm -rf "$WORK_DIR"

echo ""
echo "==> Magisk integration complete"
echo "    Patched boot image: $BOOT_IMG"
echo "    Magisk version: $MAGISK_VERSION"
echo ""
echo "    Next: Run ./tools/sign-build.sh to sign the build with AVB keys"
