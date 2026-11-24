# Proposal

## Why

Approve of a planned occurrence saves a record at once, and the person has no way to take it back in place. On 2026-11-22 the owner decided that the same glass undo banner as for records and budgets shows after Approve ([product decisions](../../../docs/product-decisions.md), Undo of an approval; DESIGN.md section 5).

## What Changes

- After a successful Approve, Planning shows the undo banner with the message, Undo, and Close.
- Undo deletes the record that Approve created and returns the occurrence to pending.
- Undo changes nothing when the record or the plan changed after the approval, and it says so.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `planning-models`: a new requirement for the undo of an approved occurrence.

## Impact

- Code: `Sources/VeyrandiApplication/Planning/NativeOccurrenceApprovalUndo.swift` (an inverse command of Approve), the Planning occurrence sheet, the record undo notice and its banner, and one ledger rule in `Sources/VeyrandiCore/Domain/Planning/RepeatingPayment.swift` (an update can drop a stored entry whose outcome is a record).
- Text: one banner message and one stale-state message in the String Catalog, in English and Russian.
- No schema change: the record and the occurrence outcome already exist.
