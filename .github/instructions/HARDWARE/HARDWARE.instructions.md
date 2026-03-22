````instructions
---
applyTo: "**/*.java,**/*.kt,**/*.c,**/*.cpp,**/*.h,**/*.mk,**/*.bp,**/*.dts,**/*.dtsi"
---

# Hardware & Device Tree Rules — Pixel 10

## On ANY Device Tree, HAL, or Kernel Change — MANDATORY

1. **Read device documentation** — Consult the device tree, kernel defconfig, and any relevant Google hardware docs before modifying HAL or kernel config.
2. **Update DEVICE_TREE.md** — Every partition, HAL, or kernel config change must be reflected in `Documentation/DEVICE_TREE.md`.
3. **Cross-check affected repos** — Device tree, kernel, and vendor repos must stay in sync. A HAL change may require kernel driver updates and vendor blob compatibility checks.

## Pixel 10 Hardware Reference

| Component | Detail |
|-----------|--------|
| SoC | Google Tensor G5 |
| RAM | 12 / 16 GB LPDDR5X |
| Display | LTPO OLED, 120 Hz |
| Biometrics | Under-display fingerprint, Face unlock |
| Debug | USB-C (ADB), UART (debug board) |
| Bootloader | ABL (Android Bootloader), AVB 2.0 |
| Partitions | A/B seamless update, super partition (dynamic) |

> **NOTE:** Verify the Pixel 10 codename and SoC details against the actual device tree when it becomes available. Codename placeholder: `frankel`.

## Key Repos & Paths

| Repo | Content |
|------|---------|
| `device/google/frankel` | Device tree: BoardConfig, fstab, init rc, sepolicy overlay |
| `kernel/google/tensor` | Kernel source, defconfig, device tree blobs |
| `vendor/google/frankel` | Proprietary blobs, firmware, vendor init |
| `hardware/google/pixel` | Pixel-specific HALs (power, thermal, health) |

## Rules

- **MUST** test on actual Pixel 10 hardware — emulator is insufficient for HAL/kernel changes.
- **MUST** keep AVB (Android Verified Boot) enabled — re-sign with custom keys, never disable.
- **MUST** maintain A/B partition compatibility — never break seamless updates.
- **MUST NOT** modify vendor blobs directly — overlay or shim as needed.
- **MUST NOT** disable SELinux enforcing mode — add proper sepolicy rules.
- **SHOULD** minimize kernel defconfig changes — prefer loadable modules over built-in.
- **SHOULD** document any new system properties added for custom features.
````
