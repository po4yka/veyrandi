# J-137 — Resume a workflow from minimal stored state

Status: Planned.

## Goal and linked features

Resume a workflow from minimal stored state. Features: F-227, F-223, F-222, F-228.

## Preconditions

The iOS27 shortcut stores an allowed default or checkpoint; the app owns authoritative operation tracking.

## Main path

1. Read permitted stored state and resolve its entity references against current access.
2. Prepare a bounded run without assuming the checkpoint proves all earlier work completed.
3. Execute the authorized app action and inspect its confirmed or uncertain outcome.
4. Update the checkpoint only after known completion; reset stale state through user control.

## Result

Persistent defaults help composition without becoming a second ledger or storing secrets.

## Recovery and alternatives

Missing state or concurrent runs use app-side replay controls. Stale entity references require rebinding. Sync/sharing can disclose stored content; clearing app history cannot recall all system storage.

## Decisions

Keep only minimal opaque references and durable workflow progress; no financial copy, credentials or keys live in Shortcuts storage. Resolve current access before resume and preserve accepted records when resetting workflow progress. App financial sync requires E2EE under [security and recovery](../../architecture/security-and-recovery.md). System storage/checkpoint APIs need runtime evidence.
