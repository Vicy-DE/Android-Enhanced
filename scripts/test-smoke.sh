#!/usr/bin/env bash
# test-smoke.sh — Post-flash smoke test for Motorola Edge 30 (dubai)
#
# Usage:
#   ./scripts/test-smoke.sh [-s <serial>]
#
# Runs basic checks after flashing to verify the device is functional:
#   - Boot completion
#   - SELinux enforcing
#   - Key services running
#   - No crash loops
#   - Custom features present
#   - Partition verification

set -euo pipefail

DEVICE_SERIAL="${1:-}"
ADB_ARGS=""
if [ -n "$DEVICE_SERIAL" ]; then
    ADB_ARGS="-s $DEVICE_SERIAL"
fi

PASS=0
FAIL=0
WARN=0

check() {
    local desc="$1"
    local result="$2"
    if [ "$result" = "PASS" ]; then
        echo "  [PASS] $desc"
        ((PASS++))
    elif [ "$result" = "WARN" ]; then
        echo "  [WARN] $desc"
        ((WARN++))
    else
        echo "  [FAIL] $desc"
        ((FAIL++))
    fi
}

echo "==> Smoke Test — Motorola Edge 30 (dubai)"
echo ""

# Wait for device
echo "--- Device Connection ---"
adb $ADB_ARGS wait-for-device
DEVICE=$(adb $ADB_ARGS shell getprop ro.product.device 2>/dev/null | tr -d '\r')
BUILD=$(adb $ADB_ARGS shell getprop ro.build.display.id 2>/dev/null | tr -d '\r')
check "Device detected: $DEVICE" "PASS"

# Boot complete
echo ""
echo "--- Boot Status ---"
BOOT_COMPLETE=$(adb $ADB_ARGS shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')
if [ "$BOOT_COMPLETE" = "1" ]; then
    check "Boot completed" "PASS"
else
    check "Boot completed (sys.boot_completed=$BOOT_COMPLETE)" "FAIL"
fi

# SELinux
echo ""
echo "--- SELinux ---"
SELINUX=$(adb $ADB_ARGS shell getenforce 2>/dev/null | tr -d '\r')
if [ "$SELINUX" = "Enforcing" ]; then
    check "SELinux enforcing" "PASS"
else
    check "SELinux: $SELINUX (expected Enforcing)" "FAIL"
fi

DENIALS=$(adb $ADB_ARGS shell dmesg 2>/dev/null | grep -ci "avc.*denied" || true)
if [ "$DENIALS" -eq 0 ]; then
    check "No SELinux denials in dmesg" "PASS"
elif [ "$DENIALS" -lt 5 ]; then
    check "$DENIALS SELinux denials in dmesg" "WARN"
else
    check "$DENIALS SELinux denials in dmesg" "FAIL"
fi

# Key services
echo ""
echo "--- System Services ---"
for svc in SurfaceFlinger system_server zygote64 audioserver cameraserver; do
    PID=$(adb $ADB_ARGS shell pidof "$svc" 2>/dev/null | tr -d '\r')
    if [ -n "$PID" ]; then
        check "$svc running (PID=$PID)" "PASS"
    else
        check "$svc not running" "FAIL"
    fi
done

# Crash detection
echo ""
echo "--- Stability ---"
TOMBSTONES=$(adb $ADB_ARGS shell ls /data/tombstones/ 2>/dev/null | wc -l || echo "0")
if [ "$TOMBSTONES" -eq 0 ]; then
    check "No tombstones" "PASS"
else
    check "$TOMBSTONES tombstone(s) found" "WARN"
fi

ANR_COUNT=$(adb $ADB_ARGS shell ls /data/anr/ 2>/dev/null | wc -l || echo "0")
if [ "$ANR_COUNT" -eq 0 ]; then
    check "No ANR traces" "PASS"
else
    check "$ANR_COUNT ANR trace(s) found" "WARN"
fi

# Verified boot
echo ""
echo "--- Verified Boot ---"
VB_STATE=$(adb $ADB_ARGS shell getprop ro.boot.verifiedbootstate 2>/dev/null | tr -d '\r')
if [ "$VB_STATE" = "yellow" ]; then
    check "Verified boot: yellow (custom key — expected)" "PASS"
elif [ "$VB_STATE" = "green" ]; then
    check "Verified boot: green (stock key — unexpected for custom ROM)" "WARN"
else
    check "Verified boot state: $VB_STATE" "WARN"
fi

# Magisk
echo ""
echo "--- Root / Magisk ---"
SU_PATH=$(adb $ADB_ARGS shell which su 2>/dev/null | tr -d '\r' || true)
if [ -n "$SU_PATH" ]; then
    check "su binary found: $SU_PATH" "PASS"
else
    check "su binary not found (Magisk may not be enabled)" "WARN"
fi

MAGISK_VERSION=$(adb $ADB_ARGS shell su -c 'magisk -v' 2>/dev/null | tr -d '\r' || true)
if [ -n "$MAGISK_VERSION" ]; then
    check "Magisk version: $MAGISK_VERSION" "PASS"
else
    check "Magisk version not available" "WARN"
fi

# Custom features
echo ""
echo "--- Custom Mod Features ---"
# Check if Updater app is installed
UPDATER=$(adb $ADB_ARGS shell pm list packages 2>/dev/null | grep -c "seamlessupdate" || true)
if [ "$UPDATER" -gt 0 ]; then
    check "Updater app installed" "PASS"
else
    check "Updater app not found" "WARN"
fi

# Check Info/Auditor removed
INFO=$(adb $ADB_ARGS shell pm list packages 2>/dev/null | grep -c "org.grapheneos.info" || true)
AUDITOR=$(adb $ADB_ARGS shell pm list packages 2>/dev/null | grep -c "app.attestation.auditor" || true)
if [ "$INFO" -eq 0 ] && [ "$AUDITOR" -eq 0 ]; then
    check "Info and Auditor removed" "PASS"
else
    check "Info ($INFO) or Auditor ($AUDITOR) still present" "WARN"
fi

# Build info
echo ""
echo "--- Build Info ---"
echo "  Device:      $DEVICE"
echo "  Build:       $BUILD"
echo "  Fingerprint: $(adb $ADB_ARGS shell getprop ro.build.fingerprint 2>/dev/null | tr -d '\r')"
echo "  Kernel:      $(adb $ADB_ARGS shell uname -r 2>/dev/null | tr -d '\r')"
echo "  Uptime:      $(adb $ADB_ARGS shell uptime 2>/dev/null | tr -d '\r')"

# Summary
echo ""
echo "======================================="
echo "  PASS: $PASS  |  WARN: $WARN  |  FAIL: $FAIL"
echo "======================================="

if [ "$FAIL" -gt 0 ]; then
    echo ""
    echo "RESULT: FAILED — $FAIL check(s) failed"
    exit 1
elif [ "$WARN" -gt 0 ]; then
    echo ""
    echo "RESULT: WARNING — $WARN warning(s), review above"
    exit 0
else
    echo ""
    echo "RESULT: ALL PASSED"
    exit 0
fi
