# Tasks

## 1. Settings

- [x] 1.1 Write `tools/tests/test_swift_settings.py` and observe it fail on the old manifests.
- [x] 1.2 Set tools 6.4 and the six features in `Package.swift` and `project.yml`; regenerate the project.

## 2. Code

- [x] 2.1 Add the missing imports and the needed `public import` declarations in sources and tests.
- [x] 2.2 Review the nonisolated async functions; make `FXProviderClient.fetch` `@concurrent`.
- [x] 2.3 Fix the iOS-only warnings (`any NSObjectProtocol`, imports inside `#if`).

## 3. Checks and documents

- [x] 3.1 Update `docs/code-quality.md` and `docs/architecture/module-contracts.md`.

## Dropped checks

Owner decision (2026-11-13): the final check task 3.2 is removed and not run. The checks that `evidence.md` already records stay valid; this change makes no claim beyond them.
