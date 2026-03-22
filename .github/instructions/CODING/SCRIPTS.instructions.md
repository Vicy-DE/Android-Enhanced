````instructions
---
applyTo: "**/*.py,**/*.sh,**/*.ps1,**/*.bat,**/*.mk,**/*.bp"
---

# Coding Conventions — Scripts & Build Files

## RULE: Script Locations

Scripts are organized by purpose into two directories:

| Directory | Purpose | Examples |
|-----------|---------|---------|
| `scripts/` | Device interaction — flashing, testing, log capture, ADB automation | `flash-device.sh`, `test-battery-indicator.sh` |
| `tools/` | Build tools — signing, OTA generation, image manipulation | `sign-build.sh`, `generate-keys.sh` |

**MUST:** Place new scripts in the appropriate directory based on their purpose.

### Exceptions (do NOT move)

| Path pattern | Reason |
|---|---|
| `build/**` | AOSP build system — never modify directly; override via device tree |
| `vendor/**` | Vendor scripts — never modify; overlay or patch instead |
| `development/tools/**` | AOSP development tools — do not move |

---

## RULE: Use Script-Relative Paths

When a script needs to reference files relative to the project root, use the script's own location as the anchor.

### Bash

```bash
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(dirname "$SCRIPT_DIR")"
```

### Python

```python
import os
SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
REPO_ROOT = os.path.join(SCRIPT_DIR, "..")
```

---

## RULE: Naming Convention

- Use `kebab-case` for shell scripts: `flash-device.sh`, `sign-build.sh`
- Use `snake_case` for Python scripts: `generate_ota.py`, `extract_vendor.py`
- Build files follow AOSP conventions: `Android.mk`, `Android.bp`, `*.mk`

---

## RULE: Never Create Temporary Scripts in the Workspace Root

- Use the terminal directly for one-off commands.
- If a diagnostic script is needed, place it in `scripts/` with a `diag-` prefix.
- Only create a permanent script if it will be reused.

---

## RULE: ADB Commands in Scripts

- Always check for device connectivity before running ADB commands.
- Use `adb wait-for-device` at the start of scripts.
- Specify device serial with `-s <serial>` when multiple devices may be connected.
- Never hardcode device serial numbers — use environment variables or arguments.

```bash
DEVICE_SERIAL="${1:-$(adb devices | awk 'NR==2{print $1}')}"
adb -s "$DEVICE_SERIAL" wait-for-device
```

---

## scripts/ Inventory

| Script | Language | Purpose |
|--------|----------|---------|
| `flash-device.sh` | Bash | Flash all partitions via fastboot |
| `test-smoke.sh` | Bash | Post-flash smoke test (boot, connectivity, feature check) |
| `capture-logs.sh` | Bash | Capture logcat + dmesg to file |

## tools/ Inventory

| Script | Language | Purpose |
|--------|----------|---------|
| `sign-build.sh` | Bash | Sign target files and generate OTA |
| `generate-keys.sh` | Bash | Generate Android signing key set |
````
