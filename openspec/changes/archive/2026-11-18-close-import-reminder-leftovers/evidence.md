# Evidence

All commands ran in the worktree of the branch `claude/left-import-4bf2f1`. Logs are in `.local-output/` (`red.log`, `green1.log`, `green2.log`).

| Scenario | Test |
| --- | --- |
| Western text file; Central European text file | `NativeImportReadingRulesTests`: `characterSetChoices`, `otherCodePages` |
| Page that the bytes cannot tell apart | `NativeImportReadingRulesTests.chosenCodePage` |
| UTF-16 without a byte order mark | `NativeImportReadingRulesTests.wideWithoutAMark` |
| Large sheet part | `NativeImportReadingRulesTests.streamedSheet`; `sheetLimits` for the limits |
| Payment added after the last reminder hour; no time before the due date | `NativeUpcomingDueNotificationCodecTests.reminderAfterTheLastHour` |
| Reminder time that came while notifications were off | `NativeUpcomingDueNotificationCodecTests.timeThatCameWhileNotificationsWereOff` |

The weight rule and the byte order mark of the CSV of chosen records have no canonical requirement. Their tests are `NativeCaptureGapTests.weightWithoutOf` and `NativeRecordListingTests.theCSVHasOneQuotedRowPerRecordAndAccount`.

## Failure before the fix

On the base revision `707b37a4`, with the new tests written against the earlier interfaces (`red.log`, exit 1): the large sheet part threw `unreadable`; UTF-16 without a mark gave no character set; `zapłata kartą` read as `zap³ata kart¹`; `2 pounds cheese 5.40` gave no amount; the CSV had no mark; a payment added at 21:00 on the day before its due date gave no request. The rule for notifications that were off has no test on the base revision: the code kept each fired time when a publication found notifications off.

## Checks

- `swift build --build-tests`: exit 0.
- `swift test --filter "NativeImportReadingRulesTests|NativeCaptureGapTests|NativeRecordListingTests|NativeUpcomingDueNotificationCodecTests"`: exit 0.
- `swift test --filter "VeyrandiApplicationTests.Native(Import|Bank|Workbook|XLS|Capture|Message|RecordListing)|VeyrandiIntegrationsTests.*Notif|UpcomingDue|SystemSurface"`: exit 0, 255 tests.
- `./tools/openspec.sh validate close-import-reminder-leftovers --strict --no-interactive`: valid.

## Independent review

A static review of the patch found three defects, all fixed before the last check run: a bare count next to pounds (`25 pounds taxi for 2 people`) dropped the pounds; binary 16-bit values read as UTF-16; a failed part stream relied on the parser to report the failure. The last run of the build and of the third command above followed these fixes: exit 0, 255 tests.

## Gaps

- The iOS-only files `NativeBankImportMap.swift` and `NativeBankImportSessionTests.swift` were not compiled: no Simulator build ran in this session.
- `UserNotificationsUpcomingDueCenter` was not run against the real notification service.
- A time that came between two publications that both found notifications on still counts as fired.
- A reminder that the person got after the last allowed publication and before notifications went off can come a second time.
