# Design

## Context

See proposal.md for motivation. The issue file is `calculation.json`: 18 confirmed and 3 uncertain findings. Each behavior fix starts from a failing public-boundary test. An uncertain finding (F215, F236, F240) starts from a test and is fixed only if the test shows the defect; the decision for each is below. Pure Core code only: no store, network, UI or concurrency change. All types stay immutable and `Sendable`. The pre-release policy applies: no migration, legacy decoder or compatibility shim; every call site changes in the same commit.

Public test boundaries:

- `CalculationEvaluator.execute` and `CalculationBasis` for program, graph, arithmetic, resolver and coverage text (F218, F238, F220, F245, F242, F221, F769). Tests live in `Tests/VeyrandiCoreTests/Calculation/`.
- `ExchangeSelection.select` and `FinancialCalculationContext.converted` for exchange rules (F241, F225, F214, F668, F215, F226). New file `Tests/VeyrandiCoreTests/Calculation/ExchangeSelectionTests.swift`.
- `FinancialCalculationContext`, `FinancialInputCapture` and `PlanningEngineCapture.merge` for order and capture rules (F230, F227, F239). New file `Tests/VeyrandiCoreTests/Calculation/FinancialCalculationContextTests.swift`.
- `FinancialEngineRead.fundingRead`, `forecastRead` and `validatePlanning` for engine reads (F224, F228, F236, F240). New file `Tests/VeyrandiCoreTests/Calculation/FinancialEngineReadContractTests.swift`.

Timing tests use the Swift Testing `.timeLimit(.minutes(1))` trait. They do not assert wall-clock time, because the trait cannot stop synchronous code. The red result of each performance test is a measured run time on the unchanged code, recorded in evidence.md.

## Goals / Non-Goals

- Goal: an invalid program fails the same way for complete and incomplete data, exchange selection never fails for a quote that has a clear precedence, context equality does not depend on caller order, and the hot paths grow near-linearly.
- Non-goal: a pivot-path rule for `FXConversion` (Exchange area), a stable entity tag (F23), splitting the funding and forecast record types (F224).

## Decisions

### Operand checks before the missing short-circuit (F218, F238)

`CalculationArithmetic.apply` returns a missing result as soon as one operand is missing, and `sum` skips missing operands. Because of that, a label operand or a wrong sum unit is rejected only after the data arrives. Alternative: validate kinds statically when the program is built. Rejected because an input operand has no kind before the basis resolves it. Decision: a new private `requireOperandKinds(operation, values)` runs first. For each present operand it checks the expected kind by position: quantity, ratio, rate, money amount or scalar. Missing operands are skipped. Binary operations then run only when nothing is missing, as before. `sum` always adds the present operands to its declared-unit total before it decides on the strict short-circuit, so a unit mismatch fails with data present or absent. A unit comparison between a present and a missing operand is not possible and is not attempted. `convert` loses its combined guard: a non-rate rate operand and a non-money amount throw `invalidValue("rate operand")` or `invalidValue("money operand")` in the kind check, and the remaining guard throws `currencyMismatch` only when the amount currency differs from the rate source.

### Missing input values (F220, F242)

`CalculationInputValue.datum` returns `CalculationDatum?` and is `nil` for `.missing`. Its callers are `requireScope` checks in the context and the resolved input, which call `datum?.requireScope`, and the resolver, which already handles the missing field first. The label text `"missing field ..."` disappears. A `.missing` literal is checked in `CalculationResolver.value`: after `requireScope` (so a foreign pointer still gives a scope mismatch), every gap must be in `basis.gaps`, otherwise `invalidValue("calculation gap outside basis")`. Alternative: reject missing literals in `CalculationProgram`. Rejected because a literal that repeats a recorded gap is harmless and the scope tests use the literal form.

### Graph error precedence (F769)

`CalculationGraph.ordered` checks dangling step references first. `requireReachable` then counts only ids that exist in the instruction map. The error for an unknown step no longer depends on the number of unreachable instructions.

### Bounded failure text (F245)

`CalculationProjection.descriptions` returns the first ten sorted descriptions plus one entry `"and N more gaps"` when there are more. The unavailable reason joins that list. Ten is a display bound, not a product rule. The structured gaps stay complete in `basis.gaps`, in each trace step `omitted` set and in the saved basis, so nothing is lost.

### Resolver indexes (F221)

`CalculationResolver` gets an explicit initializer that builds `inputs: [EntityPointer: ResolvedCalculationInput]` and `gaps: [EntityPointer: [CalculationGap]]` once. The per-operand gap filter then runs over the gaps of one record only. The field lookup inside one record stays linear in the field count of that record.

### Exchange selection (F241, F214, F668, F215, F226, F225)

F241: `select` becomes one pass to find the best eligible observation and one pass to check conflicts, with no sort and no intermediate array. The uniqueness check stays in the public entry because Reporting and Planning pass raw arrays. A new internal entry `select(pair:asOf:validatedRates:policy:)` skips it. The one-pass scan alone gave almost no gain: with 5,000 rates and 5,000 conversions the run time fell only from 16.7 s to 15.7 s (debug), because every conversion still scans all rates. The context therefore also keeps an `ExchangeRateIndex` that groups its rates by currency pair in either orientation, and `FinancialCalculationContext.selectedRate(pair:asOf:)` passes only that pair's rates to the internal entry. `converted` and `PortfolioReturnExchange.convert` use it. The index is derived from `rates`, so it is excluded from equality and hashing, and the context stays immutable. The run time of the same test fell to 0.65 s.

F214: `preferredSource` is a hard filter, so it is renamed `allowedSource`. The alternatives were an exemption for manual overrides or a ranking. Docs disagree ("restrict source" and "source preference"). The conservative option is the stated, simple one: the filter applies to every observation, and a manual override passes only when its source equals the allowed source. A caller that wants manual overrides to apply does not set the filter. The two docs are aligned to "restrict".

F668 and F215: the sort order becomes manual (when preferred), then date descending, then direct before inverted, then observation ID. Conflict checking compares only observations that have the same date, manual status and orientation as the selected one. A direct quote therefore wins over a rounded reciprocal quote of the same date, and a disagreement inside one orientation still fails. Alternatives: a tolerance (rejected because a financial tolerance is a product rule that the docs do not state, and it would let money differ silently), or "prefer the latest `observedAt`" for same-source intraday revisions (not adopted, because no doc states that revision rule; the conflict stays, which is the fail-closed option). F215 is uncertain: its first test (0.92 direct, 1.087 inverse on the cutoff) is red today because it throws a conflict, so the fix applies. The `FXConversion.resolve` direct-versus-pivot conflict named by F668 is in the Exchange area and is reported to the orchestrator.

F225: the foundation change pinned the currency catalog, and `Currency(code:minorUnits:)` rejects a precision that differs from the catalog. Two currencies with the same code can therefore no longer differ in precision, which removes the cause. Test only: a rate pair built from `Currency(code:)` matches `.eur` and `.usd` money.

F226: baseline tests for the current rules (age at the limit, future date, manual first, ID tie-break, inverse, conflict, source filter) are written before the F241 rewrite so they guard the rewrite. They live in the shared `ExchangeSelectionTests.swift`.

### Canonical context order (F230, F227)

`FinancialCalculationContext.init` sorts rates by observation ID string and rebuilds each input with its values sorted by field name. The `capturing` first-capture branch then needs no change, because every path ends in `init`. `PlanningEngineCapture.merge` and `CapitalGrowthModels.compare` keep their equality tests, which now hold for any caller order.

### Capture and projection checks (F239, F240)

F239: `FinancialInputCapture.record` throws `scopeMismatch` when `metadata.spaceID` differs from `reference.spaceID`. Trashed records stay capturable, because a freshness check on a trashed record is useful and `ResolvedCalculationInput` already rejects trash on the full-basis path. Alternative: derive the pointer from the metadata so the mismatch cannot be written. That is the better long-term shape but changes the same 46 call sites in a larger way, and `throws` gives the same safety. **BREAKING**: all 46 call sites in 14 source and test files add `try`. The compiler lists them.

F240 (uncertain): `inputValue(name:)` cannot reject a stale result today, so the first test is red by construction. The method becomes `inputValue(name:currentReadBasis:)` and calls `requireCurrent`. Alternative: carry the originating read in the returned value so `CalculationBasis` can verify it. Rejected: it changes `CalculationInputValue`, a stored snapshot type, for a hazard that one argument closes. **BREAKING**: four test call sites and one doc sentence change. Cutoff and currency are not checked: the result already carries its context, and the adapter chooses the cutoff of the basis.

### Engine read ownership (F224)

`fundingRead` and `forecastRead` replace ledger-owned collections on purpose, and `FinancialEngineReadTests.fundingAdapterDerivesCashFromLedgerInsteadOfCallerBalance` states it as the contract. Throwing for a non-empty supplied collection would reverse that test, so it is not done. No code change; the contract is accepted and recorded in tasks.md and evidence.md. A supplied value for a replaced collection is ignored without a signal. The contract is stated in `docs/financial-engines.md` and in the spec, and the missing forecast and events cases are tested. Recommendation for later (not done here): split the record types so the ledger-owned fields are not part of the caller type. That is an API refactor in the Planning area.

### Planning validation cost (F228)

The cost has three parts: `validateActualCoverage` filters all coverage for each component, `ObligationCalendar.status` repeats that validation for each obligation, and `direction` rebuilds all movements for each coverage link. Decision:

- `CoverageValidation.validateActualCoverage` groups active coverage by component once (a small edit in `Planning/Obligations.swift`; the signature stays).
- `validatePlanning` runs the global validation once and checks every available amount (space and sign) once. It groups coverage by obligation and by current component, and passes `status` only the coverage of that obligation and the components it uses. The global check already implies the per-obligation sums, so the result is the same.
- `PlanningReadValidation.effects` builds an obligation dictionary and a movement dictionary keyed by component once and passes them to `direction`.

Alternative: change `ObligationCalendar.status` to take a pre-validated flag. Rejected because it adds a trusted-input parameter to a public function.

### Coverage direction (F236)

F236 is uncertain and reproduces: a balanced debt-principal component has movements of both signs and `direction` rejects it. It is rejected by design, not "not reproduced". `ForecastTransferCoverageTests` pins the same rule for an own-account transfer. No doc or spec says that paid coverage may link a mixed-sign component, and none says it may not, so the owner of the Planning area must answer whether a debt-owned obligation may be covered by a balanced debt principal component. Conservative option: fail closed, keep the rule. The test pins the rejection, and the spec and `docs/financial-engines.md` state the rule. If a later product decision allows debt-owned obligations, the direction check will evaluate the payer-side movements only.

### Entity ordering key (F23)

`EntityPointer.typeName` is `String(reflecting:)`. A stable tag needs a new `DomainEntity` requirement and 141 conformances in many areas. The pointer is documented as an in-memory value, not a wire format, and ordering is stable inside one build; a rename changes the order of an in-memory list, not a stored fact. Decision: no code change. `docs/calculation-foundation.md` states that the order and the gap text are in-process and that an adapter which persists a selection list must store its own type tag. Recommendation for a later change with approval: add a static tag to `DomainEntity`.

## Risks / Trade-offs

- Changing `record` and `inputValue` touches many files outside the owned directories. Mitigation: the compiler finds every call, the edits are only `try` and one argument, and the full `swift test` runs before the commit.
- Direct-over-inverse changes which quote a report uses when both exist on one date. Mitigation: the rule is stated in the spec and the docs, and only formerly failing selections change.
- The ten-entry bound hides detail in the text. Mitigation: the structured gaps stay complete in the basis and the trace.
- The planning grouping must equal the old results. Mitigation: a differential test compares the new calendar items with items from per-obligation `ObligationCalendar.status` calls on a mid-size ledger.
