# Updater App — Development Guide

**Created:** 2026-03-22
**Requirement:** [Req #5 — Source-Building Updater App](../Requirements/requirements.md)
**Base:** Forked from GrapheneOS `platform_packages_apps_Updater`

---

## Overview

The updater app is a privileged Android system app built with AOSP's Soong build system (`Android.bp`). It is **not** a standard Gradle/Android Studio project — it must be built inside the AOSP source tree.

---

## Prerequisites

1. WSL 2 with Debian Trixie
2. Docker image built (`grapheneos-build:latest`)
3. Full GrapheneOS source tree synced in `~/grapheneos`
4. The `updater/` directory symlinked or copied into the AOSP tree

---

## Step 1 — Sync the Source Tree (one-time)

```bash
mkdir -p ~/grapheneos && cd ~/grapheneos

# Start Docker container
docker run --rm -it \
    -v ~/grapheneos:/src \
    --network host \
    grapheneos-build:latest

# Inside container:
repo init -u https://github.com/<YOUR_ORG>/platform_manifest.git -b <branch>
repo sync -c -j$(nproc) --force-sync --no-clone-bundle --no-tags
```

This downloads ~100+ GB of source code. Requires fast internet and ~300 GB disk.

---

## Step 2 — Link the Updater into the Source Tree

The updater must live at `packages/apps/Updater` inside the AOSP tree:

```bash
# From inside ~/grapheneos
rm -rf packages/apps/Updater
ln -s /mnt/c/Users/<USER>/Documents/Android/updater packages/apps/Updater
```

Or copy:

```bash
cp -r /mnt/c/Users/<USER>/Documents/Android/updater packages/apps/Updater
```

---

## Step 3 — Build the Updater Module

```bash
# Inside Docker container with source tree
source build/envsetup.sh
lunch frankel-userdebug
m Updater -j$(nproc)
```

Build output: `out/target/product/frankel/system/priv-app/Updater/Updater.apk`

---

## Step 4 — Push to Device (userdebug builds)

```bash
adb root
adb remount
adb push out/target/product/frankel/system/priv-app/Updater/Updater.apk \
    /system/priv-app/Updater/
adb reboot
```

---

## Step 5 — Test

```bash
# Watch updater logs
adb logcat -s Service:* PeriodicJob:* NotificationHandler:*

# Verify app is installed as system app
adb shell pm path app.seamlessupdate.client

# Check permissions
adb shell dumpsys package app.seamlessupdate.client | grep permission
```

---

## Key Modifications Needed

### Phase 1 — Build Server Client
1. Add build server URL configuration to `Settings.java` and `res/xml/settings.xml`
2. Create `BuildServerClient.java` — API client for the build server
3. Add certificate pinning for the build server in `network_security_config.xml`
4. Show build status in the settings UI (queued / building / ready / failed)

### Phase 2 — Build Trigger
1. Add "Trigger Build" button in the settings UI
2. Implement `POST /api/v1/trigger` call in `BuildServerClient`
3. Add build scheduling (weekly auto-trigger) in `PeriodicJob.java`
4. Show build progress notifications via `NotificationHandler.java`

### Phase 3 — OTA Download & Apply
1. Modify `Service.java` to download OTA from build server instead of `seamlessupdate.app`
2. Keep `RecoverySystem.verifyPackage()` verification
3. Keep `UpdateEngine` application logic
4. Add Magisk re-patching step after OTA (Req #7)

### Phase 4 — Monitoring & Reproducibility
1. Display source manifest SHA and build fingerprint in the UI
2. Show build server logs on failure
3. Implement retry with backoff for network failures
4. Resume partial downloads

---

## Dependencies

| Library | Source | Purpose |
|---------|--------|---------|
| `androidx.appcompat` | AOSP prebuilt | Compatibility support |
| `androidx.preference` | AOSP prebuilt | Settings preferences UI |
| `SettingsLibCategory` | AOSP platform | Settings category styling |
| `SettingsLibCollapsingToolbarBaseActivity` | AOSP platform | Collapsing toolbar |
| `setupcompat` / `setupdesign` | AOSP prebuilt | Setup wizard integration |

No external dependencies need to be added for basic functionality. For build server communication, use `HttpsURLConnection` (already used by the app) — no need for OkHttp or Retrofit.
