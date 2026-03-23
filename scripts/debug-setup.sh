#!/usr/bin/env bash
# debug-setup.sh — Set up debugging environment for Motorola Edge 30 (dubai)
#
# Usage:
#   ./scripts/debug-setup.sh [-s <serial>]
#
# This script:
#   1. Verifies ADB connection and USB debugging
#   2. Enables developer options settings for debugging
#   3. Sets up port forwarding for remote debugging
#   4. Configures logcat filters for relevant tags
#   5. Verifies build type (userdebug/eng) for root access
#   6. Creates debugging convenience aliases

set -euo pipefail

DEVICE_SERIAL=""
ADB_ARGS=""

while [[ $# -gt 0 ]]; do
    case "$1" in
        -s) DEVICE_SERIAL="$2"; ADB_ARGS="-s $2"; shift 2 ;;
        *)  echo "Usage: $0 [-s <serial>]"; exit 1 ;;
    esac
done

echo "==> Debug Setup — Motorola Edge 30 (dubai)"
echo ""

# --- 1. Device connection ---
echo "--- Step 1: Device Connection ---"
echo "  Waiting for device..."
adb $ADB_ARGS wait-for-device

DEVICE=$(adb $ADB_ARGS shell getprop ro.product.device 2>/dev/null | tr -d '\r')
BUILD_TYPE=$(adb $ADB_ARGS shell getprop ro.build.type 2>/dev/null | tr -d '\r')
SERIAL=$(adb $ADB_ARGS shell getprop ro.serialno 2>/dev/null | tr -d '\r')

echo "  Device:     $DEVICE"
echo "  Build type: $BUILD_TYPE"
echo "  Serial:     $SERIAL"

if [ "$BUILD_TYPE" != "userdebug" ] && [ "$BUILD_TYPE" != "eng" ]; then
    echo ""
    echo "  WARNING: Device is running a '$BUILD_TYPE' build."
    echo "           Some debug features require userdebug or eng builds."
    echo "           Root access (adb root) will NOT work on user builds."
fi

# --- 2. Root access ---
echo ""
echo "--- Step 2: Root Access ---"
if [ "$BUILD_TYPE" = "userdebug" ] || [ "$BUILD_TYPE" = "eng" ]; then
    echo "  Restarting ADB as root..."
    adb $ADB_ARGS root 2>/dev/null || echo "  adb root not available (Magisk may handle root differently)"
    sleep 2
    ROOT_UID=$(adb $ADB_ARGS shell id -u 2>/dev/null | tr -d '\r')
    if [ "$ROOT_UID" = "0" ]; then
        echo "  ADB running as root (UID=0)"
    else
        echo "  ADB running as UID=$ROOT_UID (use 'su' for root shell)"
    fi
else
    echo "  Skipping root (user build)"
fi

# --- 3. Enable debugging settings ---
echo ""
echo "--- Step 3: Debug Settings ---"
echo "  Enabling stay-awake while charging..."
adb $ADB_ARGS shell settings put global stay_on_while_plugged_in 3 2>/dev/null || true

echo "  Setting log buffer size to 16MB..."
adb $ADB_ARGS shell setprop persist.logd.size 16777216 2>/dev/null || true

echo "  Enabling verbose logging for custom components..."
adb $ADB_ARGS shell setprop log.tag.Updater VERBOSE 2>/dev/null || true
adb $ADB_ARGS shell setprop log.tag.BuildServerClient VERBOSE 2>/dev/null || true
adb $ADB_ARGS shell setprop log.tag.RepoConfig VERBOSE 2>/dev/null || true
adb $ADB_ARGS shell setprop log.tag.SystemUI VERBOSE 2>/dev/null || true
adb $ADB_ARGS shell setprop log.tag.BatteryMeterView VERBOSE 2>/dev/null || true
adb $ADB_ARGS shell setprop log.tag.BootAnimation VERBOSE 2>/dev/null || true
adb $ADB_ARGS shell setprop log.tag.LockSettingsService VERBOSE 2>/dev/null || true

# --- 4. Useful logcat filter tags ---
echo ""
echo "--- Step 4: Logcat Tag Reference ---"
echo "  Custom mod tags:"
echo "    Updater, BuildServerClient, RepoConfig"
echo "    BatteryMeterView, BootAnimation, LockSettingsService"
echo ""
echo "  System tags:"
echo "    SystemUI, ActivityManager, WindowManager"
echo "    SurfaceFlinger, PackageManager, SELinux"
echo "    Fingerprint, BiometricService, Magisk"
echo ""
echo "  Quick commands:"
echo "    adb logcat -s Updater BuildServerClient RepoConfig"
echo "    adb logcat -s SystemUI BatteryMeterView BootAnimation"
echo "    adb logcat -s Magisk MagiskSU MagiskPolicy"
echo "    adb shell dmesg | grep -i denied  # SELinux denials"

# --- 5. Port forwarding ---
echo ""
echo "--- Step 5: Port Forwarding ---"
echo "  Setting up port forwarding for debugging..."
adb $ADB_ARGS forward tcp:5039 tcp:5039 2>/dev/null && echo "  Debugger: tcp:5039 → device:5039" || true

# --- 6. Device info dump ---
echo ""
echo "--- Step 6: Device Summary ---"
echo "  Build ID:     $(adb $ADB_ARGS shell getprop ro.build.display.id 2>/dev/null | tr -d '\r')"
echo "  Fingerprint:  $(adb $ADB_ARGS shell getprop ro.build.fingerprint 2>/dev/null | tr -d '\r')"
echo "  Kernel:       $(adb $ADB_ARGS shell uname -r 2>/dev/null | tr -d '\r')"
echo "  SELinux:      $(adb $ADB_ARGS shell getenforce 2>/dev/null | tr -d '\r')"
echo "  Verified Boot:$(adb $ADB_ARGS shell getprop ro.boot.verifiedbootstate 2>/dev/null | tr -d '\r')"
echo "  Security Patch:$(adb $ADB_ARGS shell getprop ro.build.version.security_patch 2>/dev/null | tr -d '\r')"
echo "  Free storage: $(adb $ADB_ARGS shell df -h /data 2>/dev/null | tail -1 | awk '{print $4}')"

echo ""
echo "==> Debug setup complete!"
echo ""
echo "Useful commands:"
echo "  adb shell                    # Interactive shell"
echo "  adb logcat -b all            # Full logcat"
echo "  adb shell dmesg              # Kernel log"
echo "  adb bugreport ./             # Full bugreport"
echo "  adb shell su                 # Root shell (via Magisk)"
echo "  adb install -r <apk>        # Install/update APK"
echo "  adb shell am start -n <pkg> # Start activity"
