````instructions
---
applyTo: "**/*.java,**/*.kt,**/*.xml,**/*.c,**/*.cpp,**/*.h,**/*.mk,**/*.bp,**/*.py,**/*.sh"
---

# Test Generation & Documentation — Instructions for Copilot

## When to execute

**After every implementation — before closing the task.**
Generate and run tests that fully cover the new or modified code. Document all executed tests in `Documentation/Tests/`.

---

## Step 1 — Generate tests

### Where to put test scripts
- Android instrumentation tests → `<module>/tests/` (standard AOSP test location)
- ADB-based integration tests → `scripts/test-<feature>.sh`
- Python device tests → `scripts/test_<feature>.py`

### What to test — MANDATORY coverage

| Scope | What to verify |
|---|---|
| **Happy path** | Feature works as designed (e.g., battery icon renders correctly) |
| **Error paths** | Invalid config values, missing resources, permission denials |
| **Boundary conditions** | Battery 0%/100%, PIN attempt count 0/max, animation file missing |
| **Regression** | Previously passing features still work after the change |
| **SELinux** | No new `avc: denied` messages in dmesg/logcat |
| **CTS subset** | Relevant CTS tests still pass (e.g., `cts-tradefed run cts -m CtsSystemUITestCases`) |

### Test conventions
- Each test prints `PASS` or `FAIL` with a short reason.
- Exit with code `0` on full pass, non-zero on any failure.
- Use `adb shell` for on-device checks.
- Always verify SELinux compliance as part of the test.

---

## Step 2 — Execute tests

```bash
# Example — ADB integration test
./scripts/test-battery-indicator.sh 2>&1 | tee Documentation/Tests/$(date +%Y-%m-%d)_battery-indicator_results.txt

# Example — CTS subset
cts-tradefed run cts -m CtsSystemUITestCases 2>&1 | tee Documentation/Tests/$(date +%Y-%m-%d)_cts-systemui_results.txt
```

- **All tests MUST pass** before the task is considered done.
- If a test fails, fix the implementation, rebuild, and re-run.

---

## Step 3 — Document the tests

Create (or update) a test report in `Documentation/Tests/`.

### File naming

```
Documentation/Tests/<YYYY-MM-DD>_<feature>.md
```

### Report format

```markdown
# Test Report — <Feature / Change Title>

**Date:** YYYY-MM-DD
**Build target:** `<device>-userdebug`
**Target hardware:** Pixel 10
**Build fingerprint:** <output of `adb shell getprop ro.build.fingerprint`>

---

## Summary

| Result | Count |
|---|---|
| PASS | N |
| FAIL | 0 |

---

## Test Cases

### TC-01 — <Short test name>

**Script:** `scripts/test-<feature>.sh`
**Input / stimulus:** <what was done>
**Expected result:** <what should happen>
**Actual result:** PASS / FAIL — <one-line observation>

---

## SELinux Check

```
<output of: adb shell dmesg | grep "avc: denied">
```
No new denials: YES / NO

---

## Remarks

<Any anomalies, skipped tests with justification, or known limitations.>
```

---

## Rules

- **MUST** write at least one test for every new UI element, setting toggle, or system behaviour.
- **MUST** run tests on real Pixel 10 hardware.
- **MUST** save the test report before committing.
- **MUST** check for SELinux denials in every test run.
- **MUST NOT** copy-paste "expected" output as "actual" output without running the test.
- **SHOULD** reuse existing test infrastructure where possible.
````
