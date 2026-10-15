## Context

NativeConnectorHost is an actor, but its store and adapter awaits permit another completion to enter before the first result is retained. Store CAS protects the accepted row; it cannot undo a second adapter call.

## Decisions

Keep one in-flight owner for the exact original pending receipt, callback and completion operation. Matching duplicate callers share the canonical result. A mismatched pending receipt or callback must never join that owner or receive its result. Reserve ownership synchronously before the first store await. Reject aliases of the same completion operation, connection or attempt unless the full request matches. Coordination is per original attempt, not a global queue. Explicit local cancellation remains reentrant and its accepted generation must reject a late response.

The initiating caller owns cancellation of its dispatched work. A cancelled duplicate waiter cannot cancel the owner or acquire a new dispatch. Owner cancellation must still be checked before acceptance. Completion failure removes transient ownership so an explicit checked retry can reconcile a saved original receipt or retry the original unsaved operation. No in-flight state is presented as durable authority.

The initiating task performs the original authorization inline. A separate result promise owns only waiter continuations and the result. A joining caller retains that promise across its real current store read, so owner completion and host-map removal cannot create a replacement dispatch. Each join checks the original receipt and current connections under the store basis gate before waiting, then checks the exact completion receipt again before returning. Cancellation removes only that waiter's continuation; the owner remains responsible until its dispatched work terminates.

## Validation

First run concurrent identical completions on the unchanged production host with a suspended counting adapter and real temporary SwiftData stores. Assert one adapter call, equal canonical receipts, one durable completion and unchanged financial facts. Additional cases cover conflicting identity, cancellation and cleanup after error. Existing late-callback, clock, authority and sequential lost-ack tests remain required. Controlled adapters establish contract evidence only.

The deterministic overlap test waits for two actual authorizing connection snapshots before releasing the first adapter response. Another test completes the owner while the duplicate's checked read remains paused. Cancellation coverage forces a duplicate to be cancelled during its authority read, before promise waiter registration. It does not deterministically exercise cancellation of an already registered waiter; that remaining order is covered by source review only, not a claimed runtime observation.

## Non-goals

No live provider registration, native OAuth transport, remote revocation, imported financial records or restored active grant.
