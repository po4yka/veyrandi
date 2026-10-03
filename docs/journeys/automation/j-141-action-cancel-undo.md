# J-141 — Cancel or undo a bounded finance action

Status: Planned.

## Goal and linked features

Cancel or undo a bounded finance action. Features: F-231, F-223, F-003, F-022.

## Preconditions

A synthetic local operation has a known identity; only genuinely reversible local changes offer undo.

## Main path

1. Start an approved operation with the supported cancellation and execution policy.
2. Cancel before completion and inspect whether commit occurred or its outcome is unknown.
3. Resolve unknown status by operation identity before another attempt.
4. If eligible, request undo and validate access, conflicts, and reversible data before applying it.

## Result

Interruption and undo have explicit outcomes; neither duplicates a write nor pretends to reverse a payment.

## Recovery and alternatives

Committed data remains until safe correction or genuine undo. Later edits, revoked access, task expiry, and partial batches can make undo unavailable. Long-running support is not unlimited execution.

## Decisions

Use the shared durable commit/replay boundary. Eligible undo is a separate version-checked local inverse; deletion uses 30-day trash. Stale or unsupported inverse actions stay unavailable. Conditional OS undo/cancellation APIs require runtime evidence.
