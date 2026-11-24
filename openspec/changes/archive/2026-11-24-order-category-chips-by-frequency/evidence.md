# Evidence

`NativeEntryCategoryChips.chips(for:in:today:)` takes today as a financial date
and counts only the active records dated from 89 days before today to today.
It does not read the clock. `NativeEntryCategoryChipRow` passes
`NativeFinancialDay.current(referenceDate)`, the same source that the Add sheet
uses for the default date of a new record. A record dated after today is not in
the period.

| Scenario | Test in `NativeEntryCategoryChipTests` |
| --- | --- |
| Most used first | `theMostUsedCategoryIsFirst` |
| Record before the period | `aRecordBeforeThePeriodDoesNotCount` |
| Period boundary | `thePeriodIsNinetyCalendarDaysThatEndToday`: today is 2026-11-23, the record of 2026-08-26 counts, and the record of 2026-08-25 does not |
| Equal counts | `equalCountsAreInOrderOfTheNames` |
| Category of the other type | `aCategoryOfTheOtherTypeIsNotAChip` |
| Archived category | `anArchivedCategoryIsNotAChip` |
| No records in the period | `withNoRecordInThePeriodTheFirstSixAreInOrderOfTheNames` |
| Removed record | `aRemovedRecordDoesNotCount`: the record goes to Trash with `NativeRecordActions.trash` |

`aRecordAfterTodayDoesNotCount` covers the end of the period.

## Checks

| Task | Command | Result |
| --- | --- | --- |
| 1.1 | `swift test --filter NativeEntryCategoryChipTests` | exit 0, 9 of 9 tests passed |
| 1.2 | `./tools/analyze.sh --changed-since main` | exit 1. The unsigned test builds of the `Veyrandi` and `VeyrandiStoreKit` schemes passed (`TEST BUILD SUCCEEDED` two times), so the call site compiles, with no warning in the changed files. The lane stopped at its warning check on a warning that is also on `main`, in a file that this change does not touch: `Sources/VeyrandiUI/Capture/NativeCaptureImageInput.swift:216`, a non-Sendable parameter. The host build and the semantic analyzer step did not run. |
| 2.1 | `git diff -- docs/design/spec/06-entry-editing-and-review.md docs/product-decisions.md docs/design/decision-log.md` | three lines changed; each loses only its "not built" note |
| 2.2 | `./tools/openspec.sh validate order-category-chips-by-frequency --strict --no-interactive` | exit 0, valid |
| all | `./tools/lint.sh` | exit 0 |

## Measurement (task 1.3)

The repository has no large fixture and no benchmark route for the entry form,
so the form open time was not measured. The function time was measured with a
temporary package test that is not in the repository: one in-memory book with
5,000 expense records, 40 categories, and dates spread across 730 days, 100
calls of the function, debug build, `swift test` on the development Mac.

| Function | 100 calls | One call |
| --- | --- | --- |
| Before (all records) | 2.04 s | 20 ms |
| After (last 90 days) | 1.08 s and 1.30 s (two runs) | 11 to 13 ms |

The function is not slower with the period, so no cache was added. The values
are from a debug build on a Mac. They do not show the time on a device.

## Not verified

No Simulator run: no UI test and no snapshot covers the order of the chips on
the screen. The call site is covered only by the test build of the analysis
lane. The semantic analyzer did not run on the changed files, because the lane
stopped on the capture warning.
The full `check.sh` gate and the iOS test lanes were not run.
