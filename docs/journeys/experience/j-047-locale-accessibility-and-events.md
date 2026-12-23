# J-047 — Locale and accessibility through entry and reminders

Status: Planned.

## Goal and linked features

Keep one event's financial meaning clear after presentation, calendar, and accessibility changes. Linked features: [F-060](../../features/experience/f-060-subscription-records.md), [F-064](../../features/experience/f-064-service-cost-views.md), [F-065](../../features/experience/f-065-upcoming-events.md), [F-066](../../features/experience/f-066-reminder-controls.md), [F-082](../../features/experience/f-082-accessible-adaptive-ui.md), [F-083](../../features/experience/f-083-locale-calendar-currency.md), [F-084](../../features/experience/f-084-home-lock-widgets.md).

## Preconditions

A synthetic service uses an explicit currency code and a future charging date. The user has large text enabled and can navigate with VoiceOver.

## Main path

1. Enter the service amount and charging date. Confirm spoken labels identify the currency and the meaning of the date.
2. Open the month calendar and cost view. Inspect the same event as an accessible list item and distinguish due cost from normalized cost.
3. Change language, week start, and device timezone. Review any schedule explanation before accepting a change to reminder behavior.
4. Reopen Upcoming, the reminder settings, and the widget. Compare their date, space, and currency labels with the service detail.

## Result

Stored amounts and original dates remain unchanged by display preferences. The same event remains reachable with large text and VoiceOver, and differing timezones have a visible explanation.

## Recovery and alternatives

An ambiguous currency symbol receives a code. Clipped layouts retain accessible actions. Unsupported language or widget capabilities use a declared fallback without changing the underlying schedule.

## Selected defaults and activation gates

F-083 lists the first release languages. Markets are EU/US/Russia/Georgia. Locale and currency are independent; parse locale-aware decimal input with visible fiat codes. Capture device timezone at entry and preserve stored date meanings after changes. Week start is configurable; future languages/RTL require their own coverage.

Follow [F-083](../../features/experience/f-083-locale-calendar-currency.md) and the
[product baseline](../../product-decisions.md). Synthetic steps are acceptance
inputs; conditional provider/security routes need observed evidence.
