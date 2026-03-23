# GrapheneOS Custom ROM

Custom GrapheneOS build for **Google Pixel 10** (`frankel`) and **Motorola Edge 30** (`dubai`) with additional features ported from LineageOS and new security/usability enhancements.

---

## Features

| # | Feature | Category |
|---|---------|----------|
| 1 | LineageOS circle battery indicator | Quality of Life |
| 2 | Navigation bar hide option | Quality of Life |
| 3 | Factory reset after X failed PIN attempts | Security |
| 4 | Configurable custom boot animation | Security |
| 5 | Source-building updater app | Trust |
| 6 | Configurable reset finger (fingerprint triggers wipe) | Security |
| 7 | Magisk compiled inside kernel + secure boot signing | Root / Security |
| 8 | Remove Info app and Auditor | Cleanup |
| 9 | Updater Git integration (source retrieval) | Trust |
| 10 | Configurable repository list | Trust |
| 11 | Motorola Edge 30 (dubai) device port | Device Support |

---

## Repository Structure

```
.
├── docker/                          # Docker build environment
│   ├── Dockerfile                   #   Debian Trixie + AOSP deps
│   ├── docker-build.sh              #   Build the image
│   ├── docker-run.sh                #   Run the container (build/sync/shell)
│   └── README.md                    #   Docker usage docs
├── Documentation/
│   ├── BUILD_GUIDE.md               # Step-by-step build guide (WSL + Docker)
│   ├── BUILD_SCRIPTS.md             # Detailed reference for all build scripts
│   ├── LINEAGEOS_CHANGES.md         # LineageOS code analysis for porting
│   ├── REPOS_TO_FORK.md             # Which repos to fork and why
│   ├── UPDATER_DEV_GUIDE.md         # Updater app development guide
│   ├── Requirements/
│   │   └── requirements.md          # All feature requirements (10 reqs)
│   └── ToDo/                        # Per-feature task checklists
├── grapheneos/                      # GrapheneOS upstream submodules
│   ├── platform_manifest/           #   Repo manifest
│   ├── platform_frameworks_base/    #   Core framework + SystemUI
│   ├── platform_packages_apps_Settings/  # Settings app
│   ├── platform_packages_apps_Updater/   # OTA updater
│   ├── device_google_laguna-kernels_6.6/ # Pixel 10 kernel prebuilts
│   └── platform_system_sepolicy/    #   SELinux policy
├── lineageos/                       # LineageOS reference submodules
│   ├── android_frameworks_base/     #   Framework (for diffing/porting)
│   └── android_packages_apps_Settings/   # Settings (for diffing/porting)
├── tools/                           # Build tools (signing, Magisk, keys)
│   ├── generate-keys.sh             #   Generate AVB + release signing keys
│   ├── generate-extra-keys.sh       #   Generate additional keys (nfc, gmscompat)
│   ├── sign-build.sh                #   Sign build with custom AVB keys
│   ├── build-magisk.sh              #   Compile Magisk into kernel image
│   └── full-build.sh                #   Full pipeline: build → Magisk → sign
├── scripts/                         # Device interaction & testing scripts
│   ├── setup-dubai.sh               #   Clone & adapt LineageOS device tree
│   ├── build-dubai.sh               #   Build orchestrator for Edge 30
│   ├── flash-dubai.sh               #   Flash to device via fastboot/OTA
│   ├── debug-setup.sh               #   Configure ADB/logcat debugging
│   ├── test-smoke.sh                #   Post-flash smoke tests
│   └── capture-logs.sh              #   Capture logcat/dmesg/bugreport
├── updater/                         # Custom updater app (subrepo)
│   ├── src/.../BuildServerClient.java  # Build server API client
│   └── src/.../RepoConfig.java      #   Configurable repository list model
└── .github/instructions/            # Copilot coding instructions
```

---

## Quick Start

### Prerequisites

- Windows 10/11 with WSL 2 (Debian Trixie)
- 32 GB RAM, 500 GB free disk
- Docker installed inside WSL

### Build the Docker image

```bash
wsl -d Debian
cd /mnt/c/Users/<USER>/Documents/Android
docker build -t grapheneos-build:latest docker/
```

### Initialize and build

```bash
# Create source tree on WSL native filesystem
mkdir -p ~/grapheneos

# Interactive shell in build container
GRAPHENEOS_SRC=~/grapheneos ./docker/docker-run.sh

# Inside container:
repo init -u https://github.com/<YOUR_ORG>/platform_manifest.git -b <branch>
repo sync -c -j$(nproc) --force-sync --no-clone-bundle --no-tags
source build/envsetup.sh
lunch frankel-userdebug
m -j$(nproc)
```

See [Documentation/BUILD_GUIDE.md](Documentation/BUILD_GUIDE.md) for the complete step-by-step guide.

---

## Build Environment

| Component | Version |
|-----------|---------|
| Base image | Debian Trixie (slim) |
| JDK | OpenJDK 21 |
| Python | 3.13 |
| Git | 2.47 |
| Kernel | Linux 6.6 LTS (Pixel 10) |
| Android | API 36 |

---

## Target Devices

| Property | Pixel 10 | Edge 30 |
|----------|----------|--------|
| Device | Google Pixel 10 | Motorola Edge 30 |
| Codename | `frankel` | `dubai` |
| Platform | `laguna` | `sm7325` |
| Kernel | 6.6 LTS | 5.4 |
| SoC | Google Tensor G6 | Qualcomm Snapdragon 778G+ |
| Source | GrapheneOS upstream | LineageOS port |
| Model | — | XT2203-1 |

---

## Documentation

| Document | Description |
|----------|-------------|
| [BUILD_GUIDE.md](Documentation/BUILD_GUIDE.md) | Complete build guide with WSL + Docker |
| [Requirements](Documentation/Requirements/requirements.md) | Feature requirements and traceability |
| [REPOS_TO_FORK.md](Documentation/REPOS_TO_FORK.md) | Repository fork plan |
| [LINEAGEOS_CHANGES.md](Documentation/LINEAGEOS_CHANGES.md) | LineageOS code analysis |
| [BUILD_SCRIPTS.md](Documentation/BUILD_SCRIPTS.md) | Detailed build scripts reference |
| [DEVICE_TREE.md](Documentation/DEVICE_TREE.md) | Edge 30 (dubai) device tree reference |
| [UPDATER_DEV_GUIDE.md](Documentation/UPDATER_DEV_GUIDE.md) | Updater app development guide |
| [dubai-device-port.md](Documentation/ToDo/dubai-device-port.md) | Edge 30 port task checklist |

---

## Development Workflow

1. **Requirements** — update `Documentation/Requirements/requirements.md`
2. **Todo** — create `Documentation/ToDo/<feature>.md`
3. **Code** — modify the relevant submodule(s)
4. **Build** — `./docker/docker-run.sh build` (or `module <name>`)
5. **Flash** — `fastboot flashall` from PowerShell
6. **Verify** — check logcat, test feature, verify SELinux
7. **Document** — update `CHANGE_LOG.md` and `PROJECT_DOC.md`
8. **Commit** — Conventional Commits format, never push directly

See [.github/instructions/](/.github/instructions/) for detailed Copilot coding instructions.

---

## License

GrapheneOS is licensed under the same terms as AOSP. Custom modifications in this repository follow the same license.
