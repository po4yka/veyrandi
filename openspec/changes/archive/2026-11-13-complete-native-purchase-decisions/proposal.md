## Why
`implement-native-purchase-decisions` left gaps: no purchase check or pay-in-parts preview, no Move to goal, a manual refund mark instead of a refund record, Wallet drafts that went to whichever book was open, reminders that were only planned, no envelope line for a Wallet draft, and a purchase store outside export and restore.

## What Changes
- A read-only purchase check (F-260) with envelope after, daily allowance after, work hours from a pay basis, similar purchases in 90 days, yearly cost for a repeat, goal delay as not available, and Buy now, Wait, and Skip with equal weight.
- Pay in parts (F-269): stated fees and interest, monthly payments with the remainder in the last one, total paid, and extra cost.
- Move to goal (F-262) through the existing goal funding review, with not-spent and moved totals apart.
- Record a refund (F-263) as its own refund record, which marks the review refunded.
- Wallet drafts tagged with the book that was open last; other books keep theirs in the inbox. The intent reply shows the amount only when system surfaces may show names and amounts. Wallet drafts show the envelope left if confirmed (F-268).
- System notifications for review days and return windows, with generic text.
- The purchase store in data export and restore, with remapped identities.

## Capabilities
### Modified Capabilities
- `planning-models`: the rest of native purchase decisions.

## Impact
VeyrandiApplication, VeyrandiPersistence (archive inputs and restore install), VeyrandiIntegrations (a notification center), VeyrandiUI, App wiring, String Catalogs. No dependency and no entitlement.
