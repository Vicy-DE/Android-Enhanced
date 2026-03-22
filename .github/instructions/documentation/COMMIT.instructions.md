````instructions
---
applyTo: "**/*.java,**/*.kt,**/*.xml,**/*.c,**/*.cpp,**/*.h,**/*.mk,**/*.bp,**/*.py,**/*.sh"
---

# Commit — Instructions for Copilot

## When to execute

**Final step of every task — after all of the following are confirmed:**

1. Build passes (`source build/envsetup.sh && lunch <target> && m` — no errors).
2. Tests pass (see [TEST_DOC](TEST_DOC.instructions.md)).
3. Change log updated (`Documentation/CHANGE_LOG.md`).
4. Project doc updated (`Documentation/PROJECT_DOC.md`).
5. Test report saved (`Documentation/Tests/<YYYY-MM-DD>_<feature>.md`).

**NEVER push the commit.** Stage and commit only.

---

## Step 1 — Stage all relevant files

Stage only files that belong to the current task.
Do **not** stage unrelated modifications, generated build artefacts, or binary outputs.

```bash
# Stage specific files (preferred — be explicit)
git add <file1> <file2> ...

# Or stage all tracked changes if the entire working tree belongs to this task
git add -u
```

Files to **always exclude** from staging:
- `out/` (all build outputs)
- `*.img`, `*.zip`, `*.apk` (generated images and packages)
- `.repo/` (repo tool metadata)
- Any `.tmp` or scratch files

---

## Step 2 — Write the commit message

Use the **Conventional Commits** format:

```
<type>(<scope>): <short imperative summary>

<body — explain the what and the why, not the how>

<footer — references, breaking changes>
```

### Type

| Type | When to use |
|---|---|
| `feat` | New feature or capability |
| `fix` | Bug fix |
| `refactor` | Code restructuring without behaviour change |
| `test` | Adding or updating tests |
| `docs` | Documentation only |
| `chore` | Build, tooling, config changes |
| `perf` | Performance improvement |

### Scope (use the affected module)

`systemui` · `settings` · `framework` · `updater` · `bootanimation` · `lockscreen` · `device-tree` · `kernel` · `sepolicy` · `scripts` · `docs`

### Summary line rules
- Imperative mood, present tense: "add", "fix", "remove" — not "added" or "fixes".
- No trailing period.
- Max 72 characters.

### Body rules
- Separate from the summary with a blank line.
- Explain **what** changed and **why**.
- Wrap at 72 characters per line.
- Reference relevant requirement IDs where applicable.

### Footer rules
- `BREAKING CHANGE:` if the change alters a public API, system property, or boot behaviour.
- `Refs: Requirements/<req>.md` where applicable.
- **Never** include `git push` commands or suggestions.

---

## Step 3 — Commit

```bash
git commit -m "<summary line>" -m "<body paragraph>"
```

---

## Example commit messages

### Feature
```
feat(systemui): add LineageOS-style battery indicator

Port the circle battery indicator from LineageOS with percentage
text overlay. Adds a user preference in Settings → Display →
Battery to choose between stock, circle, and circle-with-text styles.

Refs: Requirements/requirements.md Req #1
```

### Bug fix
```
fix(lockscreen): correct factory reset trigger on max failed PINs

The wipe was not triggering because DevicePolicyManager required
device-owner enrollment. Switch to direct RecoverySystem.rebootWipeUserData
call which works without device-owner on GrapheneOS.

Refs: Requirements/requirements.md Req #3
```

---

## Rules

- **MUST** verify all prerequisites (build, tests, docs) before committing.
- **MUST** use Conventional Commits format.
- **MUST NOT** commit build artefacts or generated images.
- **MUST NOT** run `git push` at any point — local commit only.
- **SHOULD** keep each commit focused on a single logical change.
````
