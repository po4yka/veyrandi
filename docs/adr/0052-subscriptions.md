# 0052. Decisions in Subscriptions

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiApplication: Subscriptions

- A price edit that applies from the next charge starts on the first charge after today. With no charge left it starts today. The day is never before the edit start that Core allows. (`Sources/VeyrandiApplication/Subscriptions/NativeSubscriptionCancellation.swift`)
- Undo restores the earlier plan on top of the revision that the change saved. Recorded payments are not part of a plan, so they stay. Undo is possible only when the saved change retired no term that the earlier plan still uses. (`Sources/VeyrandiApplication/Subscriptions/NativeSubscriptionCancellation.swift`)
- Cancel ends the terms after its day and keeps the day. Keep runs the terms to the end of the horizon again. Delete removes an archived subscription. (`Sources/VeyrandiApplication/Planning/NativeSubscriptionEditing.swift`)
- Keep restores only ends. A later term or a pause after the day would be lost, so such a cancel cannot be kept. (`Sources/VeyrandiApplication/Planning/NativeSubscriptionEditing.swift`)
- Finding repeating charges creates nothing. Only the picked candidates become plans, and no payment is added. (`Sources/VeyrandiApplication/Subscriptions/NativeSubscriptionDiscoveryReview.swift`)
- A discovered subscription uses the latest charge date as the start and the schedule anchor, so the anchor and the charge day agree. It runs for one year, like a new manual subscription. (`Sources/VeyrandiApplication/Subscriptions/NativeSubscriptionDiscoveryReview.swift`)
- Reactivation keeps the same identity. Earlier terms, payments, and history stay, and the plan horizon grows to the end of the new terms. (`Sources/VeyrandiApplication/Subscriptions/NativeSubscriptionProfileEditing.swift`)
- A reminder is a plan for a notification, not evidence that one was delivered. (`Sources/VeyrandiApplication/Subscriptions/NativeSubscriptionReminders.swift`)
- A service never suggests a price, so the person enters the amount. (`Sources/VeyrandiApplication/ServiceCatalog/NativeSubscriptionServices.swift`)
- The catalog has real services with their real names (owner request, 2026-12-24). This replaces the rule that template names are generic. The generic templates stay for a payment with no brand, such as a gym or an insurance. (`Sources/VeyrandiApplication/ServiceCatalog/NativeServiceCatalog.swift`)
- The names and the marks are in the bundle. The app loads no service list and no logo from the network, because that request tells a server what the person pays for. (`Sources/VeyrandiApplication/ServiceCatalog/NativeServiceCatalog.swift`)
- A subscription stores the identifier of its service, not the mark. The mark follows the catalog, and a service that leaves the catalog gives the mark of a subscription with no service. (`Sources/VeyrandiCore/Domain/Planning/SubscriptionProfile.swift`)
- A found charge gets a service only when the payee has the exact name of one service. (`Sources/VeyrandiApplication/ServiceCatalog/NativeServiceCatalog.swift`)
- A record shows the mark of a service only through the reviewed link to the subscription, never through its name. (`Sources/VeyrandiApplication/Ledger/NativeEntityIdentity.swift`)
- chargeChoices lists components that no subscription already claims. Names and merchant hints never create a link. (`Sources/VeyrandiApplication/Subscriptions/NativeSubscriptionStatus.swift`)
- NativeSubscriptionYearComparison counts recorded payments in another currency separately and leaves them out of last, because no rate is assumed. (`Sources/VeyrandiApplication/Subscriptions/NativeSubscriptionTypeCosts.swift`)
- NativeSubscriptionYearComparison counts recorded payments in another currency separately and leaves them out of last, because no rate is assumed. (`Sources/VeyrandiApplication/Subscriptions/NativeSubscriptionTypeCosts.swift`)

### VeyrandiUI: Localization

- The percent text has a whole percent with its sign. Russian puts a narrow space before the percent sign. (`Sources/VeyrandiUI/Subscriptions/Review/NativeSubscriptionReviewSections.swift`)

### VeyrandiUI: Money formatting

- plotted converts Money to a Double for chart geometry only. The shown amounts come from the formatter. (`Sources/VeyrandiUI/SubscriptionCosts/NativeSubscriptionTypeSection.swift`)

### VeyrandiUI: Subscription charts

- RefreshKey lists every input of refresh. The plan arrives after the book, so the generation alone would leave an old plan. (`Sources/VeyrandiUI/SubscriptionCosts/NativeSubscriptionTypeSection.swift`)

### VeyrandiUI: Subscription review

- One ForEach draws the beads of both threads behind the content of the card. A bead keeps its identity when an answer changes its thread, so a changed answer or an interruption moves the same bead back. (`Sources/VeyrandiUI/Subscriptions/Review/NativeSubscriptionBeads.swift`)
- The page does not reload for a new book while it saves an answer. The save changes the book before it returns, and that reload would replace the model with no animation. (`Sources/VeyrandiUI/Subscriptions/Review/NativeSubscriptionReviewPage.swift`)
- The content of a row is pinned to the top edge of its cell. A list applies a new row height at once and centers the content in the old cell for the first pass, so without the pin the full card jumped by half of the height difference at each answer. (`Sources/VeyrandiUI/Subscriptions/Review/NativeSubscriptionReviewMotion.swift`)
- Only the beads of the answered subscription get the stagger. The other beads follow the thread with the animation of the answer. A stagger that depends on the thread alone moved the beads up first, because the frame of the thread arrives one pass later. (`Sources/VeyrandiUI/Subscriptions/Review/NativeSubscriptionBeads.swift`)
- The space of a thread does not animate its frame, and no geometry group contains it. An animated frame gives a new anchor at each frame, and each new anchor starts the delayed movement of a bead again: the beads waited for 0.4 seconds, then went below the card. The header and the rows of Could save each have their own geometry group, so a new row does not cross a row that moves. (`Sources/VeyrandiUI/Subscriptions/Review/NativeSubscriptionReviewCard.swift`)
- The lanes of the next 60 days open their pages with buttons, not with `NavigationLink`. All the lanes are in one list row, and a tap that a link takes in a list row starts each link of that row: with three lanes, one tap opened three pages. (`Sources/VeyrandiUI/Subscriptions/Review/NativeSubscriptionTimeline.swift`)

### VeyrandiUI: Subscription discovery

- Discovery reads the whole ledger. It runs once for each accepted book and dismissal, not on each draw. (`Sources/VeyrandiUI/Subscriptions/NativeSubscriptionFoundReview.swift`)

### VeyrandiUI: Subscriptions

- A quick save uses the same reviewed command as the form, with one plan for each command. The caller gives the instant of the day of the book, so the example book saves on its fixed day. (`Sources/VeyrandiUI/Subscriptions/NativeSubscriptionQuickSave.swift`)

### VeyrandiUI: SwiftUI buttons

- A borderless button keeps its own tap target. A tap then does not also flip the toggle of the row. (`Sources/VeyrandiUI/Subscriptions/NativeSubscriptionFoundReview.swift`)
