# LineageOS Changes Analysis — Reference for GrapheneOS Mod

**Created:** 2026-03-22
**LineageOS branch studied:** `lineage-22.1` (android_frameworks_base, android_packages_apps_Settings)

---

## Purpose

This document catalogues how LineageOS implements the navigation bar hide option and the battery indicator customization. These findings serve as a reference for porting equivalent functionality to GrapheneOS on the Pixel 10 (`frankel`).

---

## 1. Navigation Bar Hide Option

### Where LineageOS implements it

LineageOS does **not** implement the navigation bar hide toggle inside `frameworks_base` directly. The feature lives in the **LineageOS SDK** (`lineage-sdk` repository):

| Component | Location |
|-----------|----------|
| Setting key | `lineage.providers.LineageSettings.System.FORCE_SHOW_NAVBAR` |
| SDK package | `org.lineageos.platform` / `lineage-sdk` repo |
| Settings UI | LineageParts → Button Settings → "Show navigation bar" |

The `frameworks_base` code itself contains only the **standard AOSP** navigation bar logic.

### AOSP injection points (in `frameworks_base`)

These are the locations where the nav bar presence is determined and where a custom setting can be wired in.

#### `DisplayPolicy.java`
**Path:** `services/core/java/com/android/server/wm/DisplayPolicy.java`

| Line | Code | Purpose |
|------|------|---------|
| 254 | `private volatile boolean mHasNavigationBar;` | Field controlling nav bar presence |
| 679 | `mHasNavigationBar = mContext.getResources().getBoolean(R.bool.config_showNavigationBar);` | Default value from config overlay |
| 683–687 | `SystemProperties.get("qemu.hw.mainkeys")` — `"1"` → false, `"0"` → true | Emulator override |
| 782–783 | `public boolean hasNavigationBar() { return mHasNavigationBar; }` | Public accessor used by the rest of WM |

#### `PhoneWindowManager.java`
**Path:** `services/core/java/com/android/server/policy/PhoneWindowManager.java`

- Also reads `qemu.hw.mainkeys` for its own `mHasNavigationBar` flag.
- Delegates most logic to `DisplayPolicy`.

#### `DisplayLayout.java`
**Path:** `libs/WindowManager/Shell/src/com/android/wm/shell/common/DisplayLayout.java`

- Reads `qemu.hw.mainkeys` to decide whether to allocate navigation bar insets.

### Implementation plan for GrapheneOS

1. **Add a `Settings.Secure` key** (e.g., `"navbar_force_hide"`) in `platform_frameworks_base` (`core/java/android/provider/Settings.java`).
2. **Read the setting** in `DisplayPolicy.java` during initialization (after line 687) and register a `ContentObserver` to react at runtime.
3. **Toggle `mHasNavigationBar`** based on the setting value. When the user toggles the setting, trigger `updateHasNavigationBarIfNeeded()` or a similar method to reconfigure the display.
4. **Add a Settings UI toggle** in `platform_packages_apps_Settings` under Display → Navigation bar → "Hide navigation bar".
5. **Fallback mechanism:** Ensure a swipe-up gesture or persistent notification can always restore the bar to prevent lockout.
6. **SELinux:** No additional sepolicy should be needed — the setting is read from `Settings.Secure` within system_server context.

---

## 2. Battery Indicator (Circle Style)

### Where LineageOS implements it

Like the nav bar option, the circle battery styles live in the **LineageOS SDK**, not in `frameworks_base`:

| Component | Location |
|-----------|----------|
| Drawing class | `org.lineageos.internal.statusbar.CircleBattery` (lineage-sdk) |
| Battery tracker | `org.lineageos.internal.statusbar.BatteryTracker` (lineage-sdk) |
| Setting key | `lineage.providers.LineageSettings.System.STATUS_BAR_BATTERY_STYLE` |
| SDK package | `org.lineageos.platform` / `lineage-sdk` repo |
| Settings UI | LineageParts → Status bar → Battery → Battery style |

### AOSP injection points (in `frameworks_base`)

#### `BatteryMeterView.java`
**Path:** `packages/SystemUI/src/com/android/systemui/battery/BatteryMeterView.java`

This is the primary status bar battery view. Key members:

| Element | Purpose |
|---------|---------|
| `MODE_DEFAULT`, `MODE_ON`, `MODE_OFF`, `MODE_ESTIMATE` | Percentage display modes |
| `setForceShowPercent(boolean)` | Forces percentage text overlay |
| `updateShowPercent()` | Reads `Settings.System.SHOW_BATTERY_PERCENT` |
| `mBatteryPercentView` | TextView for the numeric percentage |

The view currently only supports "show/hide percentage text". It does **not** have a "circle" or "icon style" selector.

#### `Settings.java` (provider)
**Path:** `core/java/android/provider/Settings.java`

| Key | Value |
|-----|-------|
| `SHOW_BATTERY_PERCENT` | `"status_bar_show_battery_percent"` |

#### `LineageStatusBarItemHolder.java`
**Path:** `packages/SystemUI/src/com/android/systemui/statusbar/LineageStatusBarItemHolder.java`

LineageOS adds this wrapper class that implements `LineageStatusBarItem.Manager`. It handles dark-mode tinting and visibility propagation for custom status bar items (e.g., `NetworkTraffic`). This class shows the pattern for integrating LineageOS SDK views into SystemUI.

#### `status_bar.xml`
**Path:** `packages/SystemUI/res/layout/status_bar.xml`

Contains three `LineageStatusBarItemHolder` wrappers around `org.lineageos.internal.statusbar.NetworkTraffic` views, demonstrating how LineageOS plugs custom status bar items into the layout.

### Implementation plan for GrapheneOS

Since we cannot (and should not) depend on the LineageOS SDK in GrapheneOS, the circle battery must be implemented directly:

1. **Create `CircleBatteryDrawable`** — a custom `Drawable` subclass that draws a circular battery indicator. Modes: filled circle (level = arc sweep), circle with percentage text overlay. Place it alongside `BatteryMeterView.java` in `packages/SystemUI/src/com/android/systemui/battery/`.
2. **Add a `Settings.System` key** (e.g., `"status_bar_battery_style"`) with values: `0` = Stock, `1` = Circle, `2` = Circle + Text.
3. **Modify `BatteryMeterView`** to read the new setting and swap between the stock `BatteryMeterDrawable` and the new `CircleBatteryDrawable` based on the user's choice.
4. **Add a Settings UI picker** in `platform_packages_apps_Settings` under Display → Battery → Battery icon style (ListPreference with the three options).
5. **Respect battery saver / charging states:** The drawable must handle tinting (amber for battery saver) and the charging indicator (lightning bolt overlay or color change).
6. **DPI/cutout safety:** Test at different DPI scales and with display cutouts on Pixel 10 to ensure correct rendering.

---

## 3. Other LineageOS Integrations Found

During the search, the following LineageOS-specific code was found in `android_frameworks_base`:

| File | Integration |
|------|------------|
| `KeyguardPinViewController.java` | `LineageSettings.System.LOCKSCREEN_PIN_SCRAMBLE_LAYOUT` — scrambles PIN pad layout |
| `GlobalActionsDialogLite.java` | `LineageSettings.Secure.POWER_MENU_ACTIONS` — configurable power menu actions |
| `EdgeBackGestureHandler.java` | `LineageSettings.System.KEY_EDGE_LONG_SWIPE_ACTION` — long swipe edge gesture |
| `ProfilesTile.java` | LineageOS system profiles QS tile |
| `SettingsService.java` | LineageSettings provider integration |
| `ActivityTaskManagerService.java` | `LineageActivityManager.shouldForceLongScreen()` |

These are not directly relevant to our planned features but demonstrate LineageOS's integration pattern: settings are stored in `LineageSettings` (lineage-sdk ContentProvider) and read via `ContentObserver` in framework classes.

---

## 4. Key Takeaway

Both target features (nav bar hide, battery circle) are **not patchable by simply cherry-picking LineageOS `frameworks_base` commits**. The implementations live in the `lineage-sdk` and are wired into `frameworks_base` via the `LineageSettings` content provider.

For GrapheneOS, the approach is:

1. Use standard `Settings.System` / `Settings.Secure` keys (no dependency on LineageOS SDK).
2. Add `ContentObserver` hooks at the AOSP injection points identified above.
3. Implement the UI changes (circle battery drawable, nav bar toggle) directly in GrapheneOS's `platform_frameworks_base` fork.
4. Add the corresponding Settings UI in `platform_packages_apps_Settings`.

This keeps the implementation self-contained and compatible with GrapheneOS's security model.
