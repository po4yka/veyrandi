## Why

Cold local setup waits for OS notification inspection that it does not need. A real fresh-device English launch remains on its startup spinner while `UNUserNotificationCenter.notificationSettings()` is pending. Local account setup must remain usable independently of that transport read.

## What Changes

- Construct and inject the notification session without reading OS status during app mount.
- Keep the existing Settings task as the single owner of initial notification inspection.
- Show native localized progress for an unloaded, nonfailed notification session. Preserve real failure recovery and accepted status.
- Change the existing retry fixture and its DEBUG composition guard/counter from two failed reads to one because the startup read is removed; preserve every recovery assertion.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `notification-services`: local startup is independent of notification inspection, and Settings distinguishes loading from failure. The current native contract is in `complete-native-ui-inventory/specs/notification-services/spec.md`.

## Impact

Changes are limited to `App/NativeAppView.swift`, `Sources/VeyrandiUI/Preferences/NativeNotificationSettings.swift`, `App/NativeNotificationTesting.swift`, and `UITests/NativeNotificationRetryTests.swift`. Authorization, scheduling, notification preferences, storage formats, and authority do not change. Temporary diagnostic instrumentation stays in its ignored clone.
