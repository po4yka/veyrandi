# Proposal

## Why

A code review of the calculation foundation area (program, graph, evaluator, basis, datum, exchange selection, financial context and engine reads in VeyrandiCore) produced 21 findings. Eighteen are confirmed and three are uncertain (F215, F236 and F240); each uncertain finding starts from a test and is fixed only if the test reproduces it. The findings show that an invalid program is accepted or rejected depending on data completeness, that same-date direct and inverse FX quotes fail with a conflict although a direct quote exists, that context equality depends on the order of rates and fields, that failure text grows without bound, and that several hot paths scan whole lists for each operand. Several rules the code already follows have no test.

## What Changes

- Check operand kinds and declared units on every present operand before a missing operand short-circuits an operation, and report a non-rate or non-money conversion operand as an invalid value, not as a currency mismatch. (F218, F238)
- Make a missing input field impossible to read as a known label: `CalculationInputValue.datum` returns no datum for a missing field. (F220)
- Bound the unavailable reason and the partial coverage list to ten sorted entries plus a count. The structured gaps stay complete in the basis and the trace. (F245)
- Reject a `.missing` literal whose gaps are not recorded in the basis. (F242)
- Index resolver inputs and gaps once instead of scanning them for each operand. (F221)
- Check dangling step references before the reachability count so the error does not depend on a count coincidence. (F769)
- Record the decision that the in-process input order uses the module-qualified type name, and that a persisted order needs an adapter tag. No code change. (F23)
- Exchange selection: build the selection in one pass without a sort and skip the uniqueness re-check for the already validated context rates; rename `preferredSource` to `allowedSource` because it is a hard filter; prefer a direct quote to an inverted quote on the same date and manual status; keep the conflict for disagreeing quotes of the same orientation. **BREAKING**: `ExchangeSelectionPolicy.preferredSource` becomes `allowedSource` (no caller outside the declaration). (F241, F214, F668, F215)
- Record that same-code currencies cannot differ in precision since the pinned currency catalog, with a regression test. (F225)
- Sort context rates by ID and captured input fields by name in the context initializer so equality and merge do not depend on caller order. (F230, F227)
- State and test that engine reads replace ledger-owned records with the ledger, as the existing boundary test requires. No code change. (F224)
- **BREAKING**: `FinancialInputCapture.record` throws when the metadata space differs from the reference space. (F239)
- **BREAKING**: `FinancialCalculationResult.inputValue(name:)` takes the current read basis and fails with a conflict when the result is stale. (F240)
- Make planning validation near-linear: group coverage and movements once, pass each obligation only its own coverage, and group coverage by component inside `CoverageValidation.validateActualCoverage`. (F228)
- Record that a balanced mixed-sign component cannot back `PaidCoverage` (rejected by design; the failure reproduces and the fail-closed rule is kept), pin it with a test, and name the open question for the Planning area. No code change. (F236)
- Add the missing exchange selection boundary tests. (F226)

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `financial-values`: ADDED requirements for operand checks that do not depend on data completeness, bounded calculation failure text, basis-consistent missing literals, direct-over-inverse exchange precedence, a hard source restriction, order-independent calculation context equality, checked input capture and result projection, and scalable planning validation.

## Impact

Sources in `Sources/VeyrandiCore/Domain/Calculation/` and tests in `Tests/VeyrandiCoreTests/Calculation/` and `Tests/VeyrandiCoreTests/FinancialCalculations/`. Small mechanical edits outside the owned directories: `Planning/Obligations.swift` (`validateActualCoverage` grouping), `Analytics/PortfolioReturnExchange.swift` (use the validated-rates selection), and the call sites of `FinancialInputCapture.record` and `inputValue(name:)` in the Life, Capital, Planning, Analytics, Reporting and Integration sources and their tests. Docs: `docs/calculation-foundation.md`, `docs/remaining-financial-calculations.md`, `docs/currency-rate-source-research.md` and `docs/financial-engines.md`. No new production dependency, target, migration or compatibility path. The app is unpublished, so the breaking API changes update every call site directly.

Not changed here: the pivot-path conflict in `FXConversion.resolve` that F668 mentions belongs to the Exchange area and is reported to the orchestrator. The decision on a stable entity tag (F23) needs a change in Primitives and 141 conformances; it is named as a recommendation in the design.
