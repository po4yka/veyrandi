# Proposal

## Why

The change `close-import-capture-findings` left six items open: the workbook reader held one inflated part, UTF-16 without a byte order mark and code pages other than Windows-1251 and Windows-1252 were not read, `2 pounds cheese 5.40` gave two amounts, the CSV of chosen records had no byte order mark, a payment added after the last reminder hour got no reminder, and a reminder time that came while notifications were off counted as fired. The owner decided to fix them.

## What Changes

- Each workbook part inflates as a stream into the XML reader. The reader holds no inflated part.
- UTF-16 without a byte order mark is read from the zero bytes of its ASCII characters. The code pages are Windows-1250, Windows-1251, Windows-1252, Windows-1253 and Windows-1257; the map step offers each page that can read the bytes.
- A number before `pound(s)` and a product word is a weight when the passage has another amount.
- The CSV of chosen records starts with the UTF-8 byte order mark.
- A reminder with no reminder hour left before its due date fires 15 minutes after the publication, if that is before the due date.
- A reminder time that came while notifications were off does not count as fired.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `ledger-models`: the bank-file readers requirement gains the code pages, UTF-16 without a mark, and the streamed workbook part.
- `notification-services`: the reminder timing requirement gains the reminder after the last hour and the rule for notifications that were off.

## Impact

`Sources/VeyrandiApplication/Import`, `Capture` and `Reporting/NativeRecordListing.swift`; `Sources/VeyrandiIntegrations/Notifications`; `Sources/VeyrandiUI/Import/NativeBankImportMap.swift`; three String Catalog entries; the matching tests. The defaults gain one key with the last time at which notifications were allowed. No dependency, no stored ledger format, no network use.
