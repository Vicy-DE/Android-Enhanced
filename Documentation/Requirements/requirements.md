# Requirements — GrapheneOS Pixel 10 Mod

---

## 1. LineageOS Battery Indicator — Quality of Life

| Item | Detail |
|---|---|
| **Module / Component** | systemui, settings |
| **Interface** | UI (StatusBar), Settings toggle |
| **Platform** | Pixel 10 (all GrapheneOS devices) |
| **Requirements** | <ul><li>Port the LineageOS circle battery indicator to GrapheneOS SystemUI.</li><li>Battery icon displayed in the status bar with configurable styles: stock (default), circle, circle with percentage text overlay.</li><li>Add a Settings entry under Settings → Display → Battery → Battery icon style with options: Stock, Circle, Circle with text.</li><li>Respect battery saver tinting (amber when battery saver is active).</li><li>Respect charging state (show lightning bolt or appropriate indicator when plugged in).</li><li>Must render correctly at all DPI scales and display cutout configurations on Pixel 10.</li><li>Must not break existing battery broadcast receivers or BatteryManager APIs.</li><li>Implementation should follow the LineageOS `BatteryMeterDrawable` / `BatteryTracker` pattern, adapted to current AOSP SystemUI architecture.</li><li>Persist user preference across reboots via `Settings.System` or `Settings.Secure`.</li></ul> |

---

## 2. Navigation Bar Hide Option — Quality of Life

| Item | Detail |
|---|---|
| **Module / Component** | systemui, settings, framework |
| **Interface** | UI (NavigationBar), Settings toggle |
| **Platform** | Pixel 10 (all GrapheneOS devices) |
| **Requirements** | <ul><li>Port the LineageOS option to hide the navigation bar.</li><li>Add a Settings entry under Settings → Display → Navigation bar → Hide navigation bar (toggle).</li><li>When enabled, the navigation bar is hidden and the app window expands to fill the full screen.</li><li>Provide a fallback mechanism to bring the bar back (e.g., swipe up from bottom edge always shows the bar temporarily, or a persistent notification to re-enable).</li><li>Must work in both gesture navigation and 3-button navigation modes.</li><li>Must not break accessibility services that depend on the navigation bar.</li><li>Must not interfere with the immersive mode API used by apps.</li><li>Persist user preference across reboots via `Settings.System` or `Settings.Secure`.</li><li>The setting must be protected so that it cannot be toggled by third-party apps without system-level permission.</li></ul> |

---

## 3. Reset After X Failed PIN Attempts — Security

| Item | Detail |
|---|---|
| **Module / Component** | lockscreen, settings, framework |
| **Interface** | LockSettingsService, DevicePolicyManager, Settings toggle |
| **Platform** | Pixel 10 (all GrapheneOS devices) |
| **Requirements** | <ul><li>After a configurable number of consecutive wrong PIN/password/pattern attempts, automatically factory reset the device.</li><li>Add a Settings entry under Settings → Security → Screen lock → Auto-wipe after failed attempts.</li><li>Configurable attempt count: options of 5, 10, 15, 20, 30 attempts, or disabled (default: disabled).</li><li>The counter must survive reboots — persist in a secure location (e.g., `LockSettingsStorage` or gatekeeper state).</li><li>The counter resets to zero on successful unlock.</li><li>Show a warning to the user when approaching the limit (e.g., "X attempts remaining before device wipe").</li><li>The wipe must be a full factory reset via `RecoverySystem.rebootWipeUserData()` — wiping all user data, cache, and resetting the device to initial GrapheneOS state.</li><li>Must respect Android's existing exponential backoff on failed attempts (30-second delay is not bypassed).</li><li>The setting itself must be protected behind the current lock credential — user must authenticate to change the wipe threshold.</li><li>SELinux policy must allow the LockSettingsService to invoke the wipe when the threshold is reached.</li><li>Log the wipe event to the kernel log (dmesg) and persistent audit log before executing.</li></ul> |

---

## 4. Configurable Custom Boot Animation — Security

| Item | Detail |
|---|---|
| **Module / Component** | bootanimation, settings, framework |
| **Interface** | SystemProperties, Settings UI, file I/O |
| **Platform** | Pixel 10 (all GrapheneOS devices) |
| **Requirements** | <ul><li>Allow the user to select a custom boot animation from a set of pre-installed animations or a user-provided `bootanimation.zip`.</li><li>Add a Settings entry under Settings → Display → Boot animation with a picker UI.</li><li>Pre-installed animations stored in `/system/media/bootanimation/` (read-only, shipped with the build).</li><li>User-provided animations stored in `/data/system/bootanimation/` (writable, validated before use).</li><li>The boot animation player (`/system/bin/bootanimation`) reads the animation path from a system property: `persist.sys.bootanimation.path`.</li><li>Fallback: if the configured animation file is missing or invalid, fall back to the default GrapheneOS boot animation at `/system/media/bootanimation.zip`.</li><li>Validation: before accepting a user-provided animation, verify it is a valid ZIP file containing a `desc.txt` and at least one `part*` folder. Reject files larger than 50 MB.</li><li>The boot animation source (custom vs stock) should be visible during boot as an anti-tampering signal — if the user set a custom animation and sees the stock one, it may indicate the OS was reflashed.</li><li>SELinux policy must allow `bootanimation` process to read from `/data/system/bootanimation/`.</li><li>The setting must be protected behind device credentials — user must authenticate to change the boot animation.</li></ul> |

---

## 5. Source-Building Updater App — Trust

| Item | Detail |
|---|---|
| **Module / Component** | updater (new or forked app) |
| **Interface** | UI (standalone app), Build system integration, Network |
| **Platform** | Pixel 10 (all GrapheneOS devices) |
| **Requirements** | <ul><li>A system app that builds Android from source on a remote build server and delivers the OTA to the device.</li><li>The app fetches the source manifest for the target device, triggers a build on a trusted build server (self-hosted or user-configured), and delivers the resulting signed OTA.</li><li>Build server communication over HTTPS with certificate pinning. The build server URL and TLS certificate fingerprint are configurable in Settings.</li><li>The app verifies the OTA signature against the device's embedded public key before applying — reuses Android's built-in OTA verification.</li><li>Build pipeline on server: `repo sync` → `source build/envsetup.sh` → `lunch <target>` → `m dist` → `sign_target_files_apks` → `ota_from_target_files` → serve OTA.</li><li>The app displays: current build date, latest available source commit, build status (queued/building/ready/failed), download progress, and verification status.</li><li>Support for scheduling automatic builds (e.g., weekly) and automatic OTA download + prompt to install.</li><li>Build reproducibility: the app should display the source manifest SHA and build fingerprint so the user can independently verify the build.</li><li>The app must handle: network failures (retry with backoff), build failures (show error log), partial downloads (resume), and signature verification failures (reject and alert user).</li><li>SELinux policy must allow the updater app to invoke `RecoverySystem.installPackage()` for OTA installation.</li><li>The updater app must be a privileged system app (installed in `/system/priv-app/`) with the `android.permission.INSTALL_PACKAGES` and `android.permission.REBOOT` permissions.</li></ul> |

---

## 6. Configurable Reset Finger — Security

| Item | Detail |
|---|---|
| **Module / Component** | biometrics, lockscreen, settings, framework |
| **Interface** | FingerprintManager, LockSettingsService, Settings UI |
| **Platform** | Pixel 10 (all GrapheneOS devices with fingerprint sensor) |
| **Requirements** | <ul><li>Allow the user to designate one or more enrolled fingerprints as "reset fingers" — fingerprints that trigger an immediate factory reset when used to unlock the device.</li><li>Add a Settings entry under Settings → Security → Fingerprint → Reset finger. After enrolling fingerprints normally, the user can mark any enrolled finger as a reset finger from this screen.</li><li>When a reset finger is scanned on the lock screen, the device performs a full factory reset via `RecoverySystem.rebootWipeUserData()` — wiping all user data, cache, and resetting to initial GrapheneOS state.</li><li>The reset must be indistinguishable from a normal unlock attempt to an observer — no additional UI prompts, warnings, or delays before the wipe begins.</li><li>The reset finger designation must be stored securely (e.g., in `LockSettingsStorage` or a TEE-backed keystore), not in a world-readable location.</li><li>A reset finger must not be usable as a normal unlock finger — scans of that finger always trigger the wipe, never a successful unlock.</li><li>The user must authenticate with their PIN/password/pattern (not a fingerprint) to add, remove, or view reset finger designations.</li><li>At least one non-reset fingerprint or a PIN/password/pattern must remain configured — the system must prevent the user from marking all enrolled fingerprints as reset fingers with no remaining unlock method.</li><li>The wipe event must be logged to the kernel log (dmesg) and persistent audit log before executing.</li><li>SELinux policy must allow the fingerprint HAL callback path to invoke the factory reset when a reset finger is matched.</li><li>Must not interfere with the standard Android fingerprint API (`BiometricPrompt`, `FingerprintManager`) used by third-party apps — reset fingers are only active on the lock screen.</li></ul> |

---

## 7. Magisk Included in Kernel — Root Access

| Item | Detail |
|---|---|
| **Module / Component** | kernel, boot image, init |
| **Interface** | Kernel modules / init patches, `su` binary, Magisk Manager |
| **Platform** | Pixel 10 (all GrapheneOS devices) |
| **Requirements** | <ul><li>Integrate Magisk into the kernel / boot image at build time so the device ships with root access available out of the box.</li><li>Magisk is patched into the `init` binary within the boot image (ramdisk) following the standard Magisk installation method — no runtime patching or unlocked-bootloader flashing required by the user.</li><li>The `su` binary is provided by Magisk and available in the default PATH for shell sessions.</li><li>Magisk Manager (or a bundled equivalent) is included as a pre-installed system app for managing root access grants, modules, and MagiskHide/Zygisk configuration.</li><li>Root access is **disabled by default** — the user must explicitly enable it via Magisk Manager. Apps do not receive root unless the user grants it per-app.</li><li>Magisk's SuperUser management must enforce user confirmation (toast/dialog) before granting `su` to any app, with configurable auto-deny timeout.</li><li>MagiskHide / Zygisk deny-list must be functional so the user can hide root from banking apps, SafetyNet/Play Integrity, etc.</li><li>The build system must automate the Magisk patching step: after building the boot image, the CI/build script runs `magiskboot` to patch the ramdisk before signing.</li><li>The Magisk version must be pinnable in the build configuration (e.g., `MAGISK_VERSION := 27.0` in a makefile or build config) so updates are deliberate.</li><li>**Warning:** This conflicts with GrapheneOS's verified boot (AVB) and security model. The boot image hash will differ from upstream GrapheneOS, breaking verified boot chain unless custom AVB keys are used. Document this trade-off and require custom AVB signing keys in the build.</li><li>SELinux must remain in enforcing mode. Magisk's SELinux patches (MagiskSU policy injection) must be applied at boot via `magiskpolicy` without switching to permissive mode globally.</li><li>OTA updates (Req 5) must re-apply the Magisk patch to new boot images automatically — the updater must call `magiskboot` after downloading and verifying the OTA, before flashing.</li></ul> |

---

## Traceability Matrix

| Req # | Feature | Depends On |
|---|---|---|
| 1 | LineageOS Battery Indicator | — |
| 2 | Navigation Bar Hide Option | — |
| 3 | Reset After X Failed PIN Attempts | — |
| 4 | Configurable Custom Boot Animation | — |
| 5 | Source-Building Updater App | — |
| 6 | Configurable Reset Finger | — |
| 7 | Magisk Included in Kernel | 5 (OTA re-patching) |
