# Tasks

## 1. Financial values and identity

- [x] 1.1 Observe behavioral red tests for strict decimal parsing, financial dates and scoped references; record commands and actual failures.
- [x] 1.2 Implement checked values, revisions, metadata and Space; verify green and invalid/overflow boundaries.
- [x] 1.3 Observe red for half-even conversion and largest-remainder allocation, then implement and verify independent examples.
- [x] 1.4 Document shared APIs and finite precision in the model inventory; verify no dependency or persistence coupling.

## 2. Ledger models

- [x] 2.1 Observe behavioral red for movement/reference integrity and as-of opening/future rules; record evidence.
- [x] 2.2 Add all ledger/classification/evidence/draft/import/command/trash/bilateral records and pure checks; verify green and each ledger scenario.
- [x] 2.3 Verify the ledger inventory and reviewed retry/refund/trash cases; record model versus storage limits.

## 3. Planning, capital and life

- [x] 3.1 Observe behavioral red for coverage/funding, installment/bill shares and shift/range invariants; record evidence.
- [x] 3.2 Add all planning, capital and life records with typed relations and local calculations; verify green, unknown inputs and invalid relationships.
- [x] 3.3 Verify complete model inventory and CalculationSnapshot provenance; record what needs a later application/persistence layer.

## 4. Services and protected metadata

- [x] 4.1 Observe behavioral red for expired/cross-scope grants, incomplete cursors and consent mismatch; record evidence.
- [x] 4.2 Add all integration, security, AI, statistics, automation, experience and archive records and pure validation; verify green.
- [x] 4.3 Verify no secret fields or external execution; map all service records in the model inventory and retain runtime gates.

## 5. Integration and publication readiness

- [x] 5.1 Review combined model inventory and update architecture/testing status; verify exact coverage and Planned catalog status.
- [x] 5.2 Regenerate Xcode project for new test sources and run ./tools/check.sh; verify project parity and all host tests.
- [x] 5.3 Run ./tools/analyze.sh and the complete dedicated Simulator gate; record actual outcomes and coverage limits.
- [x] 5.4 Run structured review, inspect intended staged diff and confirm main/remote publication readiness; preserve unrelated work.

Commit and push only after observed checks under the owner's explicit request.
Report the resulting remote/local identity in the handoff.
