> Naming notice (2026-10-06): Product names, paths, and command examples
> below use the current Veyrandi identity. These are normalized historical
> examples, not new command runs. Recorded dates and outcomes are unchanged.
> The original text is retained in `.local-output/veyrandi-rename/originals/`.

# Calendar engine evidence

## Boundary and scope

The public boundaries are `ObligationCalendar.expand`, `status`, `summarize` and
`prepare`. Inputs and results are values in Core. The engine does not save data,
request notification permission, schedule notifications, grant posting authority,
or confirm a payment. The caller must save a prepared occurrence, obligation and
draft in one transaction. The caller must supply the complete existing occurrence
read and accepted actual-component amounts for coverage validation.

Expansion retains the stable anchor, captured zone, rule reference, terms revision
and nominal slot. ISO weekdays use Monday 1 through Sunday 7. The requested window
selects nominal slots; a postponed due date can be outside that window. A finite
slot limit fails without returning a truncated accepted result. Seek arithmetic is
checked. Weekly expansion seeks active weeks instead of scanning all civil days.

Default preparation returns an obligation and an editing draft. It never returns
an actual payment. Prepared and settled outcomes keep their identity across terms
revisions. Pending processing advances the occurrence revision and keeps its ID.
A failed outcome needs explicit retry. Pauses and skip overrides block preparation
of unpaid slots. Accepted amount changes are explicit slot overrides and must
match the preparation terms.

## Observed TDD cycles

Each red below was observed before its dependent implementation. Logs are local
execution artifacts in `/tmp`, not shipped data. Filters ran the public boundary
using synthetic records. Compiler errors are not counted as behavior reds.

| Cycle | Command filter | Observed red | Observed green |
| --- | --- | --- | --- |
| 1 | `ObligationCalendarTests` | Monthly January/February/March literal dates failed against the initial empty boundary | 1 test passed |
| 2 | `schedulesUseStableAnchorAndISOWeekdays` | Daily and selected weekday literal dates failed | 2 tests passed |
| 3 | `pauseOverrideAndEconomicReplay` | Pause, economic replay, postponed date, duplicate and limit checks failed | 3 tests passed |
| 4 | `localClockResolvesGapAndEarlierFold` | No behavior red: another worker's temporary Funding compile errors blocked the shared-package command | Runtime verification passed in the 4-test run; see process gap below |
| 5 | `partialSettlementHasOverdueResidual` | Remaining 600, paid 300, overdue and partial state assertions failed | 5 tests passed |
| 6 | `settlementsAndActualCapsAreChecked` | Waived/cancelled remaining and disputed-cap checks failed | 6 tests passed |
| 7 | `preparationReturnsReviewDraftAndStableReplay` | After correction of a test argument label, the compiling test caught `invalidState("unprepared occurrence")` | 7 tests passed |
| 8 | `pendingRetryAndLifecycleDoNotInventPayments` | Compiling test recorded that pending processing returned an existing outcome instead of preparation | 8 tests passed, including inactive lifecycle assertions |
| 9 | `summaryKeepsDirectionsAndCurrenciesSeparate\|acceptedAmountOverrideSurvivesSlotPreparation` | Empty summary and omitted amount override assertions failed | 10 tests passed |
| 10 | `largeStrideSeekFailsWithoutIntegerTrap` | Compiled runner terminated with signal 5 during unchecked `Int.max` monthly seek; this was a runtime crash, not an assertion report | 11 tests passed, including the checked throwing boundary |
| 11 | `pausedPendingSlotCannotPrepareAndUnknownOverrideFails` | Pending outcome hid the pause and unknown override revision did not throw | 12 tests passed |
| 12 | `capturedPendingRequiresResolvedOccurrenceAndInactiveChecksScope` | Missing captured pending record created another preparation; inactive status bypassed foreign-scope validation | 13 tests passed |
| 13 | `missingWholeLocalDayMovesToFirstValidInstant` | The compiled test caught `invalidValue("calendar local time")` for the skipped Apia civil day | 14 tests passed; original nominal December 30 remains, resolved instant is December 31 midnight |
| 14 | `archivedTermsStillCannotOverlapEffectiveRevisions` | Archived effective terms bypassed overlap rejection | Final full owned calendar run passed |

Cycles 1–4 used `swift test --filter <filter>` in the shared checkout. The shared
compile interference in cycle 4 caused a process gap: ordinary DST gap/fold
behavior was implemented before a compiling failing assertion was observed.
That behavior is runtime-tested, but no historical test-first proof is claimed.
No implementation guard was removed to manufacture red evidence.

Later cycles used an isolated copy under `.local-output/calendar-tdd/veyrandi`.
The copy was made from `git archive HEAD` and overlaid only with owned calendar
source and tests. Commands were:

```sh
swift test --package-path .local-output/calendar-tdd/veyrandi --filter <filter>
swift test --package-path .local-output/calendar-tdd/veyrandi --filter ObligationCalendar
```

Cycle logs use `/tmp/veyrandi-calendar-red<N>.log` and
`/tmp/veyrandi-calendar-green<N>.log`. The corrected compiling cycle 7 red is
`/tmp/veyrandi-calendar-red7-valid.log`. The final result is
`/tmp/veyrandi-calendar-final.log`.

## Coverage and final checks

The final owned suite contains 19 tests in 2 suites. It covers daily and custom
interval phase; ISO selected weekdays; monthly clamp and skip; annual leap-day
clamp and skip; paused and postponed slots; accepted amount overrides; ordinary
DST gaps and earlier folds; a whole skipped civil day; date-only slots; final year
9999; empty reads; missing and foreign terms; retained effective-term overlap;
large-stride seek failure; duplicate economic slots; explicit failed retry;
review-draft preparation and replay; captured-record resolution; pending revision
advancement; both coverage caps; partial and overdue amounts; waiver/cancellation;
archive and trash; and stable day totals with separate payment directions.

Observed owned checks:

```sh
swiftlint lint --strict --quiet Sources/VeyrandiCore/Domain/Planning/ObligationCalendar*.swift Tests/VeyrandiCoreTests/Planning/ObligationCalendar*.swift
swift-format lint --strict Sources/VeyrandiCore/Domain/Planning/ObligationCalendar*.swift Tests/VeyrandiCoreTests/Planning/ObligationCalendar*.swift
```

Both checks passed. Final repository, unsigned build and Simulator gates belong
to the parent integration evidence. No UI calendar, persistent transaction,
notification delivery, device signing or external payment is proved here.
