# Design

## Current Boundary

NativeNotificationSettings.task calls NativeNotificationSession.load, then NativeNotificationService.read. After reading durable preferences, inspect reads authorization and pending requests in sequence. Returned read errors become the existing unknown state; an unreturned call keeps busy true. The earlier retained startup trace stops at the real authorization-settings read. The fresh Settings probe returned every read; it does not identify the older Settings spinner's exact await.

## Read Policy

Use a five-second deadline per read-only OS query. These local read queries require no user interaction. A deadline is a product responsiveness bound, not a larger UI test timeout and not a guarantee that the OS service is available. Keep requestAuthorization, add and remove commands separate and unchanged. Never retry a query automatically or accept an unconfirmed pending request.

Bridge the documented completion-handler read APIs to an app-owned one-shot wait. A small synchronized state owns continuation registration, the terminal result and deadline cleanup. The first completion, error, timeout or cancellation wins. Cancellation before the registration claim must not issue a read; cancellation and completion races must not double-resume. A late OS callback is inert. The bridge cancels only its own timer/wait and makes no claim to cancel the underlying OS request. Avoid a task-group race whose scope would still wait for an uncancellable child.

SDK read registration runs on one dedicated serial integration queue, outside the calling task's continuation body. The timer and cancellation path stay independent, so a synchronous registration call cannot keep the app wait suspended past its terminal event. An atomic claim before registration skips canceled or expired queued reads. The queue never runs permission or scheduling commands. A truly blocked SDK registration can keep this queue occupied until it returns; later app reads then truthfully time out rather than repairing the OS service. Completed state releases the continuation, deadline cancellation closure and result payload. Queued registration and OS callbacks use weak wait references so stalled work need not retain returned app resources.

Callback state contains no user data beyond the typed read result needed by the current call. The normal adapter uses the existing real center. Keep pending identity, content, language, zone, calendar, repeat and badge validation unchanged. The UI's existing explicit Recheck command owns recovery. There is no automatic authorization, scheduling or success fallback.

## Test Boundaries

The public behavior boundary is native Settings with the real adapter: initial read leaves progress within the bound, presents truthful status, permits explicit Recheck, then completes actual authorization, pending readback, relaunch and disable when the OS service responds. The retained cold spinner is the original red; the fresh static-only probe supplies separate healthy real OS evidence, not a reproduced unreturned stage.

Deterministic tests exercise the narrow read seam with controlled callback and deadline delivery. They prove timeout, cancellation and race behavior, not OS scheduling. Preserve a real-scheduler bounded test as well. Qualification requires a new dedicated Simulator with a first permission grant and first real pending request; a warmed or instrumented pass is narrower evidence.

## Limits

The original separate unknown-schedule result is unexplained. A bounded wait does not repair an OS service or prove the cause of that result. A refusal or unknown state alone does not close the positive notification flow. Physical-device delivery remains separate from accepted pending state.

## SDK Isolation Decision

The installed macOS 27 and iOS 27 SDKs reject Sendable conformance for UNUserNotificationCenter, UNNotificationSettings and UNNotificationRequest, and reject capture of the center in a Sendable closure. The real adapter owns the current-app center; it does not accept an injected center. Resolve that same current-app context inside the dedicated read queue and map SDK values to immutable application values inside their callbacks. Preserve namespace filtering and every strict pending decoder guard. Share the existing content strings with that decoder; permission, add and remove execution authority stays unchanged. Do not add unchecked conformance or preconcurrency suppression.

Registration linearizes at the atomic claim inside the read queue, immediately before SDK start. A read that expires while queued never starts later. Cancellation after that claim may finish the app wait while the already-claimed SDK call starts or continues. It does not cancel the OS operation.
