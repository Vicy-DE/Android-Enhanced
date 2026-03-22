````instructions
---
applyTo: "**"
---

# Debugging Guide — GrapheneOS on Pixel 10

## Tools

| Tool | Purpose |
|------|---------|
| ADB | Device shell, logcat, file transfer, app debugging |
| Fastboot | Bootloader-level flashing, unlocking, partition management |
| Logcat | Runtime log capture from Android system and apps |
| Android Studio | GUI debugger for Java/Kotlin (attach to running process) |
| GDB / LLDB | Native code debugging (HAL, kernel modules) |
| Perfetto | System-wide tracing (CPU, memory, I/O, scheduler) |

---

## 1. Device Setup

### Enable Developer Options

Settings → About Phone → tap "Build number" 7 times.

### Enable USB Debugging

Settings → System → Developer options → USB debugging → ON.

### OEM Unlock (required for flashing custom builds)

Settings → System → Developer options → OEM unlocking → ON.

```bash
adb reboot bootloader
fastboot flashing unlock
# Device wipes and reboots
```

> **WARNING:** OEM unlock wipes all data. GrapheneOS re-enables verified boot with custom keys — always re-lock after flashing.

---

## 2. Flash Custom Build

### Full flash (all partitions)

```bash
adb reboot bootloader
fastboot flashall -w    # -w wipes userdata
```

### Selective flash (faster iteration)

```bash
# Flash only system
fastboot flash system out/target/product/frankel/system.img

# Flash only boot (kernel changes)
fastboot flash boot out/target/product/frankel/boot.img

# Flash only vendor
fastboot flash vendor out/target/product/frankel/vendor.img

# Reboot
fastboot reboot
```

### Sideload OTA

```bash
adb reboot recovery
# Select "Apply update from ADB"
adb sideload signed-ota.zip
```

---

## 3. Logcat — Runtime Debugging

### Basic logcat

```bash
# All logs
adb logcat

# Filter by tag
adb logcat -s SystemUI BatteryController BootAnimation

# Filter by priority (W = Warning and above)
adb logcat *:W

# Save to file
adb logcat -d > logcat_dump.txt
```

### Useful log tags

| Tag | Component |
|-----|-----------|
| `SystemUI` | Status bar, navigation bar, notification shade |
| `BatteryController` | Battery level monitoring and broadcast |
| `BootAnimation` | Boot animation player |
| `StatusBarIconController` | Status bar icon management |
| `NavigationBar` | Navigation bar visibility and gestures |
| `LockSettingsService` | PIN/password/pattern verification |
| `GatekeeperService` | Brute-force throttling on failed auth attempts |
| `Vold` | Volume daemon (factory reset / wipe) |

---

## 4. ADB Shell Debugging

### System properties

```bash
# Read a property
adb shell getprop persist.sys.bootanimation

# Set a property (userdebug/eng only)
adb shell setprop persist.sys.bootanimation /data/local/tmp/bootanimation.zip

# List all properties
adb shell getprop
```

### Dumpsys

```bash
# Battery status
adb shell dumpsys battery

# SystemUI state
adb shell dumpsys statusbar

# Window manager (navigation bar state)
adb shell dumpsys window

# Activity manager (running services)
adb shell dumpsys activity services
```

### Settings database

```bash
# Read a setting
adb shell settings get system navigation_bar_visible
adb shell settings get secure lock_screen_max_attempts

# Write a setting (userdebug only, for testing)
adb shell settings put system navigation_bar_visible 0
```

---

## 5. Native / Kernel Debugging

### dmesg (kernel log)

```bash
adb shell dmesg
adb shell dmesg -w    # follow mode
```

### Tombstones (native crash dumps)

```bash
adb shell ls /data/tombstones/
adb pull /data/tombstones/tombstone_00
```

### Stack trace symbolication

```bash
# Symbolicate a native crash
development/scripts/stack out/target/product/frankel/symbols < tombstone_00
```

---

## 6. Smoke Test Checklist (Post-Flash)

After every flash, verify:

| # | Check | How |
|---|-------|-----|
| 1 | Device boots to lock screen | Visual — no boot loop |
| 2 | Boot animation plays correctly | Visual — custom animation if configured |
| 3 | Battery indicator renders | Status bar shows battery icon |
| 4 | Navigation bar shows / hides per setting | Settings → Display → Navigation bar |
| 5 | PIN entry works | Lock and unlock device |
| 6 | Factory reset on max failed PIN attempts | Test with wrong PIN N times |
| 7 | Wi-Fi / cellular connectivity | Settings → Network |
| 8 | No SELinux denials | `adb shell dmesg \| grep -i denied` |

---

## 7. SELinux Debugging

```bash
# Check for denials
adb shell dmesg | grep "avc: denied"
adb logcat | grep "avc: denied"

# Generate allow rules from denials (development only)
adb shell dmesg | audit2allow -p out/target/product/frankel/root/sepolicy
```

> **NEVER** set SELinux to permissive in production. Always create proper sepolicy rules.

---

## 8. Build-Flash-Test Iteration Cycle

For fast iteration during development:

```bash
# 1. Rebuild changed module
m SystemUI -j$(nproc)

# 2. Push to device (userdebug only)
adb root
adb remount
adb push out/target/product/frankel/system/priv-app/SystemUI/SystemUI.apk \
    /system/priv-app/SystemUI/
adb shell killall com.android.systemui    # SystemUI auto-restarts

# 3. Verify
adb logcat -s SystemUI | head -50
```

For kernel/boot changes, a full flash cycle is required.
````
