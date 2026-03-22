# Build Scripts Reference — GrapheneOS Mod

**Created:** 2026-03-22
**Target device:** Pixel 10 (codename: `frankel`, platform: `laguna`)

---

## Overview

The build system uses Docker to provide a reproducible environment. All build, signing, and Magisk integration scripts are designed to run **inside the Docker container** or on the WSL host.

```
Build Pipeline:
  repo sync → m dist → build-magisk.sh → sign-build.sh → signed OTA
       ↑                                        ↑
  docker-run.sh sync              tools/full-build.sh (orchestrates all)
```

---

## Directory Layout

| Directory | Contents |
|-----------|----------|
| `docker/` | Docker image & container management |
| `tools/` | Build tools — signing, Magisk, key generation |
| `scripts/` | Device interaction — flashing, testing, log capture |

---

## Docker Scripts (`docker/`)

### `docker/Dockerfile`

**Purpose:** Defines the Docker image for the AOSP build environment.

| Item | Value |
|------|-------|
| Base image | `debian:trixie-slim` |
| JDK | OpenJDK 21 (headless) |
| Python | 3.13 |
| Git | 2.47+ with LFS |
| Repo tool | Google `repo` via `urllib.request.urlretrieve` |
| ccache | Enabled, 50 GB max, stored at `/src/.ccache` |
| Build user | `builder` (non-root, passwordless sudo) |
| Working dir | `/src` (bind-mounted from host) |

**AOSP packages installed:**
`bc`, `bison`, `build-essential`, `ccache`, `flex`, `g++-multilib`, `gcc-multilib`, `git`, `git-lfs`, `gnupg`, `gperf`, `imagemagick`, `libelf-dev`, `lz4`, `libncurses-dev`, `libssl-dev`, `libxml2`, `libxml2-utils`, `lzop`, `pngcrush`, `rsync`, `squashfs-tools`, `xsltproc`, `zip`, `unzip`, `zlib1g-dev`, `python3`, `python3-pip`, `openjdk-21-jdk-headless`, `ca-certificates`, `procps`, `sudo`, `fontconfig`

**Build command:**

```bash
docker build -t grapheneos-build:latest docker/
```

---

### `docker/docker-build.sh`

**Purpose:** Convenience wrapper to build the Docker image.

| Item | Value |
|------|-------|
| Language | Bash |
| Output image | `grapheneos-build:latest` |
| Context dir | `docker/` (same dir as Dockerfile) |

**Usage:**

```bash
./docker/docker-build.sh
```

**What it does:**
1. Resolves its own directory (`SCRIPT_DIR`)
2. Runs `docker build -t grapheneos-build:latest $SCRIPT_DIR`
3. Prints confirmation on success

---

### `docker/docker-run.sh`

**Purpose:** Launch the Docker container in different modes.

| Item | Value |
|------|-------|
| Language | Bash |
| Source mount | `$GRAPHENEOS_SRC` (default: `~/grapheneos`) → `/src` |
| Network | `--network host` |
| Container | `--rm -it` (interactive, auto-remove) |

**Modes:**

| Command | Effect |
|---------|--------|
| `./docker/docker-run.sh` | Interactive bash shell at `/src` |
| `./docker/docker-run.sh build` | `source build/envsetup.sh && lunch frankel-userdebug && m -j$(nproc)` |
| `./docker/docker-run.sh sync` | `repo sync -c -j$(nproc) --force-sync --no-clone-bundle --no-tags` |
| `./docker/docker-run.sh module <name>` | `source build/envsetup.sh && lunch frankel-userdebug && m <name> -j$(nproc)` |
| `./docker/docker-run.sh <custom>` | Runs arbitrary command string |

**Flow:**

```
1. Check if grapheneos-build:latest image exists
   → If not, call docker-build.sh to build it
2. Parse $CMD argument
3. docker run --rm -it -v $SRC_DIR:/src --network host grapheneos-build:latest [-c "$CMD"]
```

**Environment variables:**

| Variable | Default | Purpose |
|----------|---------|---------|
| `GRAPHENEOS_SRC` | `~/grapheneos` | Host path to AOSP source tree |

---

## Build Tools (`tools/`)

### `tools/generate-keys.sh`

**Purpose:** Generate Android signing keys (release keys + AVB key).

| Item | Value |
|------|-------|
| Language | Bash |
| Arguments | `<output-dir>` (required) |
| Dependencies | `openssl` |
| Optional | `avbtool` (for AVB public key extraction) |

**Generated keys:**

| Key | Files | Purpose |
|-----|-------|---------|
| `releasekey` | `.pk8`, `.x509.pem` | Default APK signing key |
| `platform` | `.pk8`, `.x509.pem` | Platform (system) apps |
| `shared` | `.pk8`, `.x509.pem` | Shared UID apps |
| `media` | `.pk8`, `.x509.pem` | Media/download framework |
| `networkstack` | `.pk8`, `.x509.pem` | Network stack module |
| `sdk_sandbox` | `.pk8`, `.x509.pem` | SDK sandbox |
| `bluetooth` | `.pk8`, `.x509.pem` | Bluetooth stack |
| `avb` | `.pem` | Android Verified Boot signing |
| `avb_pkmd` | `.bin` | AVB public key metadata (if avbtool available) |

**Flow:**

```
1. Create output directory
2. For each release key:
   a. Skip if already exists
   b. openssl genrsa 4096 → openssl pkcs8 (private key .pk8)
   c. openssl req -new -x509 (self-signed certificate .x509.pem)
3. Generate AVB key:
   a. openssl genrsa → avb.pem
   b. If avbtool available: extract public key → avb_pkmd.bin
4. Print summary
```

**Security notes:**
- Keys are generated with empty password for automated builds
- For production: use password-protected keys and supply password at sign time
- Store output directory on encrypted volume or HSM
- Never commit keys to source control

**Usage:**

```bash
./tools/generate-keys.sh ~/keys/grapheneos-mod
```

---

### `tools/sign-build.sh`

**Purpose:** Sign a completed AOSP build with custom AVB + release keys.

| Item | Value |
|------|-------|
| Language | Bash |
| Arguments | `[dist-dir]` (optional, default: `out/dist`) |
| Environment | `KEYS_DIR` (required) — path to signing keys |
| Dependencies | AOSP `sign_target_files_apks`, `ota_from_target_files`, `avbtool` |
| Must run inside | AOSP source tree (after `source build/envsetup.sh`) |

**Steps:**

| Step | Tool | Input | Output |
|------|------|-------|--------|
| 1 | `sign_target_files_apks` | `*-target_files-*.zip` | `signed-target_files.zip` |
| 2 | `ota_from_target_files` | `signed-target_files.zip` | `signed-ota.zip` |
| 3 | `avbtool verify_image` | `signed-target_files.zip` | Verification result |

**AVB signing flags:**

| Partition | Key | Algorithm |
|-----------|-----|-----------|
| vbmeta | `avb.pem` | SHA256_RSA4096 |
| boot | `avb.pem` | SHA256_RSA4096 |
| system | `avb.pem` | SHA256_RSA4096 |
| vendor | `avb.pem` | SHA256_RSA4096 |

**Flow:**

```
1. Validate all key files exist ($KEYS_DIR/*.pk8, *.x509.pem, avb.pem)
2. Find *-target_files-*.zip in $DIST_DIR
3. sign_target_files_apks:
   - Resigns all APKs with matching key (platform, shared, media, etc.)
   - Signs vbmeta, boot, system, vendor with AVB key
   → Output: signed-target_files.zip
4. ota_from_target_files:
   - Generates OTA ZIP signed with releasekey
   → Output: signed-ota.zip
5. Verify vbmeta signature with avbtool (if available)
6. Print output paths
```

**Usage:**

```bash
KEYS_DIR=~/keys/grapheneos-mod ./tools/sign-build.sh out/dist
```

---

### `tools/build-magisk.sh`

**Purpose:** Compile Magisk from source and embed into the boot image ramdisk.

| Item | Value |
|------|-------|
| Language | Bash |
| Arguments | `[boot-image]` (optional, default: `out/target/product/frankel/boot.img`) |
| Environment | `MAGISK_VERSION` (optional, default: `v28.1`), `MAGISK_DIR` (optional) |
| Dependencies | Git, Python 3, NDK (provided by AOSP tree), `magiskboot` (compiled from source) |

**Steps:**

| Step | Action | Details |
|------|--------|---------|
| 1 | Clone/update Magisk source | `git clone --branch $MAGISK_VERSION` at `external/magisk/` |
| 2 | Compile native binaries | `python3 build.py -r native` → magiskinit, magiskboot, magiskpolicy, su |
| 3 | Locate arm64 binaries | Searches `native/out/arm64-v8a/` |
| 4 | Patch boot image | `magiskboot unpack/cpio/repack` — replaces `/init` with `magiskinit` |

**Boot image patching detail:**

```
magiskboot unpack boot.img
  → kernel, ramdisk.cpio, dtb, etc.

magiskboot cpio ramdisk.cpio \
  "add 0750 init magiskinit"           ← replace init with magiskinit
  "mkdir 0750 overlay.d"               ← Magisk overlay directory
  "mkdir 0750 overlay.d/sbin"          ← Magisk binaries directory
  "add 0755 overlay.d/sbin/magiskpolicy magiskpolicy"  ← SELinux policy patcher

magiskboot repack boot.img patched-boot.img
  → patched boot image with Magisk embedded
```

**Usage:**

```bash
MAGISK_VERSION=v28.1 ./tools/build-magisk.sh out/target/product/frankel/boot.img
```

---

### `tools/full-build.sh`

**Purpose:** Orchestrates the complete build pipeline from sync to signed OTA.

| Item | Value |
|------|-------|
| Language | Bash |
| Environment (required) | `KEYS_DIR` — signing keys path |
| Environment (optional) | `MAGISK_VERSION`, `DEVICE`, `JOBS`, `SKIP_SYNC`, `SKIP_MAGISK`, `DIST_DIR` |

**Environment variables:**

| Variable | Default | Purpose |
|----------|---------|---------|
| `KEYS_DIR` | (required) | Signing keys from `generate-keys.sh` |
| `MAGISK_VERSION` | `v28.1` | Magisk version tag to compile |
| `DEVICE` | `frankel` | Device codename |
| `JOBS` | `$(nproc)` | Parallel build jobs |
| `SKIP_SYNC` | `0` | Set to `1` to skip repo sync |
| `SKIP_MAGISK` | `0` | Set to `1` to skip Magisk integration |
| `DIST_DIR` | `out/dist` | Distribution output directory |

**Pipeline (7 steps):**

```
Step 1: repo sync -c -j$JOBS --force-sync
Step 2: source build/envsetup.sh && lunch frankel-userdebug
Step 3: m dist DIST_DIR=$DIST_DIR -j$JOBS
Step 4: build-magisk.sh → patch boot.img → rebuild dist
Step 5: sign_target_files_apks (via sign-build.sh)
Step 6: ota_from_target_files (via sign-build.sh)
Step 7: Print verification summary with build duration
```

**Usage:**

```bash
# Inside Docker container:
KEYS_DIR=/keys MAGISK_VERSION=v28.1 ./tools/full-build.sh

# Skip sync (already synced):
KEYS_DIR=/keys SKIP_SYNC=1 ./tools/full-build.sh

# Skip Magisk (vanilla build):
KEYS_DIR=/keys SKIP_MAGISK=1 ./tools/full-build.sh

# From WSL host via Docker:
docker run --rm -it \
    -v ~/grapheneos:/src \
    -v ~/keys:/keys:ro \
    --network host \
    grapheneos-build:latest \
    -c "KEYS_DIR=/keys ./tools/full-build.sh"
```

---

## Complete Build Workflow

### First-time setup

```bash
# 1. Generate signing keys (once, on host)
wsl -d Debian -- bash -c "./tools/generate-keys.sh ~/keys/grapheneos-mod"

# 2. Build Docker image (once)
wsl -d Debian -- bash -c "cd /mnt/c/Users/Layer/Documents/Android && docker build -t grapheneos-build:latest docker/"

# 3. Initialize source tree (once, ~100 GB download)
wsl -d Debian -- bash -c "mkdir -p ~/grapheneos && docker run --rm -it -v ~/grapheneos:/src --network host grapheneos-build:latest -c 'repo init -u https://github.com/<YOUR_ORG>/platform_manifest.git -b main && repo sync -c -j\$(nproc) --force-sync --no-clone-bundle --no-tags'"
```

### Full build with Magisk + signing

```bash
# Copy tools into source tree
wsl -d Debian -- bash -c "cp -r /mnt/c/Users/Layer/Documents/Android/tools ~/grapheneos/tools"

# Run full pipeline in Docker
wsl -d Debian -- bash -c "docker run --rm -it \
    -v ~/grapheneos:/src \
    -v ~/keys/grapheneos-mod:/keys:ro \
    --network host \
    grapheneos-build:latest \
    -c 'KEYS_DIR=/keys MAGISK_VERSION=v28.1 ./tools/full-build.sh'"
```

### Build single module (updater)

```bash
wsl -d Debian -- bash -c "GRAPHENEOS_SRC=~/grapheneos /mnt/c/Users/Layer/Documents/Android/docker/docker-run.sh module Updater"
```

### Flash to device

```bash
# Sideload signed OTA
adb sideload ~/grapheneos/out/dist/signed-ota.zip

# Or fastboot flash individual images
cd ~/grapheneos/out/target/product/frankel
fastboot flash boot boot.img
fastboot flash system system.img
fastboot flash vendor vendor.img
fastboot reboot
```

---

## Script Dependency Graph

```
full-build.sh
├── repo sync (built-in)
├── build/envsetup.sh + lunch (AOSP)
├── m dist (AOSP Soong)
├── build-magisk.sh
│   ├── git clone Magisk source
│   ├── python3 build.py -r native (compile)
│   └── magiskboot unpack/cpio/repack (patch)
└── sign-build.sh
    ├── sign_target_files_apks (AOSP)
    ├── ota_from_target_files (AOSP)
    └── avbtool verify_image (AOSP)

generate-keys.sh (standalone, run once)
├── openssl genrsa + pkcs8 (release keys)
└── openssl genrsa + avbtool (AVB key)

docker-build.sh → docker build
docker-run.sh → docker run (delegates to any of the above)
```
