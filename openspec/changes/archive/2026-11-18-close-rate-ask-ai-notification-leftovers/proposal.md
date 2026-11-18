# Close the rate, Ask AI and notification leftovers

## Why

Three items stayed open after the second audit round.

- The Federal Reserve adapter has no production caller and no confirmed response. The download endpoint returned an empty body to each request form, and the H.10 release page says that the Data Download Program page is removed on 1 July 2027.
- The digit rule of an Ask AI reply let an amount pass before a plural count word ("1200 charges") and refused a bare year, a day after its month and a Russian number with an ending ("3-х"), which are not amounts.
- The notification budget did not lend an unused share of one center to another center.

## What Changes

- Remove the Federal Reserve source: the adapter, the CSV parser that only it used, its capability entry, its tests and its requirement.
- Bound each count in a reply by the request context. Accept a year inside the dates of the context, a day on each side of its month name, and a Russian number ending.
- Lend the unused shares of the upcoming-due, purchase and warranty centers, with a reserve for each owner. Record the budget as a requirement.

## Capabilities

### Modified Capabilities

- `currency-rate-sources`: three requirements lose the Federal Reserve source; "Federal Reserve download link parameters" is removed.
- `analysis-services`: "Counts and periods in digits" is modified.
- `notification-services`: "Pending notification budget" is added.

## Impact

- `Sources/VeyrandiCore/Domain/Exchange/FXSource.swift`, `Sources/VeyrandiApplication/Exchange/FXCapabilities.swift`, `Sources/VeyrandiIntegrations/Exchange` (`FXCSV.swift` removed).
- `Sources/VeyrandiApplication/Analysis/NativeConversationAmountCheck.swift` and its two callers; the instructions of the prompt.
- `Sources/VeyrandiIntegrations/Notifications/NativeNotificationBudget.swift` and the budget call of three centers.
- No stored format changes. `FXSource` loses one case; the project has no users and no stored value is kept.
