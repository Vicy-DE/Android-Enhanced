# Build Guide — GrapheneOS Mod (Docker on WSL)

**Created:** 2026-03-22
**Host:** Windows 11 + WSL 2 (Debian Trixie)
**Target device:** Pixel 10 (codename: `frankel`)

---

## Prerequisites

| Requirement | Minimum |
|-------------|---------|
| Windows 10/11 with WSL 2 | Kernel 5.15+ |
| RAM | 32 GB (16 GB absolute minimum) |
| Disk (WSL vhdx) | 500 GB free |
| CPU | 8+ cores recommended |
| Docker | Installed inside WSL |

---

## Step 1 — Start WSL

Open PowerShell and enter WSL:

```powershell
wsl -d Debian
```

All subsequent commands run inside WSL unless noted otherwise.

---

## Step 2 — Install Docker (one-time)

```bash
sudo apt-get update
sudo apt-get install -y docker.io docker-buildx
sudo usermod -aG docker $USER
```

Start the Docker daemon (WSL does not use systemd by default):

```bash
sudo dockerd &
```

Verify:

```bash
docker info | head -5
```

---

## Step 3 — Build the Docker Image

From the project root (the repo cloned on Windows, accessible via `/mnt/c/...`):

```bash
cd /mnt/c/Users/<USER>/Documents/Android
docker build -t grapheneos-build:latest docker/
```

Or use the helper script:

```bash
./docker/docker-build.sh
```

The image includes:
- Debian Trixie (slim)
- OpenJDK 21 (AOSP requirement)
- All AOSP build dependencies (gcc, flex, bison, etc.)
- Python 3, Git, git-lfs
- Google `repo` tool
- ccache (preconfigured, 50 GB max)
- Non-root `builder` user

---

## Step 4 — Initialize the Source Tree

Create a workspace on the WSL native filesystem (not `/mnt/c/`, for performance):

```bash
mkdir -p ~/grapheneos && cd ~/grapheneos
```

Initialize and sync the GrapheneOS source:

```bash
docker run --rm -it \
    -v ~/grapheneos:/src \
    --network host \
    grapheneos-build:latest \
    -c "repo init -u https://github.com/<YOUR_ORG>/platform_manifest.git -b <branch> && repo sync -c -j$(nproc) --force-sync --no-clone-bundle --no-tags"
```

Or use the script:

```bash
GRAPHENEOS_SRC=~/grapheneos ./docker/docker-run.sh sync
```

> **Important:** Always use the WSL native filesystem (`~/grapheneos`) for the source tree, not the Windows mount (`/mnt/c/...`). I/O on `/mnt/c/` is orders of magnitude slower and will make builds impractical.

---

## Step 5 — Build the Full OS

```bash
docker run --rm -it \
    -v ~/grapheneos:/src \
    --network host \
    grapheneos-build:latest \
    -c "source build/envsetup.sh && lunch frankel-userdebug && m -j$(nproc)"
```

Or use the script:

```bash
GRAPHENEOS_SRC=~/grapheneos ./docker/docker-run.sh build
```

### Build Targets

| Target | Use Case |
|--------|----------|
| `frankel-userdebug` | Development: root via `adb root`, logcat access |
| `frankel-user` | Release: locked down, signed with release keys |
| `frankel-eng` | Engineering: all debug tools, no optimization |

### Build Outputs

| Artifact | Path |
|----------|------|
| System image | `out/target/product/frankel/system.img` |
| Boot image | `out/target/product/frankel/boot.img` |
| Vendor image | `out/target/product/frankel/vendor.img` |
| Full OTA | `out/target/product/frankel/full_ota.zip` |

---

## Step 6 — Build a Single Module

To rebuild only a specific module (faster for iterative development):

```bash
GRAPHENEOS_SRC=~/grapheneos ./docker/docker-run.sh module SystemUI
GRAPHENEOS_SRC=~/grapheneos ./docker/docker-run.sh module Settings
GRAPHENEOS_SRC=~/grapheneos ./docker/docker-run.sh module Updater
```

---

## Step 7 — Generate Signing Keys (one-time)

Use the key generation script. Store keys on an encrypted volume — **never in the source tree**.

```bash
# Generate all release + AVB keys
./tools/generate-keys.sh ~/keys/grapheneos-mod
```

This creates:
- 7 release keys (`releasekey`, `platform`, `shared`, `media`, `networkstack`, `sdk_sandbox`, `bluetooth`)
- 1 AVB key (`avb.pem` + `avb_pkmd.bin`)

---

## Step 8 — Compile Magisk Into Kernel

Magisk is compiled from source and embedded directly into the boot image ramdisk:

```bash
# Compile Magisk and patch boot.img
MAGISK_VERSION=v28.1 ./tools/build-magisk.sh out/target/product/frankel/boot.img
```

This step:
1. Clones Magisk source at the pinned version
2. Compiles `magiskinit`, `magiskboot`, `magiskpolicy`, `su` from source
3. Unpacks `boot.img` ramdisk
4. Replaces `/init` with `magiskinit`
5. Adds `magiskpolicy` to `overlay.d/sbin/`
6. Repacks `boot.img` with Magisk embedded

---

## Step 9 — Sign Build (Secure Boot / AVB)

After building and embedding Magisk, sign the entire system with custom AVB keys:

```bash
# Sign with custom AVB + release keys
KEYS_DIR=~/keys/grapheneos-mod ./tools/sign-build.sh out/dist
```

This performs:
1. `sign_target_files_apks` — re-signs all APKs and partitions with custom keys, including AVB (vbmeta, boot, system, vendor) with SHA256_RSA4096
2. `ota_from_target_files` — generates a signed OTA ZIP
3. Verification — checks vbmeta signature with `avbtool`

**Outputs:**
- `out/dist/signed-target_files.zip` — signed target files archive
- `out/dist/signed-ota.zip` — signed OTA package for sideloading

---

## Step 10 — Full Pipeline (automated)

Use `full-build.sh` to run the entire pipeline in one command:

```bash
# Inside Docker container with keys mounted:
docker run --rm -it \
    --user $(id -u):$(id -g) \
    -v ~/grapheneos:/src \
    -v ~/keys/grapheneos-mod:/keys:ro \
    --network host \
    grapheneos-build:latest \
    -c "KEYS_DIR=/keys MAGISK_VERSION=v28.1 ./tools/full-build.sh"
```

Pipeline order: `repo sync` → `lunch` → `m dist` → `build-magisk.sh` → `sign-build.sh` → signed OTA

Skip options: `SKIP_SYNC=1` (already synced), `SKIP_MAGISK=1` (vanilla build without root)

---

## Step 11 — Flash to Device

From the WSL host (with USB passthrough or from PowerShell):

```bash
# Sideload signed OTA (recommended)
adb sideload out/dist/signed-ota.zip

# Or fastboot flash individual images
cd out/target/product/frankel
fastboot flashall -w    # -w wipes userdata (first flash only)
```

Or selectively:

```bash
fastboot flash boot boot.img
fastboot flash system system.img
fastboot reboot
```

---

## Important Notes

### UID Mapping
Docker containers use `--user $(id -u):$(id -g)` to match the WSL user's UID/GID. This prevents permission issues when the source tree is bind-mounted.

### Private Key Security
- Signing keys (`KEYS_DIR`) are mounted **read-only** (`:ro`) into the container
- Keys must never be stored in the source tree or Docker image
- The updater app stores only the **public** verification key, never private keys
- For production: use password-protected keys or an HSM

### Magisk + Secure Boot Trade-off
Embedding Magisk changes the boot image hash, breaking GrapheneOS's stock verified boot chain. Custom AVB keys are **required** — the device will boot with a yellow "custom OS" warning after enrollment of custom AVB public key.

> **Note:** USB passthrough from WSL requires `usbipd-win` or running `fastboot` from PowerShell with the images copied out.

---

## Step 9 — Verify on Device

```bash
adb logcat -b all | tee logcat-$(date +%Y%m%d).txt
```

Check for:
- Successful boot to lock screen
- No SELinux denials: `adb shell dmesg | grep -i denied`
- Feature functionality (battery indicator, nav bar, etc.)

---

## Step 10 — ccache for Faster Rebuilds

ccache is enabled by default in the Docker image. The cache is stored at `~/grapheneos/.ccache` and persists across container runs.

```bash
# Check cache stats inside container
ccache -s
```

---

## Removing Info App and Auditor

GrapheneOS ships the Info app (`external/Info`) and Auditor (`external/Auditor`). To remove them from the build:

1. **Edit the manifest** (`platform_manifest/default.xml`): comment out or remove the project entries:
   ```xml
   <!-- REMOVED: Info app and Auditor -->
   <!-- <project path="external/Auditor" name="platform_external_Auditor" remote="grapheneos" clone-depth="1"/> -->
   <!-- <project path="external/Info" name="platform_external_Info" groups="pdk-fs" remote="grapheneos" clone-depth="1"/> -->
   ```

2. **Remove from product makefiles**: search the device tree and product config for `Auditor` and `Info` in `PRODUCT_PACKAGES`:
   ```bash
   grep -r 'Auditor\|Info' device/google/ vendor/google/ --include='*.mk'
   ```
   Remove or comment out the matching `PRODUCT_PACKAGES` lines.

3. **Rebuild**: `m -j$(nproc)` — the apps will no longer be included in the system image.

---

## Troubleshooting

| Problem | Solution |
|---------|----------|
| Docker daemon not running | `sudo dockerd &` |
| Ninja OOM | Reduce parallelism: `m -j4` or add swap |
| Repo sync fails | `repo sync -c -j4 --force-sync` with fewer threads |
| Slow I/O | Move source to WSL native fs (`~/`), not `/mnt/c/` |
| USB not visible in WSL | Use `usbipd-win` or flash from PowerShell |

---

## Quick Reference

```bash
# Start WSL
wsl -d Debian

# Start Docker
sudo dockerd &

# Build image (one-time)
docker build -t grapheneos-build:latest /mnt/c/Users/<USER>/Documents/Android/docker/

# Init source
mkdir -p ~/grapheneos
docker run --rm -it -v ~/grapheneos:/src --network host grapheneos-build:latest

# Full build
GRAPHENEOS_SRC=~/grapheneos ./docker/docker-run.sh build

# Module build
GRAPHENEOS_SRC=~/grapheneos ./docker/docker-run.sh module SystemUI

# Interactive shell
GRAPHENEOS_SRC=~/grapheneos ./docker/docker-run.sh
```
