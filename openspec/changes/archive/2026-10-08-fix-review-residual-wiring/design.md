# Design

## Context

See proposal.md. The items come from the review report cluster "wiring". Pure Core code only: no store, network, UI or concurrency change. All types stay immutable and `Sendable`. The pre-release policy applies: contracts change directly and every call site and test is updated.

Public test boundaries: `EvidenceMatchingEngine.candidates`, `DepositEngine.evaluate`, `CrossSpaceTransfer.requireSideEvents`, `FinancialEngineRead.validatePlanning`, `PlanCostEngine.evaluate`, `BudgetEngine.evaluate`, `DebtPayoffEngine.evaluate`, `ObligationCalendar.expand`.

## Goals / Non-Goals

- Goal: every validator named in the items has a production caller or a documented call site, and every ignored input is either read or rejected.
- Non-goal: a paired bilateral command (the ledger still fails closed for side events), a forecast change for balanced coverage, a store boundary for bindings, rounding policy changes for deposits.

## Decisions

### External account binding uniqueness

No store boundary exists in Core. The only read that handles integration records and validates them is `EvidenceMatchingEngine.candidates`. Decision: `EvidenceMatchingRecords` gains `accountBindings` (default empty). `validate` checks unique binding IDs, the space of each binding, and calls `ExternalAccountBinding.requireUnique`. The bindings join the captured inputs. Matching itself does not use them: the evidence identity strings are not typed as an `ExternalAccountIdentity`, so a join would be a guess.

### Deposit received interest and its date range

`validateReceivedInterest` had no caller because `DepositCalculationInput` carried no events. Decision: add `events: [LedgerEvent]` (default empty) to the input. `DepositEngine.evaluate` calls `agreement.validateReceivedInterest(events, within: opened...maturity)` after the space checks and before the inactive and not-yet-open returns, so a bad link fails in every state. The method now maps each component to its event, requires the event and the component in the agreement space, requires the interest purpose and financial effect, and requires the event financial date inside the range (error `outOfRange("deposit received interest date")`). The links do not change amounts: the spec says estimates never record received interest. Only the events that hold a linked component are captured.

### Deposit input capture

`DepositEngine` captured record revisions only, so two evaluations with different values shared inputs. Decision: a new internal `DepositInputCapture` follows `DebtInputCapture`. The agreement record carries `opened`, `maturity`, `principal`, `closeEarly`, the sorted cash flows (`cashFlow.N.date`, `cashFlow.N.amount`) and the received interest links. Each terms record carries its dates, `annualRate`, `userTaxRate`, `interest`, `dayCount` and `earlyWithdrawal` (case label plus `earlyFee` money or `earlyReplacementRate` quantity). The cutoff is already part of the result context.

### Cross-space side events (F84)

The pure check `CrossSpaceTransfer.requireSideEvents` exists with tests. Two gaps remain. First, the spec says both events SHALL have financial effect, and the code does not check it: a trashed side event passes. Decision: reject a side event without financial effect with `invalidState("bilateral side event")`. Second, no paired command or bilateral commit exists: single-book commands fail closed for side events (`bilateralSideRequiresPairedCommand`). Decision: do not invent a commit path. `docs/domain-model.md` records that the future paired command must call `requireSideEvents` with both assembled events, before it commits both sides and the correlation.

### Balanced principal as paid coverage (F236)

`PlanningReadValidation.direction` required one sign across all movements. A balanced `debtPrincipal` component (cash out, card in) therefore never backed a payable. The ledger already requires a balanced `debtPrincipal` component to have a credit-account side (`validateBalancedDebtAccounts`), so the counter side is identifiable. Decision: for a component with purpose `debtPrincipal` or `transferPrincipal` whose movements net to zero in every currency, drop the movements on credit-account units, then apply the old rule to the rest, which must be non-empty. All other components keep the old rule. An own-account transfer between two non-credit accounts has no identifiable counter side and still fails, as `ForecastTransferCoverageTests` expects. The direction check receives the credit units and the component purposes from the ledger, which `effects` already holds.

The forecast run (`ForecastRunState.captureActuals`) has the same single-sign rule. `ForecastRecords` carries units but no accounts, so it cannot find credit units. Decision: leave the forecast rule unchanged and record it as a follow-up in the docs, so that `validatePlanning` and the forecast differ until `ForecastRecords` carries account types.

### Estimate revisions and expiry (F345)

Documentation said that marking stale costs needs an effective-revision rule and an as-of instant. Decision: `PlanCostInput.revisions` (default empty). The as-of instant is the cutoff day in UTC: `FinancialDate` has no zone, and UTC keeps the result independent of the device zone. A revision is current when it was observed before the end of the cutoff day, and expired when `expiresAt` is earlier than the start of the cutoff day, so a quote that expires during the cutoff day is still valid on that day. The effective revision is the latest observation, then the higher record revision, then the lower ID. It replaces `pricing.estimate`. A unit-priced component cannot take a revision, because the pricing rule already forbids a unit price together with an estimate range; an active revision for one fails with `invalidValue("estimate revision unit price")`. Validation covers all revisions: unique IDs, space, and a component in the input (`missingReference("estimate revision component")`). An expired effective revision adds the gap `expired estimate <component id>` with the cost kind and keeps the values. Revisions are captured with `observedAt`, `expiresAt` (as ISO 8601 labels) and the range endpoints.

### Provisional carry gap (F332 remainder)

`BudgetCalculationState` gains `carrySource`, the period whose rollover produced the current carry. The inner gap text becomes `budget carry provisional from <source period ID>`; the existing attribution step still appends ` period <receiving period ID>`. Existing tests that match the old text change to the new text: the rule changed.

### Test gaps (F826, F784 remainders)

The debt payoff infeasible-minimum test uses `contains`; it now compares the whole array. The multi-trash command is already covered by `multipleRemovalOperations` (ledger-core F748), so no new test is added there. A same-revision `RecurrenceTerms` calendar test and a long daily-compounding deposit test (bounded by a time limit, as for the ledger scale test) are added. If either test is red, the production defect is fixed in this change.

## Risks

- Changing `validateReceivedInterest` and `PlanCostInput`/`DepositCalculationInput` initializers breaks callers; all callers are in this repository and tests.
- The UTC reading of the cutoff day can differ from the user's local day by hours. The docs state it.
