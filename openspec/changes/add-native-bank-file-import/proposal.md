## Why
F-023 plans bank-file import, but the native app has only the Core import models. A person cannot bring a bank statement or a spreadsheet history into the ledger.

## What Changes
- Readers for delimited text (CSV, TSV, TAB, TXT), XLSX, XLS, OFX, QFX, and QIF, with no new dependency.
- A pure evaluation of the mapped rows: explicit date format, decimal separator, and amount sign; account, currency, category, and group resolution; failure reasons; duplicates of an earlier import of the same file.
- Planned accounts for Account values that match no open account: create, import into the target account, or skip.
- Category groups: a `Group:Category` cell or a Group column puts a new category under an existing or a new parent category.
- One atomic ledger command for the selected rows, through the retained review boundary.
- A native import sheet with a file picker, opened from Transactions.

## Capabilities
### Modified Capabilities
- `ledger-models`: native bank-file reading, mapping, and commit.

## Impact
VeyrandiApplication (readers, evaluation, command), VeyrandiUI (sheet, Transactions entry, String Catalog). No persistence format change, no dependency, no entitlement: the file picker gives read access to one file the person chose.
