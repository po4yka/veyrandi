> Naming notice (2026-10-06): Product names, paths, and command examples
> below use the current Veyrandi identity. These are normalized historical
> examples, not new command runs. Recorded dates and outcomes are unchanged.
> The original text is retained in `.local-output/veyrandi-rename/originals/`.

# Ledger model evidence

Observed on 2026-10-03. Scope: immutable Core values and pure validators in
`Sources/VeyrandiCore/Domain/Ledger/`, with public-boundary Swift Testing tests.
No persistence adapter, saved app ledger, network, sync, payment or UI behavior
is implemented by these records.

## TDD boundary and isolated build

The first runs could not compile while shared types and other worker files were
in progress. Missing Hashable/DomainEntity, a FundingSource name collision,
missing CalculationSnapshot and later throwing DateRoles call sites were build
failures. They are not behavioral red evidence.
The first lifecycle green attempt also could not compile because an Integration
test used an ambiguous Attachment name. That file's owner corrected it. The
next complete-module Ledger run compiled and passed.

For the first cycles, an ignored package at `.local-output/ledger-contract`
used symbolic links to the actual Ledger and Primitives sources, actual
IdentityAccess source, and actual Ledger tests. It had no substitute types,
stubs or copied implementations. Its purpose was only to observe bounded
red/green while the whole module was under construction. The final run used
the complete repository package.

Command A:

```sh
swift test --package-path .local-output/ledger-contract \
  --scratch-path .local-output/ledger-contract-build --filter LedgerBoundaryTests
```

Command B:

```sh
swift test --package-path .local-output/ledger-contract \
  --scratch-path .local-output/ledger-contract-build --filter LedgerBalanceTests
```

## Observed cycles

| Test boundary | Command | Observed red | Minimal change and observed green | Local log pair |
| --- | --- | --- | --- | --- |
| `zeroMovementRejected` | A | Expected an error but AccountMovement accepted zero; denomination case passed. | Add nonzero validation after scope/currency/precision validation. Two tests passed. | `ledger-red.log`, `ledger-green.log` |
| `classificationTotalRejected` | A | Event accepted category parts 80+39 for component120. | Validate grouped split totals at event construction. Three tests passed. | `ledger-split-red.log`, `ledger-split-green.log` |
| `missingConversionRejected` | A | Foreign account movement was accepted without retained FX basis. | Require a matching accepted currency-pair basis. Four tests passed. | `ledger-fx-red.log`, `ledger-fx-green.log` |
| `invalidExpenseMovement` | A | Expense120 accepted movement-119 and movement+120; two assertion issues. | Reconcile component money and validate debit/credit direction. Five tests passed, including two parameterized cases. | `ledger-amount-red.log`, `ledger-amount-green.log` |
| `duplicateEventRejected` | B | One repeated event ID counted twice in balance. | Reject duplicate event identity in the balance input. Three tests passed. | `ledger-balance-red.log`, `ledger-balance-green.log` |
| `archiveAndOpeningTrash` | B | Archived expense was omitted; trashed opening was still used. Two assertion issues. | Exclude only trashed actuals and report unavailable trashed opening. Repository Ledger filter passed nine tests. | `ledger-archive-red.log`, `ledger-archive-green.log` |
| `negativeDraftRejected` | Repository LedgerRecoveryTests filter | Complete draft accepted negative entry magnitude. | Require positive magnitude at review boundary. One test passed. | `ledger-draft-red.log`, `ledger-draft-green.log` |
| `foreignBilateralNeedsBasis` | Repository LedgerTransferTests filter | Foreign bilateral transfer accepted no conversion basis. | Retain terms and verify pair and converted amount. One test passed. | `ledger-crossspace-red.log`, `ledger-crossspace-green.log` |
| `preciseFiatPartsRequired` | Repository LedgerBoundaryTests filter | Actual component and category share accepted EUR1.001; two assertion issues. | Require fiat entry precision for both values. Six tests passed. | `ledger-quantum-red.log`, `ledger-quantum-green.log` |
| `reviewScope` | Repository LedgerRecoveryTests filter | Draft accepted tag reference from another space. | Validate review associations, also at template construction. Six tests passed. | `ledger-review-red.log`, `ledger-review-green.log` |
| `localSideRequired`, `currencyCodeIdentity` | Repository Ledger filter | Local transfer accepted no credit; account accepted two EUR units with conflicting precision and reused unit ID. Three assertion issues. | Default local topology requires complete distinct sides; bilateral one-side events need explicit typed topology. Unit uniqueness uses ID and currency code. Twenty-five tests passed. | `ledger-topology-red.log`, `ledger-topology-green.log` |
| `aggregateRefundLimit`, `sameCurrencyRateRejected`, `rateObservationFinite` | Repository Ledger filter | Links60+60 exceeded received100 without error; USD2 to USD3 was accepted as FX; infinite observedAt was accepted. Three assertion issues after successful compilation. | Sum all refund allocations against received cash; reject equal fiat codes for FX; require nonempty rate source and finite observation time. Thirty-two tests passed, including retained-bank-date and original-currency refund regressions. | `ledger-final-gaps-red.log`, `ledger-final-gaps-green.log` |
| `refundTrashCoverage`, `partialTrashRejected`, `removalTimeFinite` | Repository LedgerLifecycleTests filter | Trashed link still consumed coverage; event accepted four partial deletion cases; trash accepted infinite, negative infinite and NaN times. Eight assertion issues in three tests. | Validate every link's identity/scope, sum only retained financial effects, require matching event/child financial lifecycle, and reject nonfinite removal/purge times. Complete-module Ledger run passed36 tests. | `ledger-lifecycle-red.log`, `ledger-final.log` |

Repository filter commands in the table use:

```sh
swift test --scratch-path .local-output/ledger-swift --filter LedgerRecoveryTests
swift test --scratch-path .local-output/ledger-swift --filter LedgerTransferTests
swift test --scratch-path .local-output/ledger-swift --filter LedgerBoundaryTests
swift test --scratch-path .local-output/ledger-swift --filter Ledger
```

All named logs are under `.local-output/`. They contain synthetic values only
and are not committed. Existing structural validators received regression
coverage; no unobserved red is claimed for them.

## Final focused validation

```sh
swift test --scratch-path .local-output/ledger-swift \
  -Xswiftc -warnings-as-errors --filter Ledger
```

Observed: 36 tests in seven suites passed. Log: `.local-output/ledger-final.log`.
This is a complete-module compilation with a focused Ledger test selection,
not the final repository or Simulator gate. Parent owns those final gates.

Owned files were formatted with `xcrun swift-format format --in-place` and
checked with `xcrun swift-format lint --strict` on the 19 owned Swift files.
Observed exit zero. SwiftLint ran with `--strict --quiet
--use-script-input-files`, using only those 19 absolute file paths in
SCRIPT_INPUT_FILE variables. Observed exit zero; log:
`.local-output/ledger-owned-lint.log`. No global rule was weakened.

## Scenario coverage

| OpenSpec scenario | Public tests and independently stated outcomes |
| --- | --- |
| Multiple currencies and meaningful movements | `multipleCurrencyUnits`, `currencyCodeIdentity`, `movementDenomination`, `zeroMovementRejected`, `preciseFiatPartsRequired`, `classificationTotalRejected`, `invalidExpenseMovement`: EUR/USD units coexist; duplicate IDs/codes, zero/wrong-currency/over-precision and unreconciled effects fail. |
| Opening and future cutoff | `dateAndTrashCutoff`: opening100 on Oct1, Sept expense20, Oct2 expense10, Oct5 expense25 and trashed expense50 give Oct3=90 and Oct5=65, with unknown pre-opening basis. `correctionAndSeparatePurchase` gives85 from opening100, corrected expense10 and distinct expense5. `archiveAndOpeningTrash` preserves archive effect and removes deleted anchor basis. |
| Retry and trash expiry | `replayBinding` returns the prior payload-bound outcome and rejects changed payload. `trashWindow` verifies 2,592,000-second retention, exact expiry and missing member rejection. These are pure result/restore checks, not durable-save or grouped-store proof. |
| Related ledger boundaries | `transferAndFee` retains EUR-100/USD+90 and EUR-2 fee; source balance-2, receiving balance90. `missingConversionRejected`, `localSideRequired`, `bilateralEventSide`, `bilateralCompletion` cover FX, local completeness, scoped one-side topology and acknowledgement/current-authority basis. |
| Review and provenance boundaries | `validImportSubset` accepts only the reviewed valid row; failed and duplicate rows cannot join that selection. `categoryHierarchy`, `ruleConflict`, `reviewScope`, `evidenceDates` cover cycles, conflicting equal-priority actions, private links and missing financial date without invented bank values. `overRefund` retains received120 and exposes excess20 over purchase100. |
| Retained financial bases | `aggregateRefundLimit` rejects combined120 against received100; `completeRefundAllocations` accepts60+40 and rejects duplicate IDs. `originalCurrencyRefundCoverage` keeps USD144 cash with EUR120 coverage at1.2 and flags EUR20 excess over EUR100 purchase; absent FX basis fails. `reconciliationBasis` keeps bank-value cutoff, computes100-95=5 and rejects another space. `sameCurrencyRateRejected` and `rateObservationFinite` reject ambiguous fiat metadata and infinite provenance time. |
| Grouped lifecycle | `refundTrashCoverage` releases deleted60 coverage beside live100, keeps archived coverage and checks deleted identity/scope. `partialTrashRejected` rejects deleted component, movement, split or event with retained siblings. `archiveVisibilityAllowed` permits archive/active visibility differences that preserve all financial effects. `removalTimeFinite` rejects infinite and NaN trash clocks. |

## Model inventory and remaining boundary

Records cover Account/AccountUnit/AccountOpening; LedgerEvent with components,
movements, classification and accepted conversion annotations; categories/tags/
counterparties and aliases/rules/templates; source observations/evidence links,
attachments and date roles; draft financial candidates and scoped review details;
imports with source identity/mapping/row outcomes; match decisions; command
identity/outcome/replay; grouped trash and typed technical/optional detailed
revision snapshots; correlated cross-space side, disclosure, conversion and
pending/complete/conflict values. Durable ID-bearing records conform DomainEntity.
Reconciliation and RefundLink have stable IDs and scoped metadata. Reconciliation
retains typed date basis; refund coverage retains original-currency money and
accepted conversion basis. Command and trash references include both records.

Validators do not prove atomic storage, restart recovery, remote enforcement,
cryptographic digests, file parser correctness or two-device completion. Adapters
must supply actual source identity, canonical payload digest and durable results,
then satisfy their separate acceptance contracts. No Codable, migration,
legacy decoder, persistence model or backward-compatibility path was added.
