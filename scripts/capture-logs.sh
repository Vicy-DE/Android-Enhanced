#!/usr/bin/env bash
# capture-logs.sh — Capture logcat + dmesg + bugreport from device
#
# Usage:
#   ./scripts/capture-logs.sh [-s <serial>] [output-dir]
#
# Captures:
#   - Full logcat (all buffers)
#   - Kernel dmesg
#   - System properties
#   - SELinux denials
#   - Tombstones (if any)
#   - Bugreport (optional)

set -euo pipefail

DEVICE_SERIAL=""
OUTPUT_DIR=""
BUGREPORT=false

while [[ $# -gt 0 ]]; do
    case "$1" in
        -s) DEVICE_SERIAL="$2"; shift 2 ;;
        --bugreport) BUGREPORT=true; shift ;;
        *) OUTPUT_DIR="$1"; shift ;;
    esac
done

TIMESTAMP=$(date +%Y%m%d_%H%M%S)
OUTPUT_DIR="${OUTPUT_DIR:-logs/dubai-$TIMESTAMP}"
mkdir -p "$OUTPUT_DIR"

ADB_ARGS=""
if [ -n "$DEVICE_SERIAL" ]; then
    ADB_ARGS="-s $DEVICE_SERIAL"
fi

echo "==> Capturing device logs to $OUTPUT_DIR"

# Wait for device
adb $ADB_ARGS wait-for-device

DEVICE=$(adb $ADB_ARGS shell getprop ro.product.device 2>/dev/null | tr -d '\r')
echo "  Device: $DEVICE"

# Logcat (all buffers)
echo "  [cap] logcat (all buffers)..."
adb $ADB_ARGS logcat -b all -d > "$OUTPUT_DIR/logcat.txt" 2>&1

# Kernel dmesg
echo "  [cap] dmesg..."
adb $ADB_ARGS shell dmesg > "$OUTPUT_DIR/dmesg.txt" 2>&1

# System properties
echo "  [cap] system properties..."
adb $ADB_ARGS shell getprop > "$OUTPUT_DIR/props.txt" 2>&1

# SELinux denials
echo "  [cap] SELinux denials..."
adb $ADB_ARGS shell dmesg 2>/dev/null | grep -i "avc.*denied" > "$OUTPUT_DIR/selinux-denials.txt" 2>&1 || true
DENIAL_COUNT=$(wc -l < "$OUTPUT_DIR/selinux-denials.txt")
echo "        $DENIAL_COUNT denial(s) found"

# Tombstones
echo "  [cap] tombstones..."
adb $ADB_ARGS pull /data/tombstones/ "$OUTPUT_DIR/tombstones/" 2>/dev/null || echo "        No tombstones or access denied"

# ANR traces
echo "  [cap] ANR traces..."
adb $ADB_ARGS pull /data/anr/ "$OUTPUT_DIR/anr/" 2>/dev/null || echo "        No ANR traces or access denied"

# Build info
echo "  [cap] build info..."
{
    echo "Device: $DEVICE"
    echo "Build: $(adb $ADB_ARGS shell getprop ro.build.display.id 2>/dev/null | tr -d '\r')"
    echo "Fingerprint: $(adb $ADB_ARGS shell getprop ro.build.fingerprint 2>/dev/null | tr -d '\r')"
    echo "Kernel: $(adb $ADB_ARGS shell uname -r 2>/dev/null | tr -d '\r')"
    echo "SELinux: $(adb $ADB_ARGS shell getenforce 2>/dev/null | tr -d '\r')"
    echo "Verified Boot: $(adb $ADB_ARGS shell getprop ro.boot.verifiedbootstate 2>/dev/null | tr -d '\r')"
    echo "Uptime: $(adb $ADB_ARGS shell uptime 2>/dev/null | tr -d '\r')"
    echo "Timestamp: $TIMESTAMP"
} > "$OUTPUT_DIR/build-info.txt"

# Bugreport (large, optional)
if [ "$BUGREPORT" = true ]; then
    echo "  [cap] bugreport (this takes a few minutes)..."
    adb $ADB_ARGS bugreport "$OUTPUT_DIR/bugreport.zip" 2>/dev/null || echo "        Bugreport failed"
fi

echo ""
echo "==> Logs captured in: $OUTPUT_DIR"
ls -lh "$OUTPUT_DIR/"
echo ""
echo "To review SELinux denials:"
echo "  cat $OUTPUT_DIR/selinux-denials.txt"
echo ""
echo "To tail logcat live:"
echo "  adb logcat -b all"
