## Context

The current `NativeAppView.mount` awaits preference configuration before opening the selected ledger. That configuration awaits `NativeNotificationSession.load`, which reads local preferences and then OS authorization and pending requests. `NativeNotificationSettings` already owns an initial structured task that loads a session whose status is nil.

The actual uninstrumented English launch fails at the initial setup wait. A separate diagnostic clone, with unchanged assertions and timeout, reaches `notification.transport.settings.begin` in 0.916061 seconds and never returns before the 19.728-second test failure. Registry, ledger and preference construction and three preference reads already completed. No selected ledger open or ledger-session load followed. This isolates the unnecessary OS dependency; it does not establish an OS defect.

## Goals / Non-Goals

Goals:
- Make local setup independent of OS notification inspection.
- Keep one structured initial-load owner in Settings.
- Display loading, accepted status, and actual failure truthfully.
- Retain real permission, pending-request, retry and accepted-editor coverage.

Non-goals:
- Repair or bypass the OS service, increase timeouts, add retries, or invent readiness.
- Add a second task, foreground reconciliation, or a new scheduling/authorization path.
- Change schemas, adapters, source permission, execution authority, or colors.

## Decisions

Remove the startup `await notifications.load()` and retain session construction/injection. When Settings has a session with nil status and no failure, show native `ProgressView` with the existing localized Notifications label. The existing Settings task performs the read. Accepted status still controls the real editor; actual failure or missing configuration still uses the existing recovery branch.

The retry fixture must fail one initial Settings read, then allow the same explicit retry to use the real store. Its old count of two represented startup plus Settings reads. Update both the DEBUG composition argument guard and its failure counter to exactly one, with no old-count fallback. Keep all existing editor, permission, save and retry assertions.

## Design reference and deviations

Read `docs/design/mockups/root-screens.handoff.md` at base `1b7f3a3417fdaa246104e0b4e258f904ce960606`, especially Settings and the native validation plan. DESIGN.md section 13 requires distinct loading and load-error states. The existing native Form/Section and system ProgressView implement that state distinction. No mockup geometry, synthetic value, custom color, or CSS activity indicator is copied. New English or Russian keys are unnecessary: Notifications already resolves in both locales. This bounded state correction adds no reusable component or new layout.

## Risks / Trade-offs

The first notification inspection moves to Settings, so it can remain in progress there while the OS responds. The UI must not show permission or scheduling success before actual status arrives. The existing view task and session busy guard remain the only initial-load path.

Final native validation must compose the current Main color assets, rather than credit old screenshots after unrelated asset changes. Diagnostic timing alone is not native acceptance.

## Validation

Use the preserved English startup red and exact phase trace as the public regression evidence. After review, apply only this production fix to the compiled accepted-shell candidate with current assets. Run fresh-device English launch plus the existing notification positive/retry cases and the planned 13-case shell group. Inspect actual native results. Keep incomplete checks open and record each observed result.
