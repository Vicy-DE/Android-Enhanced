````instructions
---
applyTo: "**/*.java,**/*.kt,**/*.xml,**/*.c,**/*.cpp,**/*.h,**/*.mk,**/*.bp"
---

# Project Documentation — Instructions for Copilot

## When to execute

**Step 4 of the workflow — after a successful build/verification, run after CHANGE_DOC.**
Update the project documentation whenever the overall architecture, module responsibilities, key interfaces, or system behaviour change.

## Target files

Meaningful file names in `Documentation`.
Overwrite / update the relevant sections in-place. Create the file if it does not exist.

---

## Document structure (keep this structure)

```markdown
# Project Documentation — GrapheneOS Pixel 10 Mod

**Last updated:** YYYY-MM-DD
**Build target:** `<device>-userdebug`
**Target device:** Pixel 10 (codename: frankel)

---

## 1. Project Overview
<High-level purpose of the mod. What features does it add on top of GrapheneOS?>

## 2. Hardware Platform
<Device, SoC, key peripherals, partition layout, debug interface.>

## 3. Software Architecture
<Which AOSP/GrapheneOS repos are modified, how the features integrate into the framework.>

## 4. Key Modules

| Module / File | Responsibility |
|---|---|
| `frameworks/base/packages/SystemUI/...` | Battery indicator, navigation bar visibility |
| `packages/apps/Settings/...` | Feature toggle UI for all custom features |
| `frameworks/base/services/core/...` | Factory reset on failed PIN attempts |
| `frameworks/base/cmds/bootanimation/...` | Custom boot animation support |
| `packages/apps/Updater/...` | Source-building updater app |
| ... | ... |

## 5. Build System
<Build commands, signing, OTA generation.>

## 6. Flashing & Debug Toolchain
<ADB, fastboot, logcat, sideload procedures.>

## 7. Security
<AVB, signing keys, SELinux policy, factory reset protection.>

## 8. Known Limitations / Open Issues
<Current known bugs, device-specific quirks, workarounds, TODOs.>

## 9. Revision History (summary)
| Date | Summary |
|---|---|
| YYYY-MM-DD | Initial documentation |
```

---

## Rules

- **MUST** update the "Last updated" date on every edit.
- **MUST** update section 4 (Key Modules) whenever files are added, removed, or responsibilities change.
- **MUST** update section 8 (Known Limitations) to reflect resolved issues and newly discovered ones.
- **MUST** add a one-line entry to section 9 (Revision History) for each update session.
- **SHOULD** keep descriptions concise — prefer tables and bullet lists over long paragraphs.
- **MUST NOT** duplicate information already in CHANGE_LOG.md — link to it instead.
````
