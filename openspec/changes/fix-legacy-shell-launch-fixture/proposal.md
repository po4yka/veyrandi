## Why

The legacy English and Russian shell launch tests do not establish the accepted first-account state required by the current app. They also use a retained default development store. The full native gate fails before either test can inspect its required shell controls.

## What Changes

- Add a separate accepted-shell UI fixture that uses a fresh test-store namespace for each case.
- Select EUR and save a real account with a zero opening balance through the native setup controls.
- Use this fixture in the two legacy launch tests while preserving their full localized assertions.
- Adapt the five legacy navigation cases to the current Ask AI account-context page and real root content. Preserve their navigation, rotation, alert, and toolbar checks.
- Use accepted setup in the six existing privacy menu/toggle cases while retaining every current menu, symbol, state, and pixel assertion.
- Keep the raw launch helper and explicit native setup fixtures unchanged.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `development-workflow`: shell tests that require an accepted account must establish that state through the real native setup journey in an isolated store.

## Impact

Only `UITests/ShellUITestSupport.swift`, `UITests/LaunchTests.swift`, `UITests/ShellNavigationTests.swift`, and `UITests/ShellPrivacyTests.swift` change. No app behavior, default store, schema, graph, snapshot baseline, or other fixture changes.
