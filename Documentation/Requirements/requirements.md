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

## 7. Magisk Compiled Inside Kernel Image — Root Access / Secure Boot

| Item | Detail |
|---|---|
| **Module / Component** | kernel, boot image, init, build system, signing |
| **Interface** | Kernel modules / init patches, `su` binary, Magisk Manager, AVB signing |
| **Platform** | Pixel 10 (all GrapheneOS devices) |
| **Requirements** | <ul><li>Magisk must be **compiled directly into the kernel image** at build time — not patched in post-build. The Magisk ramdisk overlay, `magiskinit`, and `magiskpolicy` are embedded into the kernel boot image during the AOSP build process itself.</li><li>The build system integrates Magisk as a build step: the kernel makefile or Soong module pulls the pinned Magisk source, compiles `magiskinit`, `magiskboot`, `magiskpolicy`, and the `su` binary from source, and embeds them into the boot image ramdisk before the image is assembled.</li><li>The Magisk version must be pinnable in the build configuration (e.g., `MAGISK_VERSION := 28.1` in `build/config/magisk.mk` or `Android.bp`) so updates are deliberate and reproducible.</li><li>**Secure Boot (AVB Signing):** After the complete system is built (including Magisk in the kernel image), the entire system must be signed with custom Android Verified Boot (AVB) keys. The build pipeline is: compile → embed Magisk → sign all partitions (boot, system, vendor, vbmeta) with custom AVB keys → generate signed OTA.</li><li>The signing step must use `sign_target_files_apks` with custom keys to produce a fully signed build that passes verified boot with the custom key chain.</li><li>**Private key storage:** The AVB signing private keys and release keys must be stored in a secure location — never in the source tree or Docker image. The build scripts must read keys from a configurable secure path (e.g., `KEYS_DIR` environment variable pointing to an encrypted volume or hardware security module). The updater app (Req #5) must have access to the **public** key only for OTA verification.</li><li>The updater app must store the OTA verification public key in Android Keystore (hardware-backed) or in a secure app-private directory with restrictive SELinux labels.</li><li>The `su` binary is provided by Magisk and available in the default PATH for shell sessions.</li><li>Magisk Manager (or a bundled equivalent) is included as a pre-installed system app for managing root access grants, modules, and MagiskHide/Zygisk configuration.</li><li>Root access is **disabled by default** — the user must explicitly enable it via Magisk Manager. Apps do not receive root unless the user grants it per-app.</li><li>Magisk's SuperUser management must enforce user confirmation (toast/dialog) before granting `su` to any app, with configurable auto-deny timeout.</li><li>MagiskHide / Zygisk deny-list must be functional so the user can hide root from banking apps, SafetyNet/Play Integrity, etc.</li><li>SELinux must remain in enforcing mode. Magisk's SELinux patches (MagiskSU policy injection) must be applied at boot via `magiskpolicy` without switching to permissive mode globally.</li><li>OTA updates (Req 5) must re-apply the Magisk compilation to new kernel images automatically — the build server rebuilds the kernel with Magisk compiled in, signs the entire system, and delivers the signed OTA.</li><li>**Build order:** `repo sync` → `source build/envsetup.sh` → `lunch` → compile kernel with Magisk → `m dist` → `sign_target_files_apks` with custom AVB + release keys → `ota_from_target_files` with release key → serve signed OTA.</li></ul> |

---

## 8. Remove Info App and Auditor — Cleanup

| Item | Detail |
|---|---|
| **Module / Component** | manifest, product config |
| **Interface** | N/A |
| **Platform** | Pixel 10 (all GrapheneOS devices) |
| **Requirements** | <ul><li>Remove the GrapheneOS **Info** app (`external/Info`, package `org.grapheneos.info`) from the build.</li><li>Remove the GrapheneOS **Auditor** app (`external/Auditor`, package `app.attestation.auditor`) from the build.</li><li>Remove or comment out both project entries in the repo manifest (`platform_manifest/default.xml`).</li><li>Remove both apps from `PRODUCT_PACKAGES` in all product makefiles (device tree, vendor config).</li><li>Ensure no other packages or services declare hard dependencies on Info or Auditor — search for imports, intents, and content provider references before removing.</li><li>After removal, the build must succeed without errors and the device must boot without crashes or missing-package warnings in logcat.</li><li>The Auditor's attestation functionality is not needed for this mod since verified boot keys will differ from upstream GrapheneOS.</li></ul> |

---

---

## 9. Updater Git Integration — Source Retrieval

| Item | Detail |
|---|---|
| **Module / Component** | updater |
| **Interface** | UI (Settings), Git CLI / JGit library, Network |
| **Platform** | Pixel 10 (all GrapheneOS devices) |
| **Requirements** | <ul><li>The updater app must integrate Git functionality to clone, fetch, and pull source code repositories directly.</li><li>Git operations are performed on the **build server** side, triggered by the updater app via the build server API. The app sends a "sync" command that causes the server to run `repo init` + `repo sync` (which uses Git internally) against the configured manifest.</li><li>The updater app must also be able to display the current Git state: latest commit hash, branch name, commit date, and changelog (last N commits) for each tracked repository.</li><li>For transparency, the app shows a "Source" tab/section with: manifest URL, current revision per repo, diff summary since last build, and a "Sync Now" button to trigger server-side `repo sync`.</li><li>The build server must expose Git metadata via its API: `/api/v1/repos` (list synced repos with HEAD commit), `/api/v1/repos/{name}/log` (recent commits), `/api/v1/manifest` (current manifest XML).</li><li>Git authentication for private repositories must use SSH keys or token-based HTTPS auth, stored securely on the build server — never in the updater app itself.</li><li>The updater must validate all Git metadata received from the server (commit hashes must match `[0-9a-f]{40,64}` pattern, branch names must be sanitized).</li></ul> |

---

## 10. Configurable Repository List — Source Management

| Item | Detail |
|---|---|
| **Module / Component** | updater, settings |
| **Interface** | UI (Settings list), SharedPreferences / JSON config, Build server API |
| **Platform** | Pixel 10 (all GrapheneOS devices) |
| **Requirements** | <ul><li>The updater app must maintain a **configurable list of Git repositories** that the build server syncs and builds from.</li><li>The list is displayed in the updater Settings under a "Repositories" section, where each entry shows: repo name, remote URL, branch, and last sync status.</li><li>The user can add, remove, or edit repository entries from the UI. Changes are sent to the build server via the API.</li><li>**Default repository values** must be pre-populated with the repositories required for this project:<ul><li>`platform_manifest` — `https://github.com/GrapheneOS/platform_manifest`</li><li>`platform_frameworks_base` — `https://github.com/GrapheneOS/platform_frameworks_base`</li><li>`platform_packages_apps_Settings` — `https://github.com/GrapheneOS/platform_packages_apps_Settings`</li><li>`platform_packages_apps_Updater` — `https://github.com/GrapheneOS/platform_packages_apps_Updater`</li><li>`device_google_laguna-kernels_6.6` — `https://github.com/GrapheneOS/device_google_laguna-kernels_6.6`</li><li>`platform_system_sepolicy` — `https://github.com/GrapheneOS/platform_system_sepolicy`</li></ul></li><li>The default list is stored in `res/values/config.xml` as a string-array resource. User modifications are persisted in SharedPreferences as a JSON array.</li><li>Each repository entry has fields: `name` (string), `url` (HTTPS URL), `branch` (string, default `main`), `enabled` (boolean, default `true`).</li><li>The build server uses the repository list as the manifest overlay — overriding remote URLs in the repo manifest with user-configured values. This allows users to point to their own forks.</li><li>Repository URLs must be validated: only `https://` URLs are accepted (no `http://`, no `file://`, no `ssh://` from the app — SSH is configured server-side only).</li><li>A "Reset to Defaults" button restores the pre-populated repository list.</li></ul> |

## 11. Motorola Edge 30 (dubai) Device Support — Device Port

| Item | Detail |
|---|---|
| **Module / Component** | device tree, kernel, vendor, build system |
| **Interface** | BoardConfig, device.mk, kernel defconfig, SELinux policy |
| **Platform** | Motorola Edge 30 (codename: `dubai`, SoC: Snapdragon 778G+) |
| **Requirements** | <ul><li>Port the custom ROM to the Motorola Edge 30 (codename `dubai`, model XT2203-1) using **LineageOS device sources** as the base for the device tree, kernel, and vendor blobs.</li><li>**Device tree:** Clone and adapt `android_device_motorola_dubai` and `android_device_motorola_sm7325-common` from LineageOS (`lineage-23.2` branch). Remove LineageOS SDK dependencies (lineage-sdk, vendor/lineage). Replace `lineage_dubai` lunch target with `dubai` (AOSP-compatible).</li><li>**Kernel:** Use `android_kernel_motorola_sm7325` (Linux 5.4) from LineageOS. Kernel is built from source via standard AOSP kernel build (not Kleaf/Bazel). Defconfig: `vendor/dubai_defconfig`. Must support F2FS, dm-verity, AVB, OverlayFS.</li><li>**Vendor blobs:** Extract from a running LineageOS device via `extract-files.sh` or from a LineageOS installable ZIP. Blobs placed in `vendor/motorola/dubai/`. Critical blobs: Qualcomm firmware (adsp, cdsp, slpi, modem, venus), display calibration, fingerprint HAL, camera libraries, audio DSP, NFC firmware.</li><li>**Signing:** Generate device-specific signing keys (9 release keys + AVB + SSH ed25519). All keys stored in `~/keys/dubai/` on an encrypted volume. Keys include the GrapheneOS-recommended `gmscompat_lib` and `nfc` keys.</li><li>**Partitions:** A/B partition scheme with dynamic super partition containing system, vendor, product, system_ext, and odm. Boot, vendor_boot, dtbo, and vbmeta are A/B static partitions.</li><li>**Verified Boot (AVB):** Custom AVB keys must be enrolled. vbmeta, boot, vendor_boot signed with SHA256_RSA4096. Device will show yellow "custom OS" warning — this is expected.</li><li>**SELinux:** All domains must be enforcing. LineageOS may ship permissive device-specific domains — these must be made enforcing with proper policy rules.</li><li>**Build targets:** `dubai-userdebug` (dev), `dubai-user` (release), `dubai-eng` (engineering). Build command: `source build/envsetup.sh && lunch dubai-userdebug && m target-files-package`.</li><li>**Flash procedure:** Fastboot flash (boot, vendor_boot, dtbo, vbmeta, super) or OTA sideload via recovery. Bootloader unlock required (`fastboot oem unlock`). See `scripts/flash-dubai.sh`.</li><li>**Debugging:** Debug scripts in `scripts/` directory: `debug-setup.sh` (ADB/logcat configuration), `test-smoke.sh` (post-flash verification), `capture-logs.sh` (log collection). See `scripts/build-dubai.sh` for full build pipeline.</li><li>All 10 existing feature requirements (battery indicator, nav bar, reset PIN, boot animation, updater, reset finger, Magisk, remove Info/Auditor, git integration, repo list) must also work on the Edge 30 — not only on Pixel 10.</li></ul> |

## Traceability Matrix

| Req # | Feature | Depends On |
|---|---|---|
| 1 | LineageOS Battery Indicator | — |
| 2 | Navigation Bar Hide Option | — |
| 3 | Reset After X Failed PIN Attempts | — |
| 4 | Configurable Custom Boot Animation | — |
| 5 | Source-Building Updater App | — |
| 6 | Configurable Reset Finger | — |
| 7 | Magisk Compiled Inside Kernel / Secure Boot | 5 (OTA re-build + signing) |
| 8 | Remove Info App and Auditor | — |
| 9 | Updater Git Integration | 5 (updater app) |
| 10 | Configurable Repository List | 5 (updater app), 9 (git integration) |
| 11 | Motorola Edge 30 (dubai) Device Support | 7 (Magisk/signing), 8 (remove apps) |
