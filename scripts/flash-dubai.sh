#!/usr/bin/env bash
# flash-dubai.sh — Flash custom ROM to Motorola Edge 30 (dubai)
#
# Usage:
#   ./scripts/flash-dubai.sh [options]
#
# Options:
#   --full          Flash all partitions (default)
#   --boot-only     Flash only boot image (kernel changes)
#   --ota <file>    Sideload OTA package instead of fastboot
#   --wipe          Wipe userdata (factory reset)
#   --skip-unlock   Skip bootloader unlock check
#   --images <dir>  Path to built images (default: out/target/product/dubai)
#
# Prerequisites:
#   - ADB and fastboot in PATH
#   - Device connected via USB with USB debugging enabled
#   - Bootloader unlocked (or use --skip-unlock for already-unlocked devices)

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(dirname "$SCRIPT_DIR")"

# Defaults
MODE="full"
WIPE=false
SKIP_UNLOCK=false
IMAGES_DIR=""
OTA_FILE=""
DEVICE_SERIAL=""

usage() {
    echo "Usage: $0 [--full|--boot-only|--ota <file>] [--wipe] [--skip-unlock] [--images <dir>]"
    exit 1
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --full)       MODE="full"; shift ;;
        --boot-only)  MODE="boot"; shift ;;
        --ota)        MODE="ota"; OTA_FILE="$2"; shift 2 ;;
        --wipe)       WIPE=true; shift ;;
        --skip-unlock) SKIP_UNLOCK=true; shift ;;
        --images)     IMAGES_DIR="$2"; shift 2 ;;
        -s)           DEVICE_SERIAL="$2"; shift 2 ;;
        *)            usage ;;
    esac
done

# Resolve images directory
if [ -z "$IMAGES_DIR" ]; then
    IMAGES_DIR="${REPO_ROOT}/out/target/product/dubai"
fi

FASTBOOT_ARGS=""
if [ -n "$DEVICE_SERIAL" ]; then
    FASTBOOT_ARGS="-s $DEVICE_SERIAL"
fi

ADB_ARGS=""
if [ -n "$DEVICE_SERIAL" ]; then
    ADB_ARGS="-s $DEVICE_SERIAL"
fi

# Wait for device
echo "==> Waiting for device..."
SERIAL="${DEVICE_SERIAL:-$(adb $ADB_ARGS devices | awk 'NR==2{print $1}')}"
if [ -z "$SERIAL" ]; then
    echo "ERROR: No device found. Connect device and enable USB debugging."
    exit 1
fi
echo "  Device: $SERIAL"

# Reboot to bootloader
echo "==> Rebooting to bootloader..."
adb $ADB_ARGS reboot bootloader
sleep 5
fastboot $FASTBOOT_ARGS wait-for-device

# Check bootloader unlock status
if [ "$SKIP_UNLOCK" = false ]; then
    UNLOCK_STATUS=$(fastboot $FASTBOOT_ARGS getvar unlocked 2>&1 | grep -i "unlocked" | head -1 || true)
    if echo "$UNLOCK_STATUS" | grep -qi "no"; then
        echo ""
        echo "WARNING: Bootloader is LOCKED."
        echo "  Unlocking will WIPE ALL DATA on the device."
        echo "  Enable OEM unlocking in Settings → Developer options first."
        echo ""
        read -p "Unlock bootloader? (yes/no): " CONFIRM
        if [ "$CONFIRM" = "yes" ]; then
            fastboot $FASTBOOT_ARGS oem unlock
            echo "Bootloader unlocked. Device will reboot and wipe."
            echo "Re-run this script after device setup."
            exit 0
        else
            echo "Aborted. Bootloader must be unlocked to flash custom images."
            exit 1
        fi
    fi
fi

echo "==> Bootloader unlocked, proceeding with flash..."

case "$MODE" in
    full)
        echo ""
        echo "==> Full flash: all partitions"
        for img in boot vendor_boot dtbo vbmeta vbmeta_system; do
            FILE="$IMAGES_DIR/${img}.img"
            if [ -f "$FILE" ]; then
                echo "  [flash] $img"
                fastboot $FASTBOOT_ARGS flash "${img}" "$FILE"
            else
                echo "  [skip]  $img — not found at $FILE"
            fi
        done

        # Flash super image if exists, otherwise flash dynamic partitions individually
        if [ -f "$IMAGES_DIR/super.img" ]; then
            echo "  [flash] super (dynamic partitions)"
            fastboot $FASTBOOT_ARGS flash super "$IMAGES_DIR/super.img"
        else
            echo "  [flash] dynamic partitions individually"
            fastboot $FASTBOOT_ARGS reboot fastboot
            sleep 3
            for part in system vendor product system_ext odm; do
                FILE="$IMAGES_DIR/${part}.img"
                if [ -f "$FILE" ]; then
                    echo "  [flash] $part"
                    fastboot $FASTBOOT_ARGS flash "${part}" "$FILE"
                fi
            done
        fi

        if [ "$WIPE" = true ]; then
            echo "  [wipe]  userdata"
            fastboot $FASTBOOT_ARGS -w
        fi
        ;;

    boot)
        echo ""
        echo "==> Boot-only flash (kernel changes)"
        FILE="$IMAGES_DIR/boot.img"
        if [ ! -f "$FILE" ]; then
            echo "ERROR: boot.img not found at $FILE"
            exit 1
        fi
        echo "  [flash] boot"
        fastboot $FASTBOOT_ARGS flash boot "$FILE"

        # Also flash vendor_boot if available (it may contain kernel modules)
        if [ -f "$IMAGES_DIR/vendor_boot.img" ]; then
            echo "  [flash] vendor_boot"
            fastboot $FASTBOOT_ARGS flash vendor_boot "$IMAGES_DIR/vendor_boot.img"
        fi
        ;;

    ota)
        echo ""
        echo "==> OTA sideload: $OTA_FILE"
        if [ ! -f "$OTA_FILE" ]; then
            echo "ERROR: OTA file not found: $OTA_FILE"
            exit 1
        fi
        # Reboot to recovery instead of bootloader
        fastboot $FASTBOOT_ARGS reboot recovery
        echo "  Waiting for recovery..."
        sleep 10
        echo "  Select 'Apply update from ADB' on device, then press Enter."
        read -p "  Press Enter when ready..."
        adb $ADB_ARGS wait-for-sideload
        echo "  [sideload] OTA package"
        adb $ADB_ARGS sideload "$OTA_FILE"
        echo ""
        echo "==> OTA applied. Device will reboot automatically."
        exit 0
        ;;
esac

echo ""
echo "==> Rebooting device..."
fastboot $FASTBOOT_ARGS reboot

echo ""
echo "==> Flash complete!"
echo "  Wait for device to boot (first boot may take 5-10 minutes)."
echo "  Run: adb logcat -b all | tee logcat-$(date +%Y%m%d).txt"
