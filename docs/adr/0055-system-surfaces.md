# 0055. Decisions in SystemSurfaces

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiApplication: Money rounding

- SystemSurfaceContentParts.amount rounds to the minor units of the currency. Rounding makes the amount an estimate. (`Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceContentParts.swift`)

### VeyrandiApplication: Notification inbox

- The inbox text is the delivered text. The inbox shows nothing that the notification did not show. (`Sources/VeyrandiApplication/SystemSurfaces/NativeNotificationInbox.swift`)

### VeyrandiApplication: Reminders

- A lead day that is already past moves to today, so a late-added payment still gets a reminder before its due date. On the due date nothing is left to announce. (`Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceDueReminder.swift`)
- monthlyReviews returns the next six first days of a month, so a long absence does not lose a review. On a first day it includes today, because its hour may still be ahead. (`Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceDueReminder.swift`)
- Item identifiers use ":", which a notification request identifier does not allow. Each other unsafe character becomes "-". (`Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceDueReminder.swift`)
- The upcoming list has no payment on its own due day, so 1 day is the least lead. (`Sources/VeyrandiApplication/SystemSurfaces/SystemSurfacePreferences.swift`)

### VeyrandiApplication: System surfaces

- A reporting-currency row without a value has an unknown balance, not a missing rate. (`Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceContentParts.swift`)
- Upcoming lists a future record only with a spending part, as reports classify it. Income, refunds, and transfers between own accounts are not listed. The amount is the spending part. (`Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceContentParts.swift`)
- The monthly cost is the average month of the 12-month subscription plan. It is nil when the plan has a gap or a subscription in another currency. (`Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceContentParts.swift`)
- daysLeft counts whole days after the given day through the period end. Today does not count. (`Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceDisplay.swift`)
- Timeline entries use the gregorian day in the snapshot time zone, not the device zone. (`Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceDisplay.swift`)
- An explicit widget selection must be present in full before the widget shows figures. (`Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceSelection.swift`)
- The builder is pure and synchronous. The app runs it off the main actor, once for each change of its inputs. (`Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceSnapshotBuilder.swift`)
- content(_:) ignores the app lock. Only snapshot(_:) and the surface projections apply it. (`Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceSnapshotBuilder.swift`)
- snapshot(_:) never throws. A failed calculation gives an unavailable state, not a value. (`Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceSnapshotBuilder.swift`)
- The Overview query counts weekdays from Monday as 1. The input uses the Calendar convention with Sunday as 1. (`Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceSnapshotBuilder.swift`)
- The host app is the only writer of the snapshot file in the shared App Group container. (`Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceSnapshotFile.swift`)

### VeyrandiApplication: System surfaces privacy

- The warning identifier names the budget, envelope, and period start. The center sends it once for each period. (`Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceBudgetWarning.swift`)
- An envelope with an unknown status, as in hidden mode, gives no warning. (`Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceBudgetWarning.swift`)
- A shown widget marks amounts and names privacy sensitive, so the system covers them on a locked device. (`Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceDisplay.swift`)
- Widget disclosure order is app lock, then hidden mode, then amounts and names (owner decision 2026-11-22). The trip Live Activity does not use this rule and stays generic. (`Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceDisplay.swift`)
- The app removes the snapshot and reloads widget timelines when the app lock is on or hidden mode comes on. The system gives no confirmation of a reload, so an earlier render can stay (owner decision 2026-11-24). (`Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceDisplay.swift`)
- The monthly review reminder shows no name and no amount in any privacy mode. (`Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceDueReminder.swift`)
- Hidden mode removes every amount and financial mark. Names, dates, and counts stay. Only a spending category with spending has a row, and the row order is its rank. (`Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceHiddenProjection.swift`)
- Every default choice discloses less. (`Sources/VeyrandiApplication/SystemSurfaces/SystemSurfacePreferences.swift`)
- The host app is the only writer of the snapshot. Privacy applies before the snapshot leaves the app: an app lock removes all content, hidden mode removes every amount and financial mark. (`Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceSnapshot.swift`)
- With the app lock on, no figure, name, or count leaves the app. (`Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceSnapshot.swift`)
- In hidden mode the content holds no amount and no financial mark. (`Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceSnapshot.swift`)
- Every amount is nil while hidden mode is on, and also when the value is unavailable. (`Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceSnapshot.swift`)
- hasIncome is false while hidden, because the income marker is a financial mark. (`Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceSnapshot.swift`)
- isOver is nil while hidden, because over is a financial status. (`Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceSnapshot.swift`)
- isOver is nil while hidden, because over is a financial status. (`Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceSnapshot.swift`)
- isOver is nil while hidden, because over is a financial status. (`Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceSnapshot.swift`)
- isMissingRate stays true while hidden, because a missing rate is not a financial amount. (`Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceSnapshot.swift`)
- isMissingRate stays while hidden. (`Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceSnapshot.swift`)
- The trip currency stays while hidden, so a mask shows the trip currency. (`Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceSnapshot.swift`)
- The app lock takes priority over an unavailable reason. (`Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceSnapshotBuilder.swift`)
- ActivityKit can retain this payload. It holds only a day count and presentation data. (`Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceSnapshotFile.swift`)

### VeyrandiApplication: System surfaces security

- A link comes from an untrusted URL. Any unknown path, missing identifier, or extra part gives nil. (`Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceLink.swift`)

### VeyrandiUI: Hidden amounts

- A delivered notification body can hold an amount, so hidden mode shows only the kind and the title. (`Sources/VeyrandiUI/SystemSurfaces/NativeNotificationInboxPage.swift`)

### VeyrandiUI: System surface links

- SystemSurfaceLinkTarget.resolve switches the space first for a link to a space in otherSpaces, unless keepsSpace holds it. A link never opens a route of an unmounted ledger, and a link for an unknown space is ignored. (`Sources/VeyrandiUI/SystemSurfaces/SystemSurfaceLinkRouting.swift`)
- resolveWhenReady returns nil when the caller must retry after a sheet closes, a save or load ends, or the book list arrives. (`Sources/VeyrandiUI/SystemSurfaces/SystemSurfaceLinkRouting.swift`)
- openEntryReview keeps an open sheet, and the draft waits for the next Add sheet, so raw input is never replaced. It opens behind the app lock cover. (`Sources/VeyrandiUI/SystemSurfaces/SystemSurfaceLinkRouting.swift`)
- open navigates behind the app lock cover. An open sheet stays, and the Add sheet opens only when no sheet is open, so a draft is never replaced. A month outside the book keeps the shown month, because Overview offers no way back from it. (`Sources/VeyrandiUI/SystemSurfaces/SystemSurfaceLinkRouting.swift`)
- A link to a trashed or missing record opens the tab at its root. It never shows an empty page. (`Sources/VeyrandiUI/SystemSurfaces/SystemSurfaceLinkRouting.swift`)

### VeyrandiUI: System surfaces

- Payment, renewal, and month reminders are off by default. Turning one on asks for notification permission only when the person has not answered the system request yet. (`Sources/VeyrandiUI/SystemSurfaces/NativeSystemSurfaceSettings.swift`)
- The widget extension reads palette colors by name from the asset catalog of this module, because it has only the palette of its snapshot. (`Sources/VeyrandiUI/SystemSurfaces/SystemSurfacePaletteAsset.swift`)

## Checks

[Rules and their checks](../rules.md) maps the rules of this document to these checks:
[`widget-file-write`](../rules.md#source-rules).
