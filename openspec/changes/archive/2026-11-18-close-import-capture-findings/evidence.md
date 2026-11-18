# Evidence

All commands ran in the worktree of the branch `claude/open-import-661eea`. Logs are in `.local-output/` (`open-red1.log`, `open-green1.log`, `open-green2.log`).

| Scenario | Test |
| --- | --- |
| Western text file; the choice of the other character set | `NativeImportReadingRulesTests`: `legacyCharacterSets`, `legacyQIF`, `characterSetChoices`, `chosenCharacterSet`; `NativeBankImportSessionTests.anotherCharacterSetReadsTheSameBytesAgain` |
| Day and month in either order | `NativeImportReadingRulesTests.ambiguousDates` |
| Cells without a reference and ISO date cells; sheet limits | `NativeImportReadingRulesTests`: `cellsWithoutAReference`, `mixedReferences`, `isoDateCells`, `sheetLimits` |
| One name under two groups | `NativeImportReadingRulesTests.categoryUnderTwoGroups` |
| Every record moved to Trash one by one | `NativeImportReadingRulesTests.everyRecordTrashedSingly`; `NativeImportUndoTests.importAgainAfterUndo` for Undo import |
| Payment added after its lead day; a reminder that fired | `SystemSurfaceProjectionTests.aLeadDayThatIsPastMovesToTheNextDayBeforeTheDueDate`; `NativeUpcomingDueNotificationCodecTests`: `lateFireTime`, `firedRecord` |
| Skipped version | `NativeWhatsNewTests.anUpdateThatSkipsAVersionShowsTheNotesOfTheSkippedVersion` |

Before the fixes, `swift test --filter "NativeImportReadingRulesTests|NativeCaptureGapTests|NativeEntryRepeatSourceTests|SystemSurfaceProjectionTests|NativeRecordCSVTests|NativeOperationalProtectionTests"` exited 1 with the expected behavior failures. After the fixes, `swift build --build-tests` exits 0 and `swift test --filter "VeyrandiApplicationTests|VeyrandiShellTests|VeyrandiIntegrationsTests|VeyrandiPersistenceTests|VeyrandiCLITests"` exits 0.

Gaps: no Xcode or Simulator build ran, so the views under `#if os(iOS)` have no compile evidence, and the map step text was not rendered in English or Russian. The real notification center was not exercised; the fire time and the fired record are tested as pure functions.
