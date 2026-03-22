````instructions
---
applyTo: "**/*.java,**/*.kt,**/*.c,**/*.cpp,**/*.h"
---

# Coding Conventions — Comments & Documentation

## RULE: Every Public Class and Method Must Have a Documentation Comment

### Java / Kotlin

Use Javadoc / KDoc style:

```java
/**
 * Manages the battery indicator display in the status bar.
 *
 * <p>Renders a LineageOS-style battery icon with percentage text overlay.
 * Respects user preferences for icon style and visibility.
 *
 * @see BatteryMeterDrawable
 * @see StatusBarIconController
 */
public class BatteryIndicatorController {

    /**
     * Update the battery level display.
     *
     * @param level   Battery percentage (0–100).
     * @param plugged Whether the device is currently charging.
     * @param status  One of {@link BatteryManager#BATTERY_STATUS_CHARGING},
     *                {@link BatteryManager#BATTERY_STATUS_FULL}, etc.
     */
    public void onBatteryLevelChanged(int level, boolean plugged, int status) {
        // ...
    }
}
```

### C / C++ (HAL / Native)

Use Doxygen-style (same as rc-servo convention):

```c
/**
 * @brief Set the boot animation file path.
 *
 * @param[in] path  Null-terminated path to the bootanimation.zip file.
 * @return 0 on success, -errno on failure.
 *
 * @sideeffects Writes to system property `persist.sys.bootanimation`.
 */
int set_boot_animation_path(const char *path);
```

---

## RULE: Comment Checklist

1. **Summary** — mandatory, one sentence, imperative mood.
2. **Parameters** — one per parameter with description.
3. **Return value** — describe what the return value means (omit for `void`).
4. **Side effects** — note any system property writes, broadcast sends, file I/O, or IPC calls.
5. **Threading** — note if method must be called on main thread, binder thread, or is thread-safe.

---

## RULE: Android-Specific Annotations

Always annotate:

| Annotation | When |
|---|---|
| `@MainThread` | Must be called on the main/UI thread |
| `@WorkerThread` | Must NOT be called on the main thread |
| `@Nullable` / `@NonNull` | All public method parameters and return types |
| `@VisibleForTesting` | Methods exposed only for testing |
| `@Hide` / `@SystemApi` | Internal framework APIs not for third-party apps |

---

## RULE: No Commented-Out Code

Do not leave commented-out code in the codebase. Use version control history to recover old code. If code is temporarily disabled, use a feature flag or `Build.IS_DEBUGGABLE` guard instead.

---

## Reference

- [AOSP Java Code Style](https://source.android.com/docs/setup/contribute/code-style)
- [Kotlin Coding Conventions](https://kotlinlang.org/docs/coding-conventions.html)
````
