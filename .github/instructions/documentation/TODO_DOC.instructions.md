````instructions
---
applyTo: "**/*.java,**/*.kt,**/*.xml,**/*.c,**/*.cpp,**/*.h,**/*.mk,**/*.bp"
---

# Todo Documentation — Instructions for Copilot

## When to execute

**On every feature request — after updating `requirements.md`, before writing code.**
Also **after every implementation step** — tick completed items immediately.

## Target file

`Documentation/ToDo/<feature-name>.md`
The file is named after the feature using `kebab-case` (e.g., `battery-indicator.md`, `nav-bar-hide.md`).
Create the file when the feature is first requested. Update it after every implementation step.

---

## File format

```markdown
# Todo: <Feature Name>

**Created:** YYYY-MM-DD
**Requirement:** [Req #N — <Feature Name>](../Requirements/requirements.md)
**Status:** In Progress / Done

---

## Tasks

- [ ] <Top-level task 1>
  - [ ] <Sub-task 1.1>
  - [ ] <Sub-task 1.2>
- [ ] <Top-level task 2>
- [ ] <Top-level task 3>
  - [ ] <Sub-task 3.1>
- [ ] Build passes with feature integrated
- [ ] Flashed and verified on Pixel 10
- [ ] SELinux: no new denials
- [ ] CHANGE_LOG.md updated
- [ ] requirements.md updated (if scope changed)

---

## Notes

<Optional: blockers, open questions, GrapheneOS-specific quirks, upstream compatibility.>
```

---

## Naming convention

| Feature | File name |
|---|---|
| LineageOS Battery Indicator | `battery-indicator.md` |
| Navigation Bar Hide Option | `nav-bar-hide.md` |
| Reset After Failed PIN | `reset-failed-pin.md` |
| Custom Boot Animation | `custom-boot-animation.md` |
| Source-Building Updater App | `source-updater.md` |
| Any other feature | `<short-kebab-case-description>.md` |

---

## Rules

- **MUST** create the todo file when a feature is requested, immediately after updating `requirements.md`.
- **MUST** tick (`- [x]`) each task as soon as that implementation step is complete — do not batch-tick at the end.
- **MUST** include the final standard tasks (build, flash/verify, SELinux check, CHANGE_LOG update) in every file.
- **MUST** update the `**Status:**` line to `Done` once all checkboxes are ticked.
- **MUST NOT** delete todo files when done — they serve as implementation history.
- **SHOULD** break each top-level task into sub-tasks when it involves more than one file or repo.
````
