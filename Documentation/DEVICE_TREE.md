# Device Tree — Motorola Edge 30 (dubai) Port

**Source:** LineageOS device tree (`android_device_motorola_dubai`)
**Kernel:** `android_kernel_motorola_sm7325` (Linux 5.4)
**Vendor:** `android_vendor_motorola_dubai` (proprietary blobs)
**SoC:** Qualcomm SM7325-AE Snapdragon 778G+ 5G

---

## Hardware Reference

| Component | Detail |
|-----------|--------|
| SoC | Qualcomm SM7325-AE Snapdragon 778G+ 5G |
| CPU | Octa-core Kryo 670: 1x2.5 GHz + 3x2.4 GHz + 4x1.9 GHz |
| GPU | Qualcomm Adreno 642L |
| RAM | 6/8 GB LPDDR5 |
| Storage | 128/256 GB UFS 3.1 |
| Display | 6.5" 1080x2400 P-OLED, 144 Hz |
| Architecture | arm64 (aarch64) |
| Cameras | 50 MP (main) + 50 MP (ultrawide) + 2 MP (depth) + 32 MP (front) |
| Battery | Li-Po 4020 mAh, non-removable |
| Biometrics | Under-display fingerprint (optical) |
| Connectivity | 5G NR, Wi-Fi 6 (ax), Bluetooth 5.2, NFC |
| USB | USB-C 2.0, OTG |
| Sensors | Accelerometer, Compass, Gyroscope, Proximity, Light, Pedometer |
| Boot | Qualcomm ABL, AVB 2.0, A/B partitions |
| Supported models | XT2203-1 |

---

## LineageOS Source Repos

These are the LineageOS repos used for the dubai port:

| Repo | URL | Branch |
|------|-----|--------|
| Device tree | `https://github.com/LineageOS/android_device_motorola_dubai` | lineage-23.2 |
| Kernel | `https://github.com/LineageOS/android_kernel_motorola_sm7325` | lineage-23.2 |
| Vendor | `https://github.com/TheMuppets/proprietary_vendor_motorola` | lineage-23.2 |
| Common device | `https://github.com/LineageOS/android_device_motorola_sm7325-common` | lineage-23.2 |
| Common kernel | (included in sm7325 kernel repo) | lineage-23.2 |
| Hardware Motorola | `https://github.com/LineageOS/android_hardware_motorola` | lineage-23.2 |

---

## Partition Layout

| Partition | Type | Notes |
|-----------|------|-------|
| boot | A/B | Kernel + ramdisk (Magisk injected here) |
| dtbo | A/B | Device tree blob overlay |
| vendor_boot | A/B | Vendor ramdisk (first-stage init, fstab) |
| system | Dynamic (super) | System image |
| vendor | Dynamic (super) | Vendor HALs and firmware |
| product | Dynamic (super) | Product-specific components |
| system_ext | Dynamic (super) | System extensions |
| odm | Dynamic (super) | ODM customizations |
| vbmeta | A/B | Verified boot metadata |
| vbmeta_system | A/B | System vbmeta chain |
| userdata | — | User data (encrypted, F2FS/ext4) |
| metadata | — | Encryption metadata |
| persist | — | Calibration data, modem config |

---

## Key Configuration Files

### BoardConfig.mk

```makefile
# BoardConfig for Motorola Edge 30 (dubai)
# Inherits from sm7325-common

DEVICE_PATH := device/motorola/dubai

# Architecture
TARGET_ARCH := arm64
TARGET_ARCH_VARIANT := armv8-2a-dotprod
TARGET_CPU_ABI := arm64-v8a
TARGET_CPU_VARIANT := cortex-a78

TARGET_2ND_ARCH := arm
TARGET_2ND_ARCH_VARIANT := armv8-2a
TARGET_2ND_CPU_ABI := armeabi-v7a
TARGET_2ND_CPU_VARIANT := cortex-a55

# Bootloader
TARGET_BOOTLOADER_BOARD_NAME := dubai
TARGET_NO_BOOTLOADER := true

# Kernel
TARGET_KERNEL_SOURCE := kernel/motorola/sm7325
TARGET_KERNEL_CONFIG := vendor/dubai_defconfig
BOARD_KERNEL_IMAGE_NAME := Image
BOARD_BOOT_HEADER_VERSION := 3

# Partitions (super = dynamic)
BOARD_SUPER_PARTITION_SIZE := 8925478912
BOARD_SUPER_PARTITION_GROUPS := motorola_dynamic_partitions
BOARD_MOTOROLA_DYNAMIC_PARTITIONS_PARTITION_LIST := system vendor product system_ext odm
BOARD_MOTOROLA_DYNAMIC_PARTITIONS_SIZE := 8921284608

BOARD_BOOTIMAGE_PARTITION_SIZE := 100663296
BOARD_DTBOIMG_PARTITION_SIZE := 25165824
BOARD_VENDOR_BOOTIMG_PARTITION_SIZE := 100663296

BOARD_SYSTEMIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_VENDORIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_PRODUCTIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_SYSTEM_EXTIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_ODMIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_USERDATAIMAGE_FILE_SYSTEM_TYPE := f2fs

# Verified Boot (AVB)
BOARD_AVB_ENABLE := true
BOARD_AVB_MAKE_VBMETA_IMAGE_ARGS += --flags 3  # disable verification temporarily for dev
BOARD_AVB_VBMETA_SYSTEM := system system_ext product
BOARD_AVB_VBMETA_SYSTEM_KEY_PATH := $(KEYS_DIR)/avb.pem
BOARD_AVB_VBMETA_SYSTEM_ALGORITHM := SHA256_RSA4096
BOARD_AVB_VBMETA_SYSTEM_ROLLBACK_INDEX := $(PLATFORM_SECURITY_PATCH_TIMESTAMP)
BOARD_AVB_VBMETA_SYSTEM_ROLLBACK_INDEX_LOCATION := 1

# Recovery
TARGET_RECOVERY_FSTAB := $(DEVICE_PATH)/rootdir/fstab.qcom
TARGET_RECOVERY_PIXEL_FORMAT := RGBX_8888
TARGET_USERIMAGES_USE_F2FS := true

# Security
VENDOR_SECURITY_PATCH := 2026-03-01

# SELinux
include device/motorola/dubai/sepolicy/dubai-sepolicy.mk
```

### device.mk (product config)

```makefile
# device.mk for Motorola Edge 30 (dubai)

$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/full_base_telephony.mk)

# Device identifiers
PRODUCT_NAME := dubai
PRODUCT_DEVICE := dubai
PRODUCT_BRAND := motorola
PRODUCT_MODEL := moto edge 30
PRODUCT_MANUFACTURER := motorola

# Display
TARGET_SCREEN_DENSITY := 404

# Boot animation
TARGET_BOOTANIMATION_HALF_RES := true

# Fingerprint
PRODUCT_PACKAGES += \
    android.hardware.biometrics.fingerprint@2.3-service.dubai

# NFC
PRODUCT_PACKAGES += \
    android.hardware.nfc@1.2-service \
    NfcNci \
    SecureElement \
    Tag

# Audio
PRODUCT_PACKAGES += \
    android.hardware.audio@7.0-impl \
    android.hardware.audio.effect@7.0-impl \
    audio.primary.yupik

# Sensors
PRODUCT_PACKAGES += \
    android.hardware.sensors@2.1-service.multihal

# Inherit mod features and custom packages
PRODUCT_PACKAGES += \
    Updater

# Inherit vendor blobs
$(call inherit-product, vendor/motorola/dubai/dubai-vendor.mk)
```

---

## Build Targets

| Target | Use Case |
|--------|----------|
| `dubai-userdebug` | Development: root via `adb root`, logcat access |
| `dubai-user` | Release: locked down, signed with release keys |
| `dubai-eng` | Engineering: all debug tools, no optimization |

---

## Build Outputs

| Artifact | Path |
|----------|------|
| System image | `out/target/product/dubai/system.img` |
| Boot image | `out/target/product/dubai/boot.img` |
| Vendor image | `out/target/product/dubai/vendor.img` |
| Vendor boot | `out/target/product/dubai/vendor_boot.img` |
| DTBO | `out/target/product/dubai/dtbo.img` |
| Super image | `out/target/product/dubai/super.img` |
| Full OTA | `out/target/product/dubai/full_ota.zip` |
| vbmeta | `out/target/product/dubai/vbmeta.img` |

---

## Porting Notes

### From LineageOS to GrapheneOS/AOSP

1. LineageOS uses `lineage_dubai-userdebug` lunch target — we use `dubai-userdebug`
2. LineageOS HAL interfaces are AOSP-compatible (HIDL/AIDL)
3. Device-specific `sepolicy` rules must be adapted — LineageOS adds permissive domains we must make enforcing
4. Proprietary blobs are extracted from LineageOS builds via `extract-files.sh` or from installable ZIP
5. Kernel defconfig (`vendor/dubai_defconfig`) may include LineageOS-specific tunables — review and remove
6. `breakfast dubai` in LineageOS auto-fetches device tree — we must manually clone and adapt

### Kernel

- Source: `android_kernel_motorola_sm7325`
- Defconfig: `vendor/dubai_defconfig`
- Version: Linux 5.4.x
- Build system: Standard AOSP kernel build (not Kleaf/Bazel like Pixel)
- Must support: F2FS, dm-verity, AVB, OverlayFS (for development)

### Vendor Blobs Required

Critical proprietary components:
- Qualcomm firmware (adsp, cdsp, slpi, modem, venus)
- Display calibration (HBM, cabc)
- Touchscreen firmware
- Fingerprint HAL library
- Camera sensor libraries
- Audio DSP blobs (cirrus logic / Qualcomm)
- NFC firmware

---

## SELinux Domains

Custom domains needed for dubai:

| Domain | Purpose |
|--------|---------|
| `hal_fingerprint_dubai` | Under-display fingerprint HAL |
| `hal_camera_dubai` | Camera HAL extensions |
| `hal_nfc_dubai` | NFC HAL |
| `hal_sensors_dubai` | Multi-HAL sensor service |
| `vendor_init_dubai` | Device-specific init scripts |

---

## Signing Keys

Keys generated in `~/keys/dubai/`:

| Key | Purpose |
|-----|---------|
| `releasekey` | Default APK signing key |
| `platform` | Platform-signed system apps |
| `shared` | Shared UID apps |
| `media` | Media framework |
| `networkstack` | Network stack module |
| `sdk_sandbox` | SDK sandbox |
| `bluetooth` | Bluetooth app signing |
| `gmscompat_lib` | GMS compatibility library |
| `nfc` | NFC module signing |
| `avb.pem` | Android Verified Boot private key |
| `id_ed25519` | Factory image signing (SSH) |

---

## Flash Procedure

See [scripts/flash-dubai.sh](../scripts/flash-dubai.sh) for automated flashing.

### Manual Flash

```bash
# Enter bootloader
adb reboot bootloader
# OR: power off, hold Volume Down + Power

# Unlock bootloader (one-time, wipes data)
fastboot oem unlock

# Flash partitions
fastboot flash boot boot.img
fastboot flash vendor_boot vendor_boot.img
fastboot flash dtbo dtbo.img
fastboot flash vbmeta vbmeta.img
fastboot flash super super.img
fastboot reboot
```

### OTA Sideload

```bash
adb reboot recovery
# Select "Apply update from ADB"
adb sideload signed-ota.zip
```

---

## Changes from Stock LineageOS Tree

All modifications from the pristine LineageOS device tree are tracked here:

| File | Change | Reason |
|------|--------|--------|
| `BoardConfig.mk` | Changed AVB key paths to custom keys | Secure boot with mod keys |
| `device.mk` | Added `Updater` to PRODUCT_PACKAGES | Custom updater integration |
| `sepolicy/` | Made all domains enforcing | GrapheneOS security requirement |
| `vendor_boot/fstab.qcom` | Ensured dm-verity enabled | Required for verified boot |
