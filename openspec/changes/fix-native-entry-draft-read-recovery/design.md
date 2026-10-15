## Context

Keep entry creation behind successful draft recovery.

## Goals / Non-Goals

Restore the named recovery boundary. Preserve all exact input and accepted ledger state. No new accepted-command queue, compatibility path, or persistence format.

## Decisions

The session owns draft-read readiness independently of defaults availability and write failures. Add automatic routing and recent routing must open only after a successful session start. Retry reads the complete scoped family. No persistence schema, authority, or financial rules change.

## Risks / Trade-offs

Portable session tests do not exercise SwiftUI controls. Root must run the native fixture and inspect the affected state before acceptance.

## Validation

NativeEntrySessionTests/failedDraftReadBlocksEveryNewEntryModeUntilSuccessfulRetry and failedDraftReadCannotBeClearedByRepeatingRecentIntoANewDraft. Existing defaults failure tests must remain green. Native automatic-route regression uses a namespace-restricted Root composition seam that fails reads while preserving real writes.
