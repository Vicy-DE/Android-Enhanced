````instructions
---
applyTo: "**"
---

# Build Guide — GrapheneOS Mod (Pixel 10)

## Tools

| Tool | Install / Path |
|------|----------------|
| repo | `~/bin/repo` or installed via package manager |
| JDK | OpenJDK 21 (AOSP requirement) |
| Python 3 | System PATH |
| Make / Ninja | System PATH (installed by AOSP `build/envsetup.sh`) |
| ADB / Fastboot | `platform-tools/` from Android SDK or AOSP build output |

---

## Architecture

GrapheneOS is an AOSP-based OS. The mod overlays custom features on top of the GrapheneOS source tree.

| Layer | Description | Repo(s) |
|-------|-------------|---------|
| **Framework** | SystemUI, Settings, core Android services | `platform_frameworks_base`, `platform_packages_apps_Settings` |
| **System Apps** | Updater, boot animation player | `platform_packages_apps_Updater`, `platform_frameworks_base` |
| **Device Tree** | Pixel 10 hardware config, kernel, vendor blobs | `device_google_frankel`, `kernel_google_tensor` |
| **Vendor** | Proprietary blobs extracted from factory images | `vendor_google_frankel` |
| **Build System** | Makefiles, Soong blueprints, signing config | `platform_build`, `platform_build_soong` |

---

## 1. Initial Setup

### 1.1 Install dependencies (Debian/Ubuntu)

```bash
sudo apt install -y bc bison build-essential ccache curl flex \
    g++-multilib gcc-multilib git git-lfs gnupg gperf imagemagick \
    lib32readline-dev lib32z1-dev libelf-dev liblz4-tool \
    libncurses5-dev libsdl1.2-dev libssl-dev libxml2 libxml2-utils \
    lzop pngcrush rsync schedtool squashfs-tools xsltproc \
    zip zlib1g-dev python3 python3-pip openjdk-21-jdk
```

### 1.2 Init repo

```bash
mkdir ~/grapheneos && cd ~/grapheneos
repo init -u https://github.com/<YOUR_ORG>/platform_manifest.git -b <branch>
repo sync -c -j$(nproc) --force-sync --no-clone-bundle --no-tags
```

### 1.3 Extract vendor blobs (if building from factory image)

```bash
cd vendor/google/frankel
./extract-files.sh
```

---

## 2. Build

```bash
source build/envsetup.sh
lunch <target>-userdebug    # e.g. frankel-userdebug for Pixel 10
m -j$(nproc)
```

Or for a specific module:

```bash
m SystemUI -j$(nproc)
m Settings -j$(nproc)
```

### Build Outputs

| Artifact | Path |
|----------|------|
| System image | `out/target/product/frankel/system.img` |
| Boot image | `out/target/product/frankel/boot.img` |
| Vendor image | `out/target/product/frankel/vendor.img` |
| Full OTA | `out/target/product/frankel/full_ota.zip` |

---

## 3. Build Targets

| Target | Use Case |
|--------|----------|
| `<device>-userdebug` | Development: root via `adb root`, logcat access |
| `<device>-user` | Release: locked down, signed with release keys |
| `<device>-eng` | Engineering: all debug tools, no optimization |

> **NOTE:** Replace `<device>` with the Pixel 10 codename (verify in device tree).

---

## 4. Signing for Release

```bash
# Generate keys (one time)
subject='/C=US/ST=State/L=City/O=Org/OU=Android/CN=Android'
for key in releasekey platform shared media networkstack sdk_sandbox bluetooth; do
    ./development/tools/make_key keys/$key "$subject"
done

# Signed build
m dist DIST_DIR=out/dist -j$(nproc)
./build/tools/releasetools/sign_target_files_apks \
    -o -d keys \
    out/dist/*-target_files-*.zip \
    signed-target_files.zip

./build/tools/releasetools/ota_from_target_files \
    -k keys/releasekey \
    signed-target_files.zip \
    signed-ota.zip
```

---

## 5. Incremental / Module Builds

After initial full build, rebuild only changed modules:

```bash
# Rebuild just framework
m framework -j$(nproc)

# Rebuild just SystemUI
m SystemUI -j$(nproc)

# Push single APK for testing (userdebug only)
adb root
adb remount
adb push out/target/product/frankel/system/priv-app/SystemUI/SystemUI.apk /system/priv-app/SystemUI/
adb reboot
```

---

## 6. Common Build Errors

**Missing JDK** — Install OpenJDK 21: `sudo apt install openjdk-21-jdk`

**`repo sync` failures** — Run `repo sync -c -j4 --force-sync` with fewer threads for stability.

**Ninja OOM** — Reduce parallelism: `m -j4` or increase swap.

**Jack server heap** — `export JACK_SERVER_VM_ARGUMENTS="-Xmx4g"` (older AOSP, likely not needed for current).

**SELinux denials in build** — Never switch to permissive. Add proper `sepolicy` rules in `device/<vendor>/<device>/sepolicy/`.

---

## 7. ccache (Recommended)

```bash
export USE_CCACHE=1
export CCACHE_DIR=~/.ccache
ccache -M 50G
```

Dramatically speeds up rebuilds after the first full build.
````
