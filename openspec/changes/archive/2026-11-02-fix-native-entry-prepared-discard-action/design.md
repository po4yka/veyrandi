## Context

Make authoritative prepared-draft discard reachable.

## Goals / Non-Goals

Restore the named recovery boundary. Preserve all exact input and accepted ledger state. No new accepted-command queue, compatibility path, or persistence format.

## Decisions

Remove the permanent prepared-state UI prohibition. The session remains the authority boundary and busy controls prevent competing actions. Keep editing and Pause retain the exact intent. Confirmed discard awaits abandonment and raw removal; it never assumes that a failed acknowledgement means a failed write.

## Risks / Trade-offs

Portable session tests do not exercise SwiftUI controls. Root must run the native fixture and inspect the affected state before acceptance.

## Validation

Existing confirmedDiscardRemovesExactUnacceptedReviewAndRawDraft covers the public positive cancellation boundary. Add public unknown-read retention and installed native enabled-action/relaunch regressions. Native save failure uses the existing real read-only executor in an isolated test namespace.
