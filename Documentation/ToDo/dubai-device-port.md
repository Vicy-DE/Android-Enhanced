# ToDo — Motorola Edge 30 (dubai) Device Port

Requirement: **Req #11**
Tracking file for porting the custom ROM to the Motorola Edge 30 (codename `dubai`).

---

## Device Tree Setup

- [ ] Clone `android_device_motorola_dubai` from LineageOS (`lineage-23.2`)
- [ ] Clone `android_device_motorola_sm7325-common` (common device tree)
- [ ] Clone `android_kernel_motorola_sm7325` (kernel 5.4)
- [ ] Clone `android_hardware_motorola` (LiveDisplay, etc.)
- [ ] Adapt `AndroidProducts.mk` — rename `lineage_dubai` target to `dubai`
- [ ] Create `dubai.mk` product definition from `lineage_dubai.mk`
- [ ] Remove LineageOS SDK dependencies (lineage-sdk, vendor/lineage)
- [ ] Verify `BoardConfig.mk` partition sizes, AVB flags, kernel paths

## Vendor Blobs

- [ ] Extract blobs from a running LineageOS install via `extract-files.sh`
  - Alternative: extract from a LineageOS installable ZIP
- [ ] Place blobs in `vendor/motorola/dubai/` and `vendor/motorola/sm7325-common/`
- [ ] Verify critical blobs: Qualcomm firmware (adsp, cdsp, slpi, modem, venus), display, fingerprint, camera, audio, NFC

## Kernel

- [ ] Build kernel from source with `vendor/dubai_defconfig`
- [ ] Verify required configs: F2FS, dm-verity, AVB, OverlayFS, SELinux enforcing
- [ ] Test boot with stock kernel before any modifications
- [ ] Integrate Magisk into kernel image (Req #7)

## Signing Keys

- [x] Generate 9 release keys (releasekey, platform, shared, media, networkstack, sdk_sandbox, bluetooth, gmscompat_lib, nfc)
- [x] Generate AVB key (avb.pem, RSA 4096)
- [x] Generate SSH ed25519 key for factory image signing
- [ ] Enroll custom AVB key on device (`fastboot erase avb_custom_key && fastboot flash avb_custom_key avb_pkmd.bin`)

## Build

- [ ] Complete repo sync (136GB+ source tree)
- [ ] Run `scripts/setup-dubai.sh` to set up device tree in source
- [ ] Run `source build/envsetup.sh && lunch dubai-userdebug`
- [ ] Run `m target-files-package` for clean build
- [ ] Verify output images: boot.img, vendor_boot.img, dtbo.img, vbmeta.img, super.img (or individual dynamic partition images)

## Feature Integration

- [ ] Battery indicator (Req #1) — verify SystemUI overlay applies on dubai
- [ ] Navigation bar hide (Req #2) — verify Settings integration
- [ ] Reset after failed PIN (Req #3) — verify LockSettingsService
- [ ] Boot animation (Req #4) — verify bootanimation.zip path
- [ ] Updater app (Req #5) — verify update server URL correct
- [ ] Reset finger (Req #6) — verify fingerprint HAL hooks
- [ ] Magisk in kernel (Req #7) — verify ramdisk patching on sm7325
- [ ] Remove Info/Auditor (Req #8) — verify apps removed from priv-app
- [ ] Git integration (Req #9) — no device dependency
- [ ] Repo list (Req #10) — no device dependency

## Flash + Verify

- [ ] Unlock bootloader (`fastboot oem unlock`)
- [ ] Flash with `scripts/flash-dubai.sh --full`
- [ ] Run `scripts/test-smoke.sh` — all checks PASS
- [ ] Run `scripts/debug-setup.sh` — debug env configured
- [ ] Verify SELinux enforcing, no denials in critical paths
- [ ] Verify verified boot state (Yellow = custom, expected)
- [ ] Run `scripts/capture-logs.sh` — save baseline logs

## Documentation

- [x] DEVICE_TREE.md — comprehensive device reference
- [x] generate-extra-keys.sh — additional key generation
- [x] flash-dubai.sh — flash procedure script
- [x] test-smoke.sh — post-flash smoke test
- [x] capture-logs.sh — log capture tool
- [x] setup-dubai.sh — device tree setup automation
- [x] build-dubai.sh — build orchestrator
- [x] debug-setup.sh — debug environment setup
- [x] Req #11 added to requirements.md
- [x] This ToDo file created
- [ ] Update README.md with dubai support
- [ ] Update BUILD_GUIDE.md with dubai build steps
- [ ] Update BUILD_SCRIPTS.md with new scripts

---

## Changes Log

| Date | Change | Author |
|---|---|---|
| 2025-01-XX | Initial ToDo created. Keys generated. 7 scripts + DEVICE_TREE.md created. Req #11 written. | Build System |
