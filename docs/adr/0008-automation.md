# 0008. Decisions in Automation

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiApplication: Personal data API

- A token is shown once and the file keeps only its SHA-256 digest. A grant gives no bank authority and reaches only the open book of this device. (`Sources/VeyrandiApplication/Automation/NativePersonalAPI.swift`)
- An unreadable grants file gives no grants, so no token of it is accepted. (`Sources/VeyrandiApplication/Automation/NativePersonalAPI.swift`)
- An existing file that cannot be read or decoded throws. A change never replaces it with a shorter list. (`Sources/VeyrandiApplication/Automation/NativePersonalAPI.swift`)
- Each active record gives one row per account movement. The category is that of the part that moved the money, and a split part names each of its categories. (`Sources/VeyrandiApplication/Automation/NativePersonalAPI.swift`)
- Grants are device data, not book data, so no backup or sync holds them. (`Sources/VeyrandiApplication/Automation/NativePersonalAPI.swift`)

### VeyrandiApplication: Shortcuts automation

- The catalog holds no credential and no ledger authority. Hidden mode removes every amount before the host app writes it. (`Sources/VeyrandiApplication/Automation/NativeAutomationCatalog.swift`)
- totals is empty when amounts are hidden or the catalog is truncated. A partial total is no total. (`Sources/VeyrandiApplication/Automation/NativeAutomationCatalog.swift`)
- A due item before today is no longer due, however old the catalog is. Records stop at the day of the catalog. (`Sources/VeyrandiApplication/Automation/NativeAutomationCatalog.swift`)
- A due item with no amount or an estimated amount makes the total inexact, so there is no total. A transfer record has no amount by design and does not change the total. (`Sources/VeyrandiApplication/Automation/NativeAutomationCatalog.swift`)
- A record with detailed components has no single signed amount in the catalog. The coverage is partial. (`Sources/VeyrandiApplication/Automation/NativeAutomationCatalog.swift`)
- A Shortcuts run can fill a required amount with a default in the device currency. The action asks for the amount again instead of ending. (`Sources/VeyrandiApplication/Automation/NativeAutomationEntryRequest.swift`)
- NativeAutomationEntryRequest holds stable identifiers only and is no financial write. The host app turns it into an unsaved draft, and the shared ledger path saves it after review. (`Sources/VeyrandiApplication/Automation/NativeAutomationEntryRequest.swift`)
- Two requests with the same values are two requests, because the person sent the action twice. The id is the identity. (`Sources/VeyrandiApplication/Automation/NativeAutomationEntryRequest.swift`)
- A name never replaces a missing identifier when validate checks the request. (`Sources/VeyrandiApplication/Automation/NativeAutomationEntryRequest.swift`)
- draft(in:locale:) checks the current book again, because the catalog can be older than the ledger. (`Sources/VeyrandiApplication/Automation/NativeAutomationEntryRequest.swift`)
- The request file has complete protection, so it cannot be read while the device is locked. A request stays until the host saves its draft. (`Sources/VeyrandiApplication/Automation/NativeAutomationRequestStore.swift`)
- An unreadable file gives no requests, because a request that cannot be read cannot be reviewed. (`Sources/VeyrandiApplication/Automation/NativeAutomationRequestStore.swift`)
- A file that exists but cannot be read stops the change. A write would replace the waiting requests with the new list. (`Sources/VeyrandiApplication/Automation/NativeAutomationRequestStore.swift`)

### VeyrandiUI: First-release scope

- Read connections to banks are not in the first release, so the page has no account row. (`Sources/VeyrandiUI/Automation/NativeConnectionsPage.swift`)

### VeyrandiUI: Personal API

- A token shows once after it is made. Revoke ends it at once. (`Sources/VeyrandiUI/Automation/NativePersonalAPIPage.swift`)

### VeyrandiUI: Shortcuts

- The system owns installed shortcuts and their runs. The page therefore shows no install state and no run history. (`Sources/VeyrandiUI/Automation/NativeShortcutsHub.swift`)

### VeyrandiUI: Spreadsheet export

- Forget folder ends the access. Files that were delivered stay in the folder, under the control of its provider. (`Sources/VeyrandiUI/Automation/NativeSpreadsheetPage.swift`)
- The folder belongs to the device. A delivery belongs to one space. (`Sources/VeyrandiUI/Automation/NativeSpreadsheetPage.swift`)
