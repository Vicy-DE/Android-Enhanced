# Repositories to Fork — GrapheneOS Pixel 10 Mod

**Created:** 2026-03-22
**Target device:** Pixel 10 (GrapheneOS)

---

## Overview

GrapheneOS builds on AOSP with hardened security. To mod it, fork the GrapheneOS repos (not upstream AOSP) to preserve their security patches. Each feature touches specific repos listed below.

---

## 1. Manifest (required)

| Repo | Source | Purpose |
|------|--------|---------|
| `platform_manifest` | `https://github.com/GrapheneOS/platform_manifest` | Repo manifest — points to all other repos. Update remote URLs to point forks at your org. |

---

## 2. Framework & System UI

| Repo | Source | Required For |
|------|--------|-------------|
| `platform_frameworks_base` | `https://github.com/GrapheneOS/platform_frameworks_base` | Battery indicator (SystemUI), navigation bar hide option, boot animation customization, factory reset on failed PIN |
| `platform_packages_apps_Settings` | `https://github.com/GrapheneOS/platform_packages_apps_Settings` | UI toggles for all custom features (battery style, nav bar visibility, max PIN attempts, boot animation picker) |

---

## 3. Updater App

| Repo | Source | Required For |
|------|--------|-------------|
| `platform_packages_apps_Updater` | `https://github.com/GrapheneOS/platform_packages_apps_Updater` | Source-building updater — heavy modification or full replacement needed |

> **Note:** GrapheneOS may use their own updater app repo. If the updater is a standalone app outside the platform tree, fork that instead. Alternatively, create a new app repo if building the updater from scratch.

---

## 4. Device Tree & Kernel (Pixel 10)

| Repo | Source | Required For |
|------|--------|-------------|
| `device_google_frankel` | `https://github.com/GrapheneOS/device_google_frankel` | Device tree — BoardConfig, sepolicy, init scripts. Needed for custom properties and SELinux policy for new features. |
| `device_google_frankel-kernel` | `https://github.com/GrapheneOS/device_google_frankel-kernel` | Prebuilt kernel / kernel source. Needed if any feature requires kernel-level changes. |
| `kernel_common` (or `kernel_google_tensor`) | `https://github.com/GrapheneOS/kernel_common` | Kernel source — only if kernel modifications are needed (unlikely for these features). |
| `vendor_google_frankel` | Vendor blob extraction or GrapheneOS vendor repo | Proprietary blobs, firmware. Usually not modified but needed for builds. |

> **Note:** Replace `frankel` with the actual Pixel 10 codename. Verify against GrapheneOS releases page.

---

## 5. Build System

| Repo | Source | Required For |
|------|--------|-------------|
| `platform_build` | `https://github.com/GrapheneOS/platform_build` | Build system — only fork if modifying signing, OTA generation, or build targets |
| `platform_build_soong` | `https://github.com/GrapheneOS/platform_build_soong` | Soong build system — only if adding new module types or build rules |

> **Note:** Usually not needed. Only fork if custom build logic is required.

---

## 6. SELinux Policy

| Repo | Source | Required For |
|------|--------|-------------|
| `platform_system_sepolicy` | `https://github.com/GrapheneOS/platform_system_sepolicy` | Base SELinux policy — fork if new features require policy additions beyond device-tree overlays |

---

## 7. Boot Animation

| Repo | Source | Required For |
|------|--------|-------------|
| `platform_frameworks_base` (cmds/bootanimation) | Already forked in §2 | Boot animation player binary — modify to support configurable paths |

---

## Feature → Repo Mapping

| Feature | Repos Needed |
|---------|-------------|
| LineageOS battery indicator | `platform_frameworks_base`, `platform_packages_apps_Settings` |
| Navigation bar hide option | `platform_frameworks_base`, `platform_packages_apps_Settings` |
| Reset after X failed PINs | `platform_frameworks_base`, `platform_packages_apps_Settings`, `device_google_frankel` (sepolicy) |
| Configurable boot animation | `platform_frameworks_base`, `platform_packages_apps_Settings`, `device_google_frankel` (sepolicy for file access) |
| Source-building updater | `platform_packages_apps_Updater` (or new repo), `platform_packages_apps_Settings`, `device_google_frankel` (sepolicy) |

---

## Minimum Fork Set

For all planned features, the **minimum repos to fork** are:

1. **`platform_manifest`** — manifest with your org's remotes
2. **`platform_frameworks_base`** — core framework + SystemUI + bootanimation
3. **`platform_packages_apps_Settings`** — settings UI for all features
4. **`platform_packages_apps_Updater`** — updater app (or new repo)
5. **`device_google_frankel`** — device tree + sepolicy overlays
6. **`device_google_frankel-kernel`** — prebuilt kernel (for builds)

All other repos can be synced directly from GrapheneOS upstream without forking.

---

## Workflow

```
1. Fork repos listed above to your GitHub organization
2. Update platform_manifest to point forked repos at your org
3. repo init -u https://github.com/<YOUR_ORG>/platform_manifest.git -b <branch>
4. repo sync
5. Make changes in forked repos
6. Build, flash, test on Pixel 10
7. To pull upstream GrapheneOS updates:
   git remote add upstream https://github.com/GrapheneOS/<repo>.git
   git fetch upstream
   git merge upstream/<branch>
```
