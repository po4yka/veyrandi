# Design

## Context

The first fix wave covered most of the five items. Each decision below starts from the code at `origin/main`. Pre-release policy applies: contracts change directly and no compatibility path stays.

## Decisions

### Entry precision (F642)

Decision: call `requireEntryPrecision` in `ObligationTerms.init` (due), `DebtDefinition.init` (principal), `SplitBill.init` (total), `BillShareDefinition.init` (amount), `BusinessAllocationDefinition.init` (share) and `ManualTaxRule.init` for a fixed method. `Sources` holds no caller that builds these records from a calculation, so no exact intermediate flows into them. The review of this change found that the same rule applies to the other user-entered amounts, so `CoverageAmounts` (obligation and actual money), `DebtSettlementAmounts` (principal, interest, fees and actual money), `DebtPayoffLoan` (minimum and dated fees) and the debt opening fees in `DebtCalculationInput` check precision too. The opening fees are checked in `DebtCalculationInput.init`, next to their currency and sign checks, so `DebtCalculationPolicy.init` stays non-throwing. `StatementBasis` already checks its balance and minimum payment. No amount in these records is a calculated intermediate: the debt engine keeps interest and fee balances as exact rationals and never builds a settlement from them. A test that needs a sub-minor balance must derive it from a calculation, such as accrued interest, and not from an entered amount. The ordering inside each constructor keeps the existing error first (a negative or zero amount throws its own error before precision), so existing error expectations stay valid.

### Trash timestamps (F8)

Decision: `RecordMetadata.init` requires `updatedAt >= removedAt` for a trashed state, with the error `invalidValue("removal timestamp")` that the removal checks already use. The 30-day window is already the single constant `LifecycleState.recoveryWindow`, and `TrashGroup` derives `purgeAfter` from it, so no code change is needed there. The tests in `RecordMetadataTests` and `LedgerRecoveryTests` pin both. Fixtures that pair a late `removedAt` with the default `updatedAt` (equal to `createdAt`) now fail. Each fixture is corrected by giving the metadata an `updatedAt` equal to the removal time, which is the true state of a record that was just removed. No assertion is weakened.

### Non-finite instants (F101)

Already done. `EvidenceObservation.init` rejects a non-finite `observedAt` with `invalidValue("observation time")`. `AttachmentDescriptor.init` rejects a non-finite `expiresAt`. `MatchDecision` and `CounterpartyAlias` reject a non-finite `reviewedAt`. Tests exist in `LedgerEvidenceTests` and `LedgerCaptureTests`. This change records the check and adds no code.

### Reconciliation basis (F97)

Decision: remove `dateBasis` from `ReconciliationBasis` (parameter, property and the `invalidValue("reconciliation date basis")` guard). `LedgerBook.reconciliationAdjustment` stops reading it. The financial date is the only possible basis, so a property that can hold one value only adds a failure path. The rejection of an adjustment on a zero difference already exists in `Reconciliation.init` and is covered. Alternative: keep the parameter until a second basis exists. Rejected: pre-release policy prefers the direct contract change, and the parameter can return with its second value.

### Draft and rule report exclusion (F612)

`LedgerEventAnnotations.excludedFromReports` exists and the report engine honors it, but no Core code builds the annotations of an accepted draft, and no code applies a resolved `RuleAction` to an event. The domain has no draft-to-event command yet, so the smallest wiring is one pure method that such a command will call: `DraftReviewDetails.annotations(applying rule: RuleAction?, conversionRates:, transferTopology:)`. It copies the note and sets exclusion to `details.excludedFromReports || rule?.excludedFromReports == true`. Explicit exclusion wins because a `Bool` choice has no value that overrides an exclusion; an OR is the only merge that keeps the rule that "explicit exclusion wins". `ClassificationRule.resolveMatched` already merges equal-rank rules with the same OR. Rule category and tags are not applied here: no consumer exists, and the finding names exclusion only.

### Follow-up: draft acceptance wiring (F612)

`DraftReviewDetails.annotations(applying:)` has no production caller because the domain has no draft acceptance command. When that command is added, it MUST build the accepted event annotations with this method and the matched rule action, and its tests MUST cover a review exclusion and a rule exclusion end to end. The lint rules forbid a TODO comment, so this design note and the task list carry the follow-up.

## Risks / Trade-offs

- Fixture corrections for F8 touch many test files. Each edit sets `updatedAt` only; run the full suite to find them.
- The annotations method has no production caller yet. It is the public boundary for the future draft acceptance command, and the test calls it through that boundary.
