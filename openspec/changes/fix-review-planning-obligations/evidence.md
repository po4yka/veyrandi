# Evidence

Record each behavior test with its real command and observed red and green result. TDD is not applicable to dead-code removal and documentation-only items; note the check used instead.

| issue | test | command | red | green |
| --- | --- | --- | --- | --- |
| G-planning-obligations-1 | `sharedAnchorKeepsPhaseAcrossTermsRevisions` | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter ObligationCalendarLifecycle` | With the old default (no `anchor:` passed) the second terms record restarted the phase: 02-01, 02-11, 02-21 instead of 02-10, 02-20. | With a required `anchor:` the slots are 01-01, 01-11, 01-21, 01-31, 02-10, 02-20. |
| F407 | `archivedRuleAndTermsKeepTheirSlotsAndTrashedHaveNone` | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter ObligationCalendarLifecycle` | The three archived cases (archived rule and terms, archived rule, archived terms) returned 0 slots instead of 3. | All six lifecycle cases pass; `ObligationCalendar\|Remaining\|Subscription\|Habit` filter: 64 tests pass. |
