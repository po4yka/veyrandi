# Proposal

## Why

The audit of the import, capture, entry and data-flow use cases left findings that needed an owner decision. The owner decided to fix them. Some fixes change a rule that a canonical spec states or omits: the character set of a text file, the limits of a workbook read, the note for one category under two groups, a second import after records moved to Trash, a reminder whose lead day is past, and What's new after a skipped version.

## What Changes

- A CSV, TSV, TAB, TXT or QIF file whose bytes are not UTF-8 or marked UTF-16 is read in the more likely of Windows-1251 and Windows-1252, and the map step offers the other one.
- Dates that fit day first and month first carry a mark, and the map step names the other pattern.
- A workbook sheet is read up to 100,000 rows and 256 columns; the read stops at the row limit. A cell without a reference and an ISO 8601 date cell are read.
- One new category name under two groups makes one category, and the map step names the other groups.
- Records of an import that the person moved to Trash one by one stay imported; only one Trash group with every record (Undo import) lets the file import again.
- A reminder whose lead day is past fires at the reminder hour of the next day before the due date, once.
- What's new lists the changes of each version after the last seen one, so a skipped version keeps its notes.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `ledger-models`: the bank-file readers, the import category groups and the import commit requirements gain the rules above.
- `notification-services`: the reminder timing requirement gains the late reminder rule.
- `app-shell`: the What's new requirement covers skipped versions.

## Impact

`Sources/VeyrandiApplication/Import`, `SystemSurfaces` and `WhatsNew`; `Sources/VeyrandiIntegrations/Notifications`; `Sources/VeyrandiUI/Import` and `WhatsNew`; five String Catalog entries; the matching tests. The defaults gain one key with the fire times of due reminders. No dependency, no stored ledger format, no network use.
