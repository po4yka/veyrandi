# Design

## Context

See proposal.md for motivation. The issue file has 30 findings: 29 confirmed and 1 uncertain (F392). Pure Core code only: no store, network, UI or concurrency change. All types stay immutable and `Sendable`. Pre-release policy applies: no migration, legacy decoder or compatibility shim; every call site changes in the same commit. The branch already contains the foundation fixes, so `ExactDecimal` multiplication is exact or throws.

Public test boundaries:

- `ObligationCalendar.expand`, `.prepare`, `.status`, `.summarize` and `RecurrenceSettings` in `Tests/VeyrandiCoreTests/Planning/ObligationCalendar*Tests.swift` and `PlanningBoundaryTests.swift`.
- `CoverageValidation.validateActualCoverage` and `CoverageAmounts` in `ObligationTests.swift` and `CoverageConversionTests.swift`.
- `SubscriptionDiscovery` result inputs for planning capture (G-planning-obligations-4).
- `ObligationCalendar.ceilingDivision` is internal. Its test uses `@testable import VeyrandiCore`, which `FXConversionTests` already uses.

## Goals / Non-Goals

- Goal: one rule per behavior across `expand`, `prepare`, `status`, `summarize`, the habit engine and the subscription cost engine, with exact error values in tests.
- Non-goal: a persisted anchor on `RecurrenceRule`, a gap channel on `expand`, or a bound on how far an override may postpone a due date.
- Non-goal: change engine files owned by other areas. Two code call-site edits outside the owned files are listed under "Cross-area edits".

## Decisions

### Order of work

Three groups change shared signatures: 1 (anchor argument), 16 (occurrence key field) and 12 (request field). Do them first and write the tests of the other groups against the final signatures. Their red state is a compile failure, which the evidence records.

### Anchor and schedule bounds (G-planning-obligations-1, F403, F411, F410)

The anchor default is removed: `AnchoredRecurrenceTerms.init(terms:anchor:)` requires it. Alternative: store the anchor on `RecurrenceRule` and derive it. Rejected for now because no adapter exists, and a stored field needs a data-model decision. The docs already say "explicit stable anchor", so the code now matches. `validateExpansion` requires `anchor <= effective.start` (was `effective.end`). An anchor inside the terms would hide earlier slots because `calendarDates` clamps the lower bound to the anchor. A later phase change is a new anchor on new terms, which is allowed.

`RecurrenceSchedule.validate()` bounds `every` by the span of the representable days in its unit: 3,652,059 days, 521,723 weeks, 119,988 months, 9,999 years. Alternative: treat seek overflow as "no more slots". Rejected: the schedule would stay valid but meaningless, and the bound is a plain creation check. With the bound, `offset * every` stays within about twice the span, so `seekIndex` cannot overflow. `largeStrideSeekFailsWithoutIntegerTrap` moves to the creation boundary and also pins the largest accepted value.

`ceilingDivision` becomes correct for all signs: quotient plus one only when the remainder is positive. Truncation toward zero already equals the ceiling for a negative numerator. The divisor is always positive after validation. With the anchor rule no caller passes a negative numerator today, so the test uses the internal function.

### Lifecycle effect (F407, F397)

Docs (calculation-foundation, remaining-financial-calculations): archived records keep effect, trashed records have none. `expand` uses `hasFinancialEffect` for the rule, for each terms entry and for each existing occurrence, the same predicate as `validateExpansion` and the habit engine. The economic-slot duplicate check and the recorded-slot map ignore occurrences without effect. `prepare` finds its match in the full list and fails with `invalidState("unavailable occurrence")` when the matched occurrence has no effect, whatever its outcome. Alternative: let `prepare` create a new occurrence over a trashed one. Rejected: the data model keeps one occurrence per rule, terms and slot, so a second record would collide in the store. The product choice for an unrecoverable trashed slot (restore or purge first) is the conservative one: it fails closed and never invents a payment. `SubscriptionCostEngine` still filters subscription terms with `isActive` (F430, owned by the subscriptions area). It reads slots only, so it needs no change for this group.

### Retained occurrences (F399)

An effective occurrence with a processed outcome whose slot is in the window but not generated returns as `.existing(outcome)` with its recorded key, `dueDate == key.slot`, no instant and adjustment none. Alternative: throw. Rejected: a retroactive edit is legitimate and a throw hides the whole calendar. Alternative: report a gap. Rejected: `expand` has no gap channel and adding one changes every caller. Pending and failed orphans are dropped because they hold no outcome that a user would lose, and returning them would offer `prepare` a stale key. Orphans count toward `maximumSlots`. A consumer such as the subscription engine then finds no terms for the due date and already reports its own gap.

### Slot identity, overrides and terms revisions (F749, F398, F419)

`OccurrenceKey.termsRevision: Revision` becomes `terms: ScopedReference<RecurrenceTerms>`. The record edit counter is not a version of the terms: a new terms version is a new record that starts at revision 0, so two valid non-overlapping terms collide today, and a plain edit of one record orphans its occurrences. The docs say "effective rule revision"; they now say "effective terms record". `validateExpansion` drops the revision uniqueness check and keeps unique terms ids. Alternative: allocate revisions per rule. Rejected: it adds hidden state that nothing owns.

Existing occurrences and overrides match by the economic slot, `(rule, slot)`. The terms reference in a key is provenance only, so a superseded reference remaps to the generating terms. `validateOverrides` requires that some effective terms of the rule generate the nominal slot. A slot that nothing generates fails with `invalidValue("override nominal slot")`. Conservative choice: an override carries user intent that cannot be applied, and dropping it silently would prepare a payment the user skipped. Occurrences differ because they are recorded facts (F399). Override slots are unique (`duplicateIdentity`). A skipped override that also has a due date or an amount fails with `invalidValue("skipped override")`. No bound is added for a postponed due date: the docs allow a due date outside the window.

`Occurrence.validateUniqueSlots` is renamed `validateUniqueKeys` (ids and full keys). A new `validateUniqueSlots` checks `(rule, slot)` among effective occurrences. `expand` and `prepare` both call it, replacing the inline `economicSlots` set and the `matches.count` guard (G-planning-obligations-6).

### Local clock (F402, G-x-crash-surface-13, G-planning-obligations-7, F412)

Foundation's `Calendar` has the 1582 cutover and fails on sub-minute offsets. Alternative: set the calendar's Gregorian start to `distantPast`. That fixes the cutover but not the `nextDate == nil` failure for zones with seconds in the offset. Decision: compute local seconds from the proleptic day index (`GregorianDay.index`) plus hour and minute, ask `TimeZone.secondsFromGMT(for:)` for the offset one day before and one day after, and test both candidate instants `local - offset`. Two valid instants mean a repeated time (take the earlier, adjustment `repeatedTime`), one means a normal time, none means a gap: bisect the offset change between the two probes to the second and use the first instant after it (adjustment `missingTime`). This also covers a missing whole day, such as Apia on 2011-12-30. A sketch run gave -624833130 for Africa/Monrovia 1950-03-15 02:30, -12219692400 for UTC 1582-10-10 09:00, 1710054000 for New York 2024-03-10 02:30 and 1325239200 for Apia 2011-12-30 09:00. A `ClockResolver` value is built once per terms entry, validates the zone once and holds the `TimeZone`. `expand` calls it only for planned, pending and failed slots, so paused, skipped and processed slots cost nothing and cannot abort the run.

### Preparation (G-planning-obligations-2, F396, F414)

`prepare(_:existing:retryFailed:)` loses the default of `existing`. `CalendarExpansionContext.existing` keeps its default: `expand` is read-only, and when it omits the list a processed slot reads as planned, so `prepare` with the real list still returns the existing occurrence instead of a duplicate. The mutation boundary is the one that must not be silent. `CalendarPreparationRequest` gains `expectedOccurrenceRevision: Revision?`. It is required when a previous occurrence exists and must equal that occurrence's revision (else `conflict`). `request.metadata` is only the metadata of the new obligation and draft and must be at `Revision.initial` (else `invalidValue("new record revision")`). When there is a previous occurrence, `request.metadata.updatedAt` earlier than `previous.metadata.updatedAt` fails with `conflict`, so `RecordMetadata` never sees an inverted timestamp pair. The re-key of the occurrence to the current slot key stays: matching is by rule and slot, and the new key names the terms that generate the slot today.

### Status, dispute and totals (F401, F392, F393)

`status` gains `actualDates: [ScopedReference<EventComponent>: FinancialDate]`. Coverage whose actual date is after `asOf` does not count as paid. All supplied coverage still passes `validateActualCoverage`, as the docs require future claims to fit the global limits today. A missing date for an effective selected coverage is `missingReference("actual coverage date")`. Alternative: a new `CurrentCoverage` wrapper type. Rejected as more surface for the same guarantee.

F392 is uncertain. The test comes first: due 100, covered 60, dispute 50 throws today. The docs only say a dispute is separate from settlement, so the fix bounds a dispute by the standing claim `due - waived - cancelled` (equal to paid plus remaining), and a later payment can no longer make the evaluation throw. If the product decision becomes "only unpaid amounts can be disputed", the bound moves to remaining and the docs say so. A shared `ObligationSettlement.requireDisputeFits(due:waived:cancelled:)` helper holds the rule, so `ForecastRunState.captureObligations` calls the same code instead of keeping a second cap.

`CalendarCurrencyTotal.disputed` is replaced by `disputedPayable` and `disputedReceivable`, computed from the payable and receivable subsets like the other fields.

### Coverage validation (F703, G-x-crash-surface-15, F408)

`validateActualCoverage` groups effective coverage by actual component once (`Dictionary(grouping:)`), then walks the groups sorted by space id and component id string. Per group it requires the component in `available` (`missingReference`), sums in the component currency and compares with the limit. Coverage without effect is ignored in every check, including the missing-basis check (F408). Ids stay unique over all coverage. A component with no coverage is skipped: its sum is zero. `FundingConsumptionState.validate` also walks its components in sorted order, so the funding error is stable too. The other quadratic paths in G-x-crash-surface-15 (`categoryMatches`, `BudgetEngine.categories`, `ContextReportAllocation.validate`) belong to the budget and reporting areas and are not changed here.

### Conversion and capture (F404, F640, G-planning-obligations-4)

`PlanningValidation.conversion` for different currencies requires a rate for the exact pair and compares `MoneyCalculations.converted(source, using: rate).money` with the target. That is the exact rational path with half-even quantization at the destination precision. The old path throws `precisionLoss` for a product wider than 38 digits, so a valid conversion was rejected. The same-currency branch becomes `rate == nil`, because `ExchangeRateBasis` cannot be built for one currency. `CrossSpaceTransfer` and `RefundAllocation` use the same old pattern; they are findings F80 and F81 of the ledger area and use the same `MoneyCalculations.converted` call.

`PlanningEngineCapture.ledger` delegates to `FinancialLedgerCapture.records`, so planning inputs capture movements with amounts and counterparties. The four engine callers keep the same name.

### Posting policy (F406)

`DuePostingPolicy` and `RecurrenceSettings.posting` are removed. Nothing reads them, and the spec already says default processing creates an obligation and a draft. An automation profile has its own `postingPolicy` in `AutomationRecords`. Docs that list the type change in the same commit.

### Cross-area edits

- `FinancialPlanningRead.validatePlanning`: the `status` call passes the ledger's component dates and all coverage instead of pre-filtered coverage. The finding F228 of the plan-read area changes the same call to pass grouped data; merge the two by keeping both parameters.
- `ForecastRunState.captureObligations`: replace the inline `disputed <= remaining` block with the shared helper.
- `docs/business-models.md` inventory row for `Recurrence.swift`.
- Tests of other areas that build `AnchoredRecurrenceTerms`, `OccurrenceKey`, `CalendarExpansionContext` or call `prepare`: none today (checked with `rg`).

## Risks / Trade-offs

- [Behavior change for terms keyed by revision] → pre-release; every key site is in the owned tests and the calendar files.
- [A trashed occurrence blocks preparation] → fails closed with a typed error; restore or permanent removal is the way out and the docs say so.
- [Bisection on the offset assumes one transition between the probes] → two probes are 48 hours apart; no zone has two transitions inside that span, and the gap test covers New York and Apia.
- [An override for a slot that no effective terms generate still fails the whole rule (F398)] → a retroactive schedule change, for example monthly day 15 to day 20, leaves overrides on the old days, and `expand` throws `invalidValue("override nominal slot")` for that rule. Known trade-off: an override carries user intent, and dropping it silently would prepare a payment the user skipped. The user removes or moves the stale override. Reporting stale overrides instead of throwing needs a gap channel that `expand` does not have.
- [`status` signature change conflicts with F228] → the two edits touch one call; keep both parameters.

## Open Questions

- Whether a dispute may exceed the standing claim in a later product rule is not decided. The bound can move without changing the task list.
