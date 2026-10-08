# Tasks

Groups follow the issue order of the review file. Each behavior group has a failing-test task, then a fix task; record the real red and green results in evidence.md. All commands run in the `fix-planning-obligations` worktree. Do groups 1, 16 and 12 first: they change `AnchoredRecurrenceTerms.init`, `OccurrenceKey` and `CalendarPreparationRequest`, and the tests of every other group use the final signatures (their red state is a compile failure). New calendar tests go in `Tests/VeyrandiCoreTests/Planning/` as `ObligationCalendarLifecycleTests.swift` (groups 2 to 4 and 16 to 18), `ObligationCalendarClockTests.swift` (groups 5 to 7), `ObligationCalendarPreparationTests.swift` (groups 10 to 12) and `ObligationCalendarStatusTests.swift` (groups 13 to 15). Source paths are under `Sources/VeyrandiCore/Domain/Planning/`. Write each group's tests first, observe them red, then fix.

## 1. G-planning-obligations-1 Anchor default

- [x] 1.1 Update every `AnchoredRecurrenceTerms(terms:)` call in the two existing calendar test files to pass `anchor:`. Add a test in `ObligationCalendarLifecycleTests.swift`: interval of 10 days anchored on 2024-01-01 in terms A (to 2024-01-31) and terms B (from 2024-02-01) with the same anchor gives 01-01, 01-11, 01-21, 01-31, 02-10, 02-20. Red: compile failure on the missing argument label rule, then the old default gives 02-01.
- [x] 1.2 Remove the default in `ObligationCalendar.swift` so `anchor` is a required argument. Check: focused `ObligationCalendar` suites pass.
- [x] 1.3 Update the "Obligation calendar" section of `docs/financial-engines.md`: the anchor is an explicit argument that the caller keeps across terms revisions.

## 2. F407 Archived rule and terms

- [x] 2.1 Add tests: an archived rule and archived terms keep their slots; a trashed rule and trashed terms give none; an archived rule with active terms gives slots. Red: archived cases return no slots.
- [x] 2.2 In `ObligationCalendar.expand` use `hasFinancialEffect` for the rule and for each terms entry. Check: focused suites pass, including the habit engine tests (`rg HabitCalculation` suites).
- [x] 2.3 State in `docs/financial-engines.md` that archived records keep calendar effect and trashed records have none.

## 3. F397 Trashed occurrences

- [x] 3.1 Add tests: a trashed skipped occurrence leaves its slot planned; a trashed occurrence does not trigger the duplicate-slot error against an effective one on the same slot; an archived prepared occurrence keeps the slot existing; `prepare` fails with `invalidState("unavailable occurrence")` for a trashed matched occurrence of every outcome. Red: the slot is existing and `prepare` returns the trashed occurrence.
- [x] 3.2 In `expand` build `recordedSlots` and the economic-slot check from occurrences with financial effect only; in `prepare` reject a matched occurrence without effect. Check: focused suites pass.

## 4. F399 Retained occurrences

- [x] 4.1 Add tests: a prepared occurrence whose slot is no longer generated after a retroactive monthly day change returns as an existing slot with its key, due date equal to the nominal slot and no instant; a pending and a failed orphan are dropped; orphans count toward `maximumSlots`; an orphan outside the window is not returned. Red: the orphan is missing.
- [x] 4.2 Add the orphan pass to `expand` as in design. Check: focused suites pass, the subscription cost tests included.
- [x] 4.3 Document the rule in `docs/financial-engines.md`.

## 5. F412 Clock only for preparable slots

- [x] 5.1 Add tests in `ObligationCalendarClockTests.swift`: a paused slot and a skipped slot have no instant and adjustment none; a processed slot has none; planned, pending and failed slots have an instant. Add a 20,000-slot daily timed expansion that completes inside the suite time limit. Red: paused and skipped slots have instants.
- [x] 5.2 Add `ClockResolver` (built once per terms entry, holds the validated `TimeZone`) in `ObligationCalendarClock.swift` and resolve only for planned, pending and failed slots in `expand`. Check: focused suites pass.

## 6. F402 and G-x-crash-surface-13 Proleptic day

- [x] 6.1 F402: add a test in `ObligationCalendarClockTests.swift` for a UTC schedule at 09:00 on 1582-10-10: due date 1582-10-10, instant -12219692400, adjustment none. Red: the instant is the 1582-10-20 value and 1582-10-05 to 14 give `missingTime`. Write 7.1 together with this task so both are red first.
- [x] 6.2 G-x-crash-surface-13: add a test for UTC 09:00 on 1500-03-01 whose instant equals the proleptic arithmetic value (day index minus 719,162 times 86,400 plus 32,400). Red: Foundation returns -14825775600.
- [x] 6.3 Replace the `Calendar` use in `ObligationCalendarClock.swift` with the proleptic computation of the design (day index, offset probes, candidate check, bisection for a gap). Keep the New York gap, New York fold and Apia missing-day tests green. Check: focused suites pass.
- [x] 6.4 State the proleptic rule for instants in `docs/financial-engines.md`.

## 7. G-planning-obligations-7 Sub-minute offsets

- [x] 7.1 Add tests: Africa/Monrovia 1950-03-15 02:30 gives -624833130 with adjustment none; Europe/Lisbon 1900-01-01 00:30 gives -2208984795; Monrovia 12:00 and a modern date still resolve. Red: both historical cases throw `invalidValue("calendar local time")`.
- [x] 7.2 Confirm the 6.3 change turns 7.1 green; no extra code. Check: focused `ObligationCalendarClockTests` pass.

## 8. F403 Anchor after effective start

- [x] 8.1 Add tests: anchor equal to the effective start is accepted; anchor one day later fails with `outOfRange("recurrence anchor")`; the habit engine rejects the same input. Red: the late anchor is accepted and hides the first days.
- [x] 8.2 In `ObligationCalendarValidation.swift` require `anchor <= terms.effective.start`. Check: focused suites and habit tests pass.

## 9. F410 Ceiling division

- [x] 9.1 Add a `@testable` test for `ceilingDivision`: (7,2) is 4, (6,2) is 3, (-5,2) is -2, (-4,2) is -2, (0,3) is 0, (-1,3) is 0. Red: (-5,2) gives -1.
- [x] 9.2 Return the quotient plus one only when the remainder is positive. Check: focused test passes and the monthly, yearly and weekly expansion tests still pass.

## 10. G-planning-obligations-2 Explicit occurrence list

- [x] 10.1 In `ObligationCalendarPreparationTests.swift` add a test that preparation of a slot with a processed occurrence returns that occurrence when the list is passed. Update the existing `prepare(request)` calls to pass `existing: []`. Red: compile failure is the only red; record that.
- [x] 10.2 Remove the default of `existing` in `prepare`. Check: focused suites pass.

## 11. F414 Stale update time

- [x] 11.1 Add tests: a request `updatedAt` earlier than the previous occurrence's `updatedAt` fails with `conflict`; an equal `updatedAt` passes. Red: an earlier time fails with `invalidValue("record timestamps")` or passes.
- [x] 11.2 Check the order in `preparedMetadata`. Check: focused suites pass.

## 12. F396 Separate occurrence revision

- [x] 12.1 Add tests: a failed occurrence at revision 3 retried with expected revision 3 and new-record metadata at the initial revision returns an occurrence at revision 4 and new records at the initial revision; expected revision 2 fails with `conflict`; new-record metadata at revision 3 fails with `invalidValue("new record revision")`; no previous occurrence needs no expected revision. Red: fresh metadata at revision 0 conflicts against revision 3.
- [x] 12.2 Add `expectedOccurrenceRevision` to `CalendarPreparationRequest`, create the obligation and draft from initial-revision metadata, and update the existing request builders in tests. Check: focused suites pass.
- [x] 12.3 Describe the request fields in `docs/financial-engines.md` (Preparation paragraph).

## 13. F401 Cutoff filter in status

- [x] 13.1 Add tests in `ObligationCalendarStatusTests.swift`: coverage dated after `asOf` leaves paid 0 and status unpaid but still fails when it exceeds the actual limit; coverage on the cutoff day counts; an effective coverage with a missing date fails with `missingReference("actual coverage date")`; trashed coverage needs no date. Red: compile failure on `actualDates:`, then the future payment closes the obligation.
- [x] 13.2 Add the `actualDates` parameter to `status` and filter by it; update `FinancialPlanningRead.validatePlanning` to pass the ledger's component dates and all coverage. Check: focused suites and `FinancialPlanningRead` tests pass.
- [x] 13.3 Update the cutoff sentence in `docs/financial-engines.md`: `status` filters by the actual date itself.

## 14. F392 Dispute bound (uncertain)

- [x] 14.1 Add tests: due 100, paid 60, dispute 50 returns remaining 40, disputed 50, status partial; a fully paid obligation carries a dispute; due 100 with waived 20 and dispute 81 fails with `outOfRange("disputed obligation")`; a currency mismatch fails. Red: if the first case throws, F392 reproduces; if it passes, record "not reproduced" and stop.
- [x] 14.2 Add `ObligationSettlement.requireDisputeFits(due:waived:cancelled:)`, use it in `status` and in `ForecastRunState.captureObligations`. Check: focused suites and forecast tests pass.
- [x] 14.3 Record the bound in `docs/financial-engines.md` (Dispute is separate from settlement).

## 15. F393 Disputed by direction

- [x] 15.1 Add a `summarize` test with a payable dispute 30 and a receivable dispute 10 in one currency on one day: `disputedPayable` 30 and `disputedReceivable` 10; a second currency stays separate. Red: compile failure, then a combined 40.
- [x] 15.2 Replace `disputed` by the two fields in `ObligationCalendarSummary.swift`. Check: focused suites pass; `rg "\.disputed"` finds no use of the old total.

## 16. F749 Terms identity

- [x] 16.1 Add tests: two non-overlapping terms records that both have revision 0 expand and their slot keys name their own terms; a plain edit of one terms record (revision 1) keeps its existing occurrence matched; update every `OccurrenceKey(... termsRevision:)` test site (seven today). Red: `duplicateIdentity` for equal revisions.
- [x] 16.2 Replace `termsRevision` with `terms: ScopedReference<RecurrenceTerms>` in `Recurrence.swift` and `expand`, and drop the revision uniqueness check in `validateExpansion`. Check: focused suites pass.
- [x] 16.3 Update `docs/domain-model.md` ("effective terms record") and the unique-occurrence cell in `docs/data-model.md`.

## 17. F419 Skipped overrides

- [x] 17.1 Add tests: a skipped override with a due date fails with `invalidValue("skipped override")`; the same with an amount; a skipped override alone and a postponing override alone pass. Red: the contradictory override is carried through.
- [x] 17.2 Reject the combination in `validateOverrides`. Check: focused suites pass.

## 18. F398 Stale overrides

- [x] 18.1 Add tests: a skip override made against terms A applies to the same nominal slot generated by terms B; an override naming a nominal slot that nothing generates fails with `invalidValue("override nominal slot")`; two overrides for one nominal slot fail with `duplicateIdentity`; replace the old unknown-revision test at `ObligationCalendarTests` line 267. Red: `missingReference("override terms revision")`.
- [x] 18.2 Match overrides and existing occurrences by nominal slot in `expand` and `validateOverrides`, and find the generating terms by effective range. Check: focused suites pass.
- [x] 18.3 Document the override identity rule in `docs/financial-engines.md`.

## 19. F703 Error order

- [x] 19.1 Add a test with two components that each violate a limit in different ways, repeated 50 times with shuffled input: the same error every time and for the lower identifier. Red: the error varies between runs.
- [x] 19.2 In `Obligations.swift` and `FundingConsumptionState.validate` walk components sorted by space id and component id string. Check: focused suites and funding tests pass.

## 20. G-x-crash-surface-15 Quadratic coverage validation

- [x] 20.1 Add a test with 20,000 components and 20,000 coverage records that completes inside the suite time limit and returns the same result as a small known case. Red: record the measured time before the change.
- [x] 20.2 Group effective coverage with `Dictionary(grouping:)` once in `validateActualCoverage`. Check: focused test passes and the old coverage tests stay green.

## 21. F408 Trashed coverage

- [x] 21.1 Add tests: trashed coverage naming an absent component passes; effective coverage naming an absent component fails with `missingReference("actual coverage basis")`; trashed coverage does not count toward a limit. Red: the trashed case throws.
- [x] 21.2 Skip coverage without effect in the missing-basis check (done by the grouping of 20.2; keep the test green). Check: focused suites pass.

## 22. G-planning-obligations-4 Movement capture

- [x] 22.1 Add a test through `SubscriptionDiscovery`: two ledgers equal except for one movement amount give different captured input values, and the captured inputs include the movement reference. Red: the inputs are equal.
- [x] 22.2 Make `PlanningEngineCapture.ledger` return `FinancialLedgerCapture.records(book)`. Check: focused discovery, budget and plan-actual tests pass.

## 23. F404 Same-currency coverage

- [x] 23.1 Add tests in `CoverageConversionTests.swift` with exact errors: same currency with unequal amounts and same currency fails with `invalidValue("same-currency coverage")` (a same-currency rate cannot be built, `ExchangeRateBasis` rejects it); different currencies without a rate fail with `currencyMismatch`; a rate for the wrong pair fails with `currencyMismatch`. Red: the messages pass, so the test pins the current behavior.
- [x] 23.2 Replace the rate clause with `rate == nil` in `PlanningValidation.conversion`. Check: focused suites pass.

## 24. F640 Common conversion

- [x] 24.1 Add a test: actual USD 12345678901234567890.12 at rate 1.234567890123456789012 to EUR 15241578753238836750.49 is accepted; EUR ...50.48 fails with `invalidValue("converted coverage")`. Red: `precisionLoss` for the wide product.
- [x] 24.2 Compare against `MoneyCalculations.converted(source, using: rate).money` in `PlanningValidation.conversion`. Check: focused suites pass.

## 25. F406 Posting policy

- [x] 25.1 Confirm with `rg "DuePostingPolicy|\.posting|posting:" Sources Tests docs` that only `Recurrence.swift`, one test line and two docs rows mention it. TDD is not applicable to dead-code removal; the build is the check.
- [x] 25.2 Delete the enum and field, the test line, and the names in `docs/business-models.md` and the "pause/posting policy" cell of `docs/data-model.md`. Check: `swift build --build-tests` passes and `rg` finds nothing.

## 26. F411 Interval bound

- [x] 26.1 Add parameterized tests in `PlanningBoundaryTests.swift`: for daily, interval, weekly, monthly and yearly, the largest allowed `every` is accepted and one more fails with the schedule's `outOfRange` error; move `largeStrideSeekFailsWithoutIntegerTrap` here. Red: oversized intervals are accepted.
- [x] 26.2 Add the bounds to `RecurrenceSchedule.validate()`. Check: focused suites pass, and expansion with the largest monthly interval returns no slot after the anchor.

## 27. G-planning-obligations-6 Slot uniqueness

- [x] 27.1 Add tests: two effective occurrences with the same rule and slot but different terms fail `validateUniqueSlots`; a trashed and an effective occurrence on one slot pass it; `validateUniqueKeys` rejects a repeated id or key. Red: compile failure on the new name, then the cross-terms pair passes.
- [x] 27.2 Rename the old check to `validateUniqueKeys`, add the economic-slot `validateUniqueSlots`, and call both from `expand` and `prepare` in place of the inline set and the match-count guard. Check: focused suites pass.

## 28. F420 Calendar test gaps

- [x] 28.1 Add parameterized tests in `ObligationCalendarBoundaryTests.swift`: monthly every 2 and 3 and yearly every 2 and 4 with a window that starts mid-phase; weekly every 2 and 3 with a Wednesday anchor, several weekdays and a window that starts mid-cycle; the result sort order for equal due dates; the slot limit at exactly the limit and one above. Expected dates are worked by hand in the test. Check: the tests pass on current code; if one is red, file it as a new finding and stop.

## 29. F842 Planning boundary tests

- [x] 29.1 In `PlanningBoundaryTests.swift` assert exact `DomainValidationError` values for every `RecurrenceSchedule.validate` branch (daily 0, interval 0, weekly 0 and empty set and weekday 0 and 8, monthly day 0 and 32 and every 0, yearly every 0 and an impossible date), `ScheduleClock` (unknown zone, hour without minute, hour 24, minute 60) and `RecurrenceTerms` (pause outside terms).
- [x] 29.2 Add `DepositExposureAmounts` cases: negative input, mixed currency among paid, returned and retained, disputed in another currency, disputed above outstanding by one minor unit, disputed equal to outstanding, retained 41 overflow. Check: all pass on current code; a red case is a new finding.

## 31. Review follow-up

- [x] 31.1 Replace the 20,000-record coverage test with a 5,000-record test that measures elapsed time with `ContinuousClock` and expects less than 2 seconds, because `.timeLimit` cannot interrupt a synchronous loop. Check: the test passes in 0.3 s; a quadratic pass needs about 15 s for this size.
- [x] 31.2 Change "rule-version-slot" to "rule-slot" (terms record is provenance) in `docs/data-model.md` and `docs/journeys/planning/j-022-recurring-bill.md`.
- [x] 31.3 Wrap the added prose in `docs/financial-engines.md` and `docs/domain-model.md` at the width of the neighbouring lines.
- [x] 31.4 Record the remaining whole-rule failure for an override of an ungenerated slot (F398) as a known trade-off in `design.md`.

## 30. Closing checks

- [x] 30.1 Run the full `swift test --jobs 3 -Xswiftc -warnings-as-errors` and record the result in evidence.md.
- [x] 30.2 Run `xcrun swift-format format -i` on changed Swift files and `./tools/lint.sh`; record the result.
- [x] 30.3 Run `./tools/openspec.sh validate fix-review-planning-obligations --strict --no-interactive` and `git diff --check`; record the result.
