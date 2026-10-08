# Proposal

## Why

The first review fix wave left five validation and model items open. Obligation, debt, split-bill and business records still accept amounts below the minor unit. A trashed record can carry an update time earlier than its removal time. A reconciliation basis still takes a date basis parameter that only one value can satisfy. Draft acceptance and classification rules have no code that carries the report-exclusion choice onto the accepted event, so the setting that the report engine honors can never be set from a draft or a rule.

## What Changes

- Entry precision: `ObligationTerms.due`, `DebtDefinition.principal`, `SplitBill.total`, `BillShareDefinition.amount`, `BusinessAllocationDefinition.share`, a fixed `ManualTaxMethod` amount, `CoverageAmounts`, `DebtSettlementAmounts`, `DebtPayoffLoan` minimum and dated fees, and the debt opening fees fail with precision loss when they have more fraction digits than the currency allows. Calculated intermediates stay exact. (F642)
- Trash lifecycle: a trashed `RecordMetadata` requires `updatedAt >= removedAt`. The 30-day recovery window is already one constant (`LifecycleState.recoveryWindow`), and `TrashGroup` already derives its purge deadline from it, so only the timestamp rule is new. Fixtures that relied on the gap are corrected. **BREAKING**: a record built with an update time before its removal time is rejected. (F8)
- Non-finite instants: `EvidenceObservation.observedAt`, `AttachmentRetention.expiresAt`, `MatchDecision.reviewedAt` and `CounterpartyAlias.reviewedAt` already reject non-finite dates, and tests cover them. No change. (F101)
- Reconciliation: remove the `dateBasis` parameter and property from `ReconciliationBasis`. A reconciliation always uses the financial date, so the only possible value was `.financial`. The rejection of an adjustment on a zero difference already exists. **BREAKING**: `ReconciliationBasis.init` loses `dateBasis`, and `ReconciliationBasis.dateBasis` is removed. (F97)
- Report exclusion: add `DraftReviewDetails.annotations(applying:)`, which builds the accepted event annotations from the reviewed draft details and an optional matched `RuleAction`. The note is copied. Report exclusion is on when the draft review or the rule sets it, so an explicit exclusion wins. (F612)

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `planning-models`: ADDED requirement for obligation money entry precision.
- `capital-life-models`: ADDED requirement for debt, split-bill and business money entry precision.
- `financial-values`: ADDED requirement for trashed record timestamps.
- `ledger-models`: MODIFIED requirement "Consistent reconciliation record" (no date basis input); ADDED requirement for accepted event annotations.

## Impact

Sources in `Sources/VeyrandiCore/Domain/Planning/Obligations.swift`, `Capital/Debt.swift`, `Life/SplitBills.swift`, `Life/Business.swift`, `Primitives/RecordMetadata.swift`, `Ledger/ReconciliationModels.swift`, `Ledger/LedgerProjection.swift` and `Ledger/DraftReviewDetails.swift`, with matching tests. Docs: `docs/domain-model.md` and `docs/data-model.md` where a rule changes. No new production dependency, target, migration or compatibility path.
