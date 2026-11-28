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

## Absorbed: bound-native-notification-readback (2026-11-02)

### Proposal

### Proposal

#### Why

A real first-launch Settings capture remains on Notifications progress before authorization or scheduling. The session stays busy until its read returns. The adapter currently has two unbounded read awaits. An earlier retained startup trace identifies an unreturned authorization-settings read. A fresh Settings probe returned healthy results; the exact older Settings await remains unproved. No underlying OS cause is asserted.

#### What Changes

- Bound each read-only authorization-settings or pending-request wait to five seconds and honor caller cancellation.
- Complete the app wait exactly once; ignore late or duplicate OS callbacks without claiming to cancel the OS query.
- Preserve the existing truthful unknown status and explicit Recheck recovery, strict pending validation, permission and scheduling commands.
- Qualify the positive first-grant and explicit recovery routes through the real adapter, independently of synthetic race tests.

#### Capabilities

##### New Capabilities

None.

##### Modified Capabilities

- `notification-services`: bounded readback with explicit recovery and unchanged execution authority.

#### Impact

Only the notification integration adapter, a narrow callback-read helper, focused integration tests, the existing NativeNotificationTests positive route and required generated project references are planned. NativeNotificationService, UI copy, Settings footers, permission and add/remove commands stay outside this slice. No dependency, schema or compatibility change applies.

### Design

### Design

#### Current Boundary

NativeNotificationSettings.task calls NativeNotificationSession.load, then NativeNotificationService.read. After reading durable preferences, inspect reads authorization and pending requests in sequence. Returned read errors become the existing unknown state; an unreturned call keeps busy true. The earlier retained startup trace stops at the real authorization-settings read. The fresh Settings probe returned every read; it does not identify the older Settings spinner's exact await.

#### Read Policy

Use a five-second deadline per read-only OS query. These local read queries require no user interaction. A deadline is a product responsiveness bound, not a larger UI test timeout and not a guarantee that the OS service is available. Keep requestAuthorization, add and remove commands separate and unchanged. Never retry a query automatically or accept an unconfirmed pending request.

Bridge the documented completion-handler read APIs to an app-owned one-shot wait. A small synchronized state owns continuation registration, the terminal result and deadline cleanup. The first completion, error, timeout or cancellation wins. Cancellation before the registration claim must not issue a read; cancellation and completion races must not double-resume. A late OS callback is inert. The bridge cancels only its own timer/wait and makes no claim to cancel the underlying OS request. Avoid a task-group race whose scope would still wait for an uncancellable child.

SDK read registration runs on one dedicated serial integration queue, outside the calling task's continuation body. The timer and cancellation path stay independent, so a synchronous registration call cannot keep the app wait suspended past its terminal event. An atomic claim before registration skips canceled or expired queued reads. The queue never runs permission or scheduling commands. A truly blocked SDK registration can keep this queue occupied until it returns; later app reads then truthfully time out rather than repairing the OS service. Completed state releases the continuation, deadline cancellation closure and result payload. Queued registration and OS callbacks use weak wait references so stalled work need not retain returned app resources.

Callback state contains no user data beyond the typed read result needed by the current call. The normal adapter uses the existing real center. Keep pending identity, content, language, zone, calendar, repeat and badge validation unchanged. The UI's existing explicit Recheck command owns recovery. There is no automatic authorization, scheduling or success fallback.

#### Test Boundaries

The public behavior boundary is native Settings with the real adapter: initial read leaves progress within the bound, presents truthful status, permits explicit Recheck, then completes actual authorization, pending readback, relaunch and disable when the OS service responds. The retained cold spinner is the original red; the fresh static-only probe supplies separate healthy real OS evidence, not a reproduced unreturned stage.

Deterministic tests exercise the narrow read seam with controlled callback and deadline delivery. They prove timeout, cancellation and race behavior, not OS scheduling. Preserve a real-scheduler bounded test as well. Qualification requires a new dedicated Simulator with a first permission grant and first real pending request; a warmed or instrumented pass is narrower evidence.

#### Limits

The original separate unknown-schedule result is unexplained. A bounded wait does not repair an OS service or prove the cause of that result. A refusal or unknown state alone does not close the positive notification flow. Physical-device delivery remains separate from accepted pending state.

#### SDK Isolation Decision

The installed macOS 27 and iOS 27 SDKs reject Sendable conformance for UNUserNotificationCenter, UNNotificationSettings and UNNotificationRequest, and reject capture of the center in a Sendable closure. The real adapter owns the current-app center; it does not accept an injected center. Resolve that same current-app context inside the dedicated read queue and map SDK values to immutable application values inside their callbacks. Preserve namespace filtering and every strict pending decoder guard. Share the existing content strings with that decoder; permission, add and remove execution authority stays unchanged. Do not add unchecked conformance or preconcurrency suppression.

Registration linearizes at the atomic claim inside the read queue, immediately before SDK start. A read that expires while queued never starts later. Cancellation after that claim may finish the app wait while the already-claimed SDK call starts or continues. It does not cancel the OS operation.
