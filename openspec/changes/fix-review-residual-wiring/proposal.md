# Proposal

## Why

The first review fix wave left residual items in the wiring cluster. Three validators and capture helpers exist but have no production caller or miss a rule (external account binding uniqueness, deposit received interest, deposit input capture). One validator ignores a state its spec requires (cross-space side events). Three engine inputs are still ignored or ambiguous (balanced debt and transfer principal as paid coverage, estimate revisions and quote expiry, provisional carry gap text). Three test gaps remain (debt payoff gap arrays, multi-trash command, same-revision recurrence terms, long compounding schedule).

## What Changes

- Evidence matching accepts external account bindings in its records and rejects a read whose active bindings claim one external account identity twice. `ExternalAccountBinding.requireUnique` gets its first runtime caller.
- `DepositCalculationInput` gains the ledger events that hold received interest. `DepositEngine.evaluate` validates the agreement links against them and rejects a received interest component whose event date is outside the opening and maturity dates. **BREAKING**: `DepositAgreement.validateReceivedInterest` takes the deposit date range.
- `DepositEngine.evaluate` captures the values that change its result (dates, principal, close-early flag, cash flows, policy values, received interest events), as `DebtEngine` does.
- `CrossSpaceTransfer.requireSideEvents` rejects a side event without financial effect, as its spec states. The docs record that the future paired command must call it before it commits both sides.
- `FinancialEngineRead.validatePlanning` judges the direction of a balanced `debtPrincipal` or `transferPrincipal` coverage component on the movements outside credit accounts. A card repayment can now back paid coverage of a payable obligation. **BREAKING**: the open question in the docs is closed, and one test changes its expectation.
- `PlanCostEngine` reads `EstimateRevision` records: it prices an estimate-priced component from the effective revision and lists an "expired estimate" gap when the revision expired before the cutoff day. **BREAKING**: `PlanCostInput` gains `revisions`.
- The provisional budget carry gap names the period that the carry comes from.
- Tests: exact gap arrays for debt payoff, same-revision recurrence terms in the obligation calendar, and a bounded long daily-compounding deposit. The multi-trash command is already covered.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `service-models`: ADDED requirement for binding uniqueness in the evidence matching read.
- `capital-life-models`: ADDED requirements for deposit received interest and deposit input capture.
- `financial-values`: MODIFIED requirement `Single-direction coverage components`.
- `planning-models`: ADDED requirement for estimate revisions and expiry; MODIFIED requirement `Rollover from unfinished periods`.
- `ledger-models`: MODIFIED requirement `Bilateral side event reconciliation`.

## Impact

Sources in `Sources/VeyrandiCore/Domain/Integration/`, `Capital/`, `Planning/`, `Calculation/` and `Ledger/CrossSpaceTransfer.swift`. Tests in the matching `Tests/VeyrandiCoreTests` folders. Docs: `docs/financial-engines.md`, `docs/remaining-financial-calculations.md`, `docs/domain-model.md`. No new dependency, target, migration or compatibility path. The app is unpublished, so changed contracts update every call site and test directly.
