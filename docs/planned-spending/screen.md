# Planned spending screen contract

Status: Planned. F-200 owns this screen. It is a full navigation destination,
reachable from primary navigation; its final tab or menu position is a later
layout decision.

## Overview

- **Views:** All, Purchases, Expenses. Preserve the selected book/space, filters,
  sort, and scroll position when returning from a detail.
- **Summary:** estimated cost or range, unresolved items, assigned funds,
  confirmed paid amount, and unpaid cash need. Label period, currency, included
  plans, and stale assumptions. Flexible-date plans stay visible outside a dated
  subtotal. Estimated cost must not look like an account balance.
- **List:** title, type, priority, date/window, estimate, funding progress,
  payment status, and next action. Search by name; filter by book, category,
  status, date, and priority. Sort by date, priority, cost, or funding need;
  unknown dates and prices have an explicit position.
- **Actions:** create a purchase or expense, open a plan, compare variants,
  adjust priority, pause/cancel, and inspect archives. Destructive or funding
  actions open their scoped review; row gestures have visible equivalents.

## Plan detail

1. **Intention:** type, name, purpose, quantity/characteristics or event details,
   notes, image/reference, priority, target window, and actual commitment facts.
2. **Estimate:** components, variants, range, quote date, included fees,
   unresolved fields, revisions, and currency/rate assumptions.
3. **Funding:** linked goal/category, shared assigned amount, shortage, desired
   contributions, and allocation evidence. Assignment does not move bank funds.
4. **Timeline:** quote expiry, review, booking, payment, delivery/event dates,
   reminders, and missed milestones. These are separate event types.
5. **Impact and choices:** current forecast, scenario comparison, known running
   costs, validated earnings equivalents, and optional AI explanation.
6. **Actuals and history:** payment/refund links, remaining commitments, variance,
   fulfillment, lifecycle revisions, and applicable warranty/return evidence.

Keep paid status separate from plan status and fulfillment. A booked trip can
be unpaid; a paid item can await delivery; a cancelled event can retain a bill.
There is no implicit purchase, payment, or supplier cancellation action.

## Recovery, privacy, and accessibility

An empty screen offers both creation paths. A filtered empty state offers reset.
An incomplete estimate keeps its known amount and unresolved components visible;
it cannot show a complete zero-cost or fully funded claim. Stale rates and quotes
identify affected calculations. Offline edits use existing local persistence
and sync controls; failed saves do not claim success or lose the prior plan.

Removing shared access clears inaccessible details, previews, and derived
summaries. Apply book roles to edits and reservations. Common export and deletion
flows identify selected plans and dependencies without silently removing actual
ledger records. Redact shared previews and lock-screen reminders; references,
images, and AI context follow existing consent and permission boundaries.

Use native navigation and controls. Support Dynamic Type, VoiceOver labels for
amount and status, text alternatives to progress, non-color priorities, keyboard
focus, and Reduce Motion. Amount hiding covers summaries, comparisons, and
notification previews. A reference image is optional and cannot be the only
label. UI/e2e/screenshot checks are required when this screen is implemented.
