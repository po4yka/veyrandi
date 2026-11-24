# Evidence

Source: branch `claude/approval-undo-cabad3`, the working tree of the final patch. Date: 2026-11-24.
Simulator: `Veyrandi approval-undo` (iPhone 17, iOS 27.0), a dedicated destination.

## Package checks (tasks 1.1, 1.2, 2.2)

| Command | Result |
| --- | --- |
| `swift build --build-tests` | exit 0 |
| `swift test --skip-build --filter "NativeApprovalUndoNotice\|NativeRecordUndoNoticeTests\|NativeOccurrenceApprovalUndoTests\|NativeOccurrenceSubmissionTests\|NativeRepeatingPaymentTests"` | exit 0; 48 tests in 4 runs (7, 24, 10, 7) passed |

`NativeOccurrenceApprovalUndoTests` (task 1.1) covers these cases:

- Success: the record is in Trash, the balance is the opening balance again, and the payment equals the pending payment of before the approval. The same receipt does not apply a second time.
- A slot with no stored entry: the plan stores no entry after the undo, the calendar generates the slot as planned, and a second approval has its own undo.
- A slot with an earlier entry: that entry gets its outcome back.
- A changed record and a changed plan: Undo refuses with `changed`; the record and the approved payment stay.
- The receipt refuses a state that the Approve did not save.
- The ledger still refuses a plan update that drops an entry with an obligation or with a record that has its financial effect.

`NativeApprovalUndoNoticeTests` (tasks 1.2 and 2.2) covers the notice: a failed save keeps the record and the approved payment and shows the failure message; a changed payment shows the stale message and changes nothing; a successful Undo closes the notice. `NativeApprovalUndoNoticeStringsTests` checks that the two new texts have English and Russian values.

## Screen text and lint (task 2.1)

| Command | Result |
| --- | --- |
| `python3 tools/screen_text_lint.py --check` | exit 0 |
| `./tools/lint.sh` | exit 0 |
| `python3 tools/verify-project.py` | exit 0, "Xcode project matches project.yml." |

New catalog keys: "Payment approved" («Платёж подтверждён») and "The payment changed. Nothing was undone." («Платёж изменился. Ничего не отменено.»). The message has no amount, so hidden mode needs no second text.

## UI test (task 2.3)

`VEYRANDI_SIMULATOR_ID=09284B52-07D1-4618-8847-835F74CDBABC ./tools/test-ios.sh ui VeyrandiUITests/NativeRepeatingPaymentTests/testUndoAfterApproveReturnsThePendingPayment`: exit 0, "Verified ui xcresult: 1/1 tests passed."

The first run failed at "Undo must be reachable in the sheet": the stack under the sheet shows the same banner, and the test took that copy. The test now takes the copy that a tap can reach. The product code did not change between the runs.

## Simulator captures (task 3.1)

Captured with AXe from the ad-hoc Simulator build with example data (`-native-test-demo`), after Approve of a new payment "Rent" of EUR 40. The images are in `.local-output/captures/` and are not tracked.

| Image | State |
| --- | --- |
| `approve-banner-light.png` | The payment sheet, light appearance: "Payment approved", Undo, Close |
| `approve-banner-dark.png` | The same sheet, dark appearance |
| `approve-banner-hidden-planning.png` | The Planning root with hidden mode on: the same banner, no amount in the message |

Observed by hand after the hidden-mode capture: Undo on the Planning banner closed the banner, and the row read "Rent, Planned, not paid, €40.00" again.

Not captured: the sheet itself with hidden mode on, and the stale and failure messages on the Simulator. The notice tests cover those two messages.

## Documents and validation (tasks 3.2, 3.3)

- `git diff` shows that the "not built" notes are gone from `docs/design/spec/05-cash-flow-and-chart-language.md` (the file of DESIGN.md section 5) and from the row "Undo of an approval" in `docs/product-decisions.md`.
- `./tools/openspec.sh validate undo-planned-approval --strict --no-interactive`: exit 0, "Change 'undo-planned-approval' is valid".

## Review

Two independent read-only reviews of the patch ran: the general reviewer and the money reviewer. Confirmed findings, all fixed before the final checks:

- The new ledger rule let an update drop each entry with a record. It now needs the record in Trash in the same command.
- Undo failed with a different error when an earlier record of the slot was restored from Trash. It now refuses with `changed`.
- The receipt took its revisions from a book that could be newer than the Approve. It now refuses such a book.
- A discard that found the Approve saved showed no banner. It now shows it.

Known limits, not changed:

- A record that a person restores from Trash after Undo is a plain expense; the payment stays pending.
- VoiceOver gets no announcement after a successful Undo of an approval, because the banner closes with no new text.
- No banner shows when the financial read is not available at the moment of the save.
