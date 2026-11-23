# Proposal

## Why

On 2026-11-22 the owner decided the order of the category chips in the entry form: by frequency, with the categories that the person chose most often recently first, computed from the records ([product decisions](../../../docs/product-decisions.md), Category order for the form chips; DESIGN.md section 6). No contract states the order. On 2026-11-23 the owner set "recently" to the last 90 days and kept the order of a tie by name. The code already counts the uses of each category and orders a tie by name, but it counts all records.

## What Changes

- A contract for the six category chips: the categories that the records of the space use most come first, and the order needs no stored field.
- A tie has a fixed order, by name.
- The count covers the records of the last 90 days. With no record in the period, the order is by name.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `service-models`: a new requirement for the order of the category chips in the entry form.

## Impact

- Code: `Sources/VeyrandiApplication/Entry/NativeEntryCategoryChips.swift` and its tests. The view does not change.
- No schema change and no new stored field.
- Documents: DESIGN.md section 6 and `docs/product-decisions.md` lose their "not built" notes.
