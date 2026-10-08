# Evidence

Each behavior item records its test, command, observed red and observed green result. Test-only items state that no red is possible.

| item | test | command | red | green |
| --- | --- | --- | --- | --- |
| ExternalAccountBinding.requireUnique | EvidenceMatchingBindingTests (duplicate, inactive duplicate captured, foreign space, repeated id) | swift test --filter EvidenceMatching | after adding the `accountBindings` field without checks: all 4 tests failed with 5 issues (duplicates, repeated id and foreign space accepted; bindings not captured) | 18 tests passed in the EvidenceMatching filter |
| DepositEngine input capture | DepositCaptureTests (8 value variants, flow date, flow amount, fee amount, order independence) | swift test --filter DepositCaptureTests | 11 issues: every variant shared the captured inputs of the base run | `Deposit` filter: 52 tests passed |
| validateReceivedInterest wiring and date range | DepositReceivedInterestTests (inside dates incl. both edges, outside dates, wrong component, event captured); DepositScenarioTests.receivedInterestMustLinkToAnActiveInterestComponent (new signature) | swift test --filter DepositReceivedInterestTests, then --filter Deposit | after adding `events` to the input without a validator call: 6 issues (no error for dates before opening and after maturity, principal, trashed and missing links; event not captured) | `Deposit` filter: 56 tests passed |
| F84 cross-space side event reconciliation | LedgerTransferTests.removedSideEventFails (trashed source, trashed destination) | swift test --filter LedgerTransferTests, then --filter Ledger | 2 issues: a trashed side event passed `requireSideEvents`. The rest of F84 already existed (`sideEventsReconcileWithTransfer`: correlation, direction, identity, space, amount). No paired command exists, so there is no production call site; the docs record where the paired command must call it | `Ledger` filter: 193 tests passed |
