# 0071. Folder order in VeyrandiCore Domain

Status: Historical. The [current folder order](../architecture/module-contracts.md#direction-inside-each-target)
supersedes the remaining cycles and proposals below.

## Context

The `module-cycle` check of [code quality](../code-quality.md#structure) treats
each folder of `Sources/VeyrandiCore/Domain` as a unit. Seven folders used each
other in a circle: `Calculation`, `Capital`, `Ledger`, `Life`, `Planning`,
`RecoveryRestore` and `Reporting`. No folder of the circle could be read, tested
or moved to its own target without the other six.

Most ties came from a type in the wrong folder. The calculation records were in
`Life`, but `Calculation` evaluates them. The contexts and places were in `Life`,
but the ledger catalog and its commands hold them. Two reads of the ledger book
were in `Calculation` and `Reporting`, but they read `LedgerBook`. The planning
read was in `Calculation`. The general validation helper was named
`PlanningValidation` and was in `Planning`, but all folders used it.

## Decision

The folders of the old circle have this order, from the lowest layer:

1. `Calculation`: the read basis, the calculation context, the calculation
   programs and the calculation records (`CalculationSnapshots.swift`). It uses
   only the value folders (`Primitives`, `Numerics`).
2. `Ledger`, `Capital`, `Planning`: the book and its records. These three
   folders are still one circle; see the consequences.
3. `Reporting` and `RecoveryRestore`, then `Life`: the engines and processes
   that read the book. No lower folder uses them. `Life` uses `Reporting`.

These moves put each type in the folder of its concept. No type, behavior,
stored format or wire format changes:

- `Sources/VeyrandiCore/Domain/Calculation/CalculationSnapshots.swift` to `Calculation`: `CalculationDefinition`,
  `CalculationInputValue`, `CalculationInputRevision`, `CalculationSnapshot` and
  their values are calculation records.
- `Sources/VeyrandiCore/Domain/Records/Journal/Contexts.swift` to `Ledger`: `Context`, `ContextLink` and `Place` are
  record dimensions of the ledger catalog, as `Tag` and `Category` are.
- `Sources/VeyrandiCore/Domain/Ledger/FinancialEngineRead.swift` and `Sources/VeyrandiCore/Domain/Ledger/FinancialLedgerRead.swift`
  to `Ledger`: both are a validated read of `LedgerBook`.
- `Sources/VeyrandiCore/Domain/Ledger/FinancialPlanningRead.swift` to `Planning`: it reads and validates
  the planning records.
- `Sources/VeyrandiCore/Domain/Ledger/ImportedLedgerReceipt.swift` and
  `Sources/VeyrandiCore/Domain/Ledger/LedgerRestoreReferenceKind.swift` to `Ledger`: a
  `LedgerCommandOperation` holds the receipt, and the receipt compares the kind
  of each `LedgerEntityReference`.
- `PlanningValidation` is split. The general checks (`unique`, `name`,
  `nonnegative`, `fraction`, `total`, `conversion`) are `DomainValidation` in
  `Numerics/DomainValidation.swift`, next to `MoneyCalculations`. Only the
  component order of funding and obligations stays `PlanningValidation` in
  `Planning`.

## Consequences

- The circle has 3 folders, not 7. `Calculation`, `Life`, `Reporting` and
  `RecoveryRestore` can be read and tested in this order.
- A new type goes into the lowest folder whose concept it is. A type that a
  lower folder needs is in the wrong folder; move it, and do not add a protocol
  only to hide the use.
- The circle of `Ledger`, `Capital` and `Planning` stays. It needs a design
  decision:
  - `Ledger` uses `Capital` and `Planning`: `LedgerBook` holds the capital and
    planning catalogs, `LedgerEntityReference` names their records, and the
    command working read validates their commands. `Capital` and `Planning` use
    `Ledger`: their records name accounts, units, events and components.
    Proposal: keep in `Ledger` only the journal (accounts, events, components,
    commands as data), and move the book aggregate, the command working read and
    the record references to a folder above all three record folders.
  - `Planning` uses `Capital` (`ObligationOwner` names `Debt` and
    `InstallmentAgreement`), and `Capital` uses `Planning` (`Debt` names a
    `FundingTarget`, deposits use `RecurrenceSchedule`, an installment builds an
    `Obligation`). Proposal: move `RecurrenceSchedule` to a value folder, and
    decide whether an installment plan is a capital record or a planning
    record.
