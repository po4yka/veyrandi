## Why

Actual native diagnostics show that XCUIDevice.appearance writes can differ from the Simulator operating-system mode and persist a test override. The named unspecified enum compiles but its setter is rejected by the installed SDK. A getter assertion therefore cannot establish the OS state needed by native color and System-mode tests.

## What Changes

Drive owned Simulator appearance through observed native Settings controls, preserving the original OS mode and Automatic preference. Replace all SDK appearance writes, including restoration, in the existing UI fixtures. Retain actual native pixels, OCR, continuity, geometry, financial values and cleanup checks. Add a normal Shell Swift Testing fitness guard that rejects future SDK appearance property assignments while permitting reads and comments.

## Impact

Root owns the shared ShellSystemAppearance helper, NativeAppearanceTests, production window integration and generated project. The fixture slice owns twelve other existing SDK-writer UITest files, the fitness test and this contract. Current route corrections are listed separately from driver substitutions. No full native, iPad, Menu, System or CI acceptance follows from source preparation or the scanner alone.
