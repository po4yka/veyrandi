# Evidence

## Task 1.1: origin of an import row (2026-12-02)

Base: `main` at `37d1e09b8`, branch `feat/history-origin`. Logs are in `.local-output/add-mac-agent-access/` of the main checkout (`history-*`).

- `LedgerEventOrigin` gets an optional `imported` value (`LedgerEventImport`): the import identifier, the source kind (statement, message, receipt, other), the source label of at most 60 characters, an optional quote of at most 200 characters, and the set of inferred fields (category, counterparty, kind, date). The archive form is `LedgerWireEventOrigin.imported`; an unknown kind, an unknown field, or a field two times is refused.
- The core keeps the origin of the first save and removes from the inferred set each field whose value a later command of the person changes. A command with an agent receipt keeps the set. The quote folds each run of white space into one space.

| Scenario or rule | Test | Result |
| --- | --- | --- |
| Limits of the label and the quote; folded white space; an empty quote | `LedgerEventOriginTests` "The source label holds at most 60 characters and the quote at most 200" | passed |
| A note change keeps the set; a date change of the person removes `date`; a date change of an agent keeps the set | `LedgerEventOriginTests` "A change of an inferred field removes it from the set and keeps the origin" | passed |
| Person changes an inferred category (spec scenario) | `NativeRecordEditTests.aCategoryChangeOfAnImportedRecordRemovesOnlyTheInferredCategory` | passed |
| An agent category change, then trash and restore, keep the whole origin | `NativeAgentRecordOriginTests.anAgentChangeKeepsTheInferredFieldsAndTrashAndRestoreKeepTheImportOrigin` | passed |
| The archive returns an imported origin and refuses a damaged one | `LedgerWireEventOriginTests` "An imported origin returns with its source, quote, and inferred fields, and a broken one is refused" | passed |

An independent review of the patch found the place of the rule sound and found two points that are fixed: an agent edit removed the inferred mark, and a quote with a line break or a tab was refused. Recorded and not changed: the core refuses a quote with a format character, such as a zero-width joiner or a direction mark; the staging of task 2.1 must clean the quote before it reaches the core, with the card number mask. The import identifier stays opaque, so a restore into a new space keeps it as it is.

| Check | Command | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| Package tests | the Swift Testing helper on the complete bundles `VeyrandiCoreTests`, `VeyrandiApplicationTests`, `VeyrandiPersistenceTests`, `VeyrandiCLITests` | 0, 0, 0, 0 | 1888, 1740, 576, and 11 tests passed | `history-test-*.log`, `history-build-*.log` |
| Mac app | `xcodebuild ... -scheme VeyrandiMac build` with the local entitlements | 0 | built (before the last review fixes, which touch the core and tests only) | `history-mac-build.log` |
| Lint | `mise exec -- ./tools/lint.sh` | 0 | passed | `history-lint.log` |
