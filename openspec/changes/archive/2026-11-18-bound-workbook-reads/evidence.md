# Evidence

All commands ran in the worktree of the branch `claude/audit-unread-code-a30fa1`.

| Scenario | Test |
| --- | --- |
| Sheet list that names one sheet many times | `NativeXLSRecordTests.repeatedSheetPositionIsReadOnce` |
| Workbook with too many sheets | `NativeXLSRecordTests.tooManySheetsAreUnreadable` |
| Sheet with one cell in a far column | `NativeXLSRecordTests.sparseWideSheetGivesNoSheet` |
| Record limit of an XLS stream | `NativeXLSRecordTests.tooManyRecordsAreUnreadable` |

| Command | Result |
| --- | --- |
| `swift test --filter "VeyrandiApplicationTests.Native(Import\|Bank\|Workbook\|XLS)"` | exit 0, 76 tests in 8 suites |

Not covered by a test: the same sheet named twice in an XLSX sheet list. The XLSX reader uses the same rule on the part path; the XLS test covers the rule.
