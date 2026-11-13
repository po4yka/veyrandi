## Context

Widgets, the Live Activity, notifications, and intents run outside the main UI. The ledger stores use `completeUntilFirstUserAuthentication` protection and are owned by the host app (storage-and-sync.md). Hidden mode is in memory and the app-lock preference is in standard defaults, so an extension cannot derive them.

## Decisions

1. **One snapshot, one writer.** `SystemSurfaceSnapshot` (VeyrandiApplication) is calculated in the host app from the accepted ledger read, currency preferences, and Overview content. The app writes it atomically to `SystemSurfaces/snapshot.json` in `group.dev.po4yka.veyrandi` with `completeUntilFirstUserAuthentication` protection, then reloads widget timelines. Extensions only read it. No store is shared.
2. **Privacy order: app lock, hidden mode, Lock Screen permission.** With the app lock on, the snapshot state is `locked` and holds no content. With hidden mode on, the builder writes no amount and no financial mark (direction, over status, income markers, chart series). Names, dates, and counts remain. Lock Screen accessories and StandBy show generic output (days, counts, dates) unless the person chose "Names and amounts"; permitted content is marked `privacySensitive`.
3. **Main budget.** The first active expense-limit budget in plan order. Days left counts the days after today through the period end (6 on 24 September of a September period).
4. **No even pace.** The domain model defines no even-pace basis (NativeBudgetPace), so surfaces show no pace tick and no "Ahead of pace" status. Over keeps its symbol and words.
5. **Weekly columns.** The Cash flow widget sums recorded expense per week of the month, starting on the calendar first weekday, as the mockup labels "Weekly expense totals".
6. **Trip.** The open trip in progress today, else the next open trip by start date. The Live Activity exists only while a trip is in progress and Live Activities are enabled.
7. **Links.** `SystemSurfaceLink` encodes destinations as `veyrandi://open/<path>?space=&id=`. The host app parses untrusted URLs strictly, ignores a link for another space, and opens the destination behind the app lock cover.
8. **Notifications.** Upcoming-due reminders are opt-in and separate from daily logging. Each item due tomorrow gets one non-repeating request at 09:00 local time on the day before. Text is generic unless "Show amounts in notifications" is on; hidden mode removes the amount before the request is scheduled. Requests are rescheduled with each snapshot.
9. **Intents.** App Intents run in the app process, read the same snapshot, require authentication, and never write. A locked or hidden snapshot gives the locked or hidden result.
10. **Configuration.** The first release has one space by default (DESIGN.md section 3), so widgets use static configuration for the current space and period.

## Risks

- App Group entitlements need ad hoc or real signing. Unsigned compilation lanes have no container; surfaces then show the unavailable state.
- WidgetKit rendering, Lock Screen redaction, StandBy, Dynamic Island, Siri, and notification delivery need device or Simulator observation that package tests cannot give.
