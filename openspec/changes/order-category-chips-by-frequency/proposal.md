# Proposal

## Why

On 2026-11-22 the owner decided the order of the category chips in the entry form: by frequency, with the categories that the person chose most often recently first, computed from the records ([product decisions](../../../docs/product-decisions.md), Category order for the form chips; DESIGN.md section 6). No contract states the order. The code already counts the uses of each category in all records of the space and orders a tie by name, but it has no period for "recently".

## What Changes

- A contract for the six category chips: the categories that the records of the space use most come first, and the order needs no stored field.
- A tie has a fixed order, by name.
- A period for "recently", after the owner gives its length. Until then the count covers all records, as the code does.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `service-models`: a new requirement for the order of the category chips in the entry form.

## Impact

- Code: `Sources/VeyrandiApplication/Entry/NativeEntryCategoryChips.swift` and its tests. The view does not change.
- No schema change and no new stored field.
- Documents: DESIGN.md sections 6 and 15 when the period is decided.
