# Evidence

## Event place reference

- `swift test --filter LedgerEventPlaceTests`: the first run did not compile (`LedgerEventAnnotations` had no `place`). That is not red evidence. After the field and the initializer parameter were added without the space check, the same command was red: 2 tests passed, and `aPlaceOfAnotherSpaceIsRejected` failed because no error was thrown.
- After `LedgerEvent.validateReferences` checked the space of the place reference, the same command was green: 3 tests passed.

## Spending by place

- `swift test --filter FinancialReportPlaceTests`: red with the API shape only (the row place was always nil, and there was no place order). All 5 tests failed with 6 issues: there was no group for the place, the group order was wrong, and the rows had no place.
- After the row copied `event.content.annotations.place` and place keys were ordered by id with the absent key first, `swift test --filter "FinancialReportPlaceTests|FinancialReportGroup|LedgerEventPlaceTests|FinancialReportTotalsTests"` was green: 24 tests in 5 suites passed.
- Scenarios: refund at a place (`aRefundAtAPlaceLowersItsNetSpending`), excluded event (`anExcludedEventAddsNoRowToItsPlace`), two places with one name (`twoPlacesWithOneNameStaySeparate`), place group order (`placeGroupsFollowTheirIdsWithTheAbsentKeyFirst`), row place (`aReportRowCarriesThePlaceOfItsEvent`).

## Root mockup

- The new and changed Places tests were run against the committed mockup (`git show HEAD:docs/design/mockups/root-screens.html`, passed in with `MOCKUP_PATH`). Result: red, with 6 failures and 1 error.
  - The linked refund had no place (`KeyError: 'placeKey'`).
  - The excluded record left Central Market at "€52.75, 2 records".
  - The pin labels had no address.
  - "Both stay on your devices" was present.
  - There were no search suggestions and no Apple Maps privacy text.
- Against the changed mockup, `python3 -m unittest tools.tests.test_root_mockup_places tools.tests.test_root_mockup_records.RecordsAttachmentLocationTests tools.tests.test_root_mockup_records.RecordsS7RussianTests` was green: 32 tests.
- The template harness missed one defect that the browser showed. Suggestion rows that the input listener redraws had no click handler, because `bindActions` ran only in `render()`. Fix: `bindActions(root)` for the redrawn part.
- Browser check (Chrome, iPhone 440 x 956, light, EN):
  - Typing "corner" lists the saved Corner Supermarket (14 Chavchavadze Ave) and the Apple Maps Corner Supermarket (5 Pekini Ave), and the field keeps focus.
  - A real click checks the result.
  - Done saves it, and the map shows the record at the new pin, with no pin overlap among 7 pins.
- Not checked in this change: VoiceOver output, dark mode and xxL for the search rows, and iPad.

## Review fixes

- An independent review found that SwiftLint strict failed on two long lines, and that an event accepted from a draft lost its place. It also found mockup defects: a retyped name, listener growth, places added before the save, and Link purchase.
- `swift test --filter AcceptedAnnotationsTests`: red. `theReviewedPlaceReachesTheAcceptedEvent` failed because `annotations().place` was nil. After `annotations(applying:)` copied `associations.place`, the command was green. The ledger-models delta modifies "Accepted event annotations".
- The new mockup tests were written after these fixes. They were checked by mutation, using `MOCKUP_PATH` copies:
  - Without the retyped-name rule, the retype test fails (once the case uses a name that two places share).
  - With the old global `bindActions()` rebinding, the listener test fails with "5 != 1".

## Integration

- `./tools/openspec.sh validate add-place-spending-report --strict --no-interactive`: valid.
- `./tools/check.sh`: the Python suite ran 1579 tests with 2 failures, both in `test_verify_project`. The two new Swift test files had made the tracked Xcode project stale.
  - `python3 tools/verify-project.py --write` added only those two files (8 lines).
  - `python3 -m unittest tools.tests.test_verify_project` then passed.
  - The steps of `check.sh` after the suite ran separately; their results follow.
- `./tools/analyze.sh`: passed. 709 of 709 first-party Swift files had compiler evidence, and there were 0 violations.
- The steps of `check.sh` after the suite all passed: `verify-project.py`, `verify-skills.py`, `plutil -lint`, `./tools/lint.sh`, and `swift test --enable-code-coverage -Xswiftc -warnings-as-errors` (all suites passed, including 1702 tests in 280 suites of VeyrandiCoreTests). `verify-coverage.py` reported production line coverage of 93.12%, above the 92.77% floor.
- `git diff --check`: clean.
