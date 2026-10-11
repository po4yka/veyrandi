# Tasks

## 1. Event place reference

- [x] 1.1 Add Swift tests for an event at a place, an event without a place, and a place of another space; observe red.
- [x] 1.2 Add the optional place reference to `LedgerEventAnnotations` with the space check; observe green.

## 2. Spending by place

- [x] 2.1 Add Swift tests for a refund at a place, an excluded event at a place, two places with one name, and place group order; observe red.
- [x] 2.2 Carry the place on report rows and add the place grouping and its order; observe green.
- [x] 2.3 Add a Swift test that a reviewed draft place reaches the accepted annotations; observe red, then copy the place; observe green.

## 3. Root mockup

- [x] 3.1 Add mockup tests for refunds, excluded records, two places with one name, place search with a kept position, a typed place without a position, and the privacy text; observe red.
- [x] 3.2 Key places by id, aggregate with the ledger spending rules, add place search to the Location editor, and correct the privacy text; observe green.
- [x] 3.3 Update the handoff, the design index, and DESIGN.md section 8.

## 4. Integration

- [x] 4.1 Run strict spec validation, `./tools/check.sh`, `./tools/analyze.sh`, and the full mockup suite; record results in `evidence.md`.
- [x] 4.2 Review the scoped diff and run `git diff --check`.
