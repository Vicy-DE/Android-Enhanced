````instructions
---
applyTo: "**/*.java,**/*.kt,**/*.xml,**/*.gradle,**/*.kts,**/*.mk,**/*.bp,**/*.py,**/*.sh,**/*.c,**/*.cpp,**/*.h"
---

# GrapheneOS Pixel 10 Mod — Copilot Instructions

## After Every Code Change — MANDATORY

1. **Build** → `source build/envsetup.sh && lunch <target> && m` — fix errors before continuing. [BUILD](BUILD/BUILD_README.instructions.md)
2. **Flash** → `fastboot flashall` or selective `fastboot flash <partition>`. [DEBUG](DEBUG/DEBUG_README.instructions.md)
3. **Verify** → boot device, check logcat for regressions, run feature-specific smoke test. [DEBUG §6](DEBUG/DEBUG_README.instructions.md)
4. **Document** → append `Documentation/CHANGE_LOG.md` + update `Documentation/PROJECT_DOC.md`. [CHANGE_DOC](documentation/CHANGE_DOC.instructions.md) · [PROJECT_DOC](documentation/PROJECT_DOC.instructions.md)
5. **Test** → run relevant CTS/VTS subset or manual test, save report in `Documentation/Tests/`. [TEST_DOC](documentation/TEST_DOC.instructions.md)
6. **Commit** → stage relevant files, write Conventional Commit message — **never push**. [COMMIT](documentation/COMMIT.instructions.md)

## Before New Features

1. Update `Documentation/Requirements/requirements.md` → [REQUIREMENTS_DOC](documentation/REQUIREMENTS_DOC.instructions.md)
2. Create `Documentation/ToDo/<feature>.md` → [TODO_DOC](documentation/TODO_DOC.instructions.md)

## On Device Tree / HAL / Kernel Changes

1. Read relevant hardware docs and GrapheneOS device tree before changing HAL or kernel config.
2. Update `Documentation/DEVICE_TREE.md` for every affected partition or HAL.
3. Mirror changes across all affected repos (device, vendor, kernel).
4. [HARDWARE](HARDWARE/HARDWARE.instructions.md)

## Rules

- Scripts: build/flash helpers in `scripts/`, signing tools in `tools/`. [SCRIPTS](CODING/SCRIPTS.instructions.md)
- Coding: [COMMENTS](CODING/COMMENTS.instructions.md)
- Hardware: [HARDWARE](HARDWARE/HARDWARE.instructions.md) — consult device tree, update `DEVICE_TREE.md`.
- ADB: always use `adb root` or `adb shell su` only on userdebug/eng builds — never ship root-enabled builds.
- SELinux: all changes must be `enforcing`-compatible — add proper sepolicy rules instead of permissive hacks.
- Verified Boot: never disable AVB — re-sign with custom keys instead.
- Signing: all release builds must be signed with project keys in `keys/` — never use test-keys for release.
````
