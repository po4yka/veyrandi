# Proposal

## Why

An audit of the code that earlier audits did not read found three ways in which a small workbook takes all memory of the app. The sheet list can name one sheet many times, and each entry was read and kept again. One cell in a far column made each row as wide as that column. An XLS stream of empty records took many times its size. The limits of 100,000 rows and 256 columns for one sheet did not bound these cases.

## What Changes

- A sheet that the sheet list names again is read once.
- A workbook with more than 64 sheets is unreadable.
- The rows of all sheets of one workbook, each counted at the width of its sheet, are limited to 4,000,000 cells. A sheet that does not fit gives no sheet.
- An XLS workbook stream with more than 4,000,000 records is unreadable.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `ledger-models`: the bank-file readers requirement gains the sheet, cell and record limits of a workbook.

## Impact

`Sources/VeyrandiApplication/Import/NativeXLSReader.swift`, `NativeXLSXReader.swift` and `NativeWorkbookGrid.swift`. No stored format changes. A bank export is far below each limit.
