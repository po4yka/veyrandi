## Why
`define-subscription-tracking` set the rules for decision points, the charge check, the usage review, the subscription type, overlaps, and payment exposure, and left the native implementation open. The native app also had no service picker, no use of subscription discovery, no reactivation of an ended subscription, no per-subscription reminder, and no merchant website.

## What Changes
- Core: a stored subscription profile (type, paying account, website, usage answer, reminder) and an optional account expiry; engines for decision points, the charge check, the usage review, overlaps, and payment exposure.
- Application: service templates, adoption of discovered charges as subscriptions, profile edits, reactivation with the same identity, cost by type, the next 12 months against the recorded last 12, and the reminder schedule.
- UI: Add subscription opens a service picker with Found in your records; a Review subscriptions page; Details on the subscription page with the website link and the usage question; Reactivate for an ended subscription; cost by type and against the last 12 months on the costs page; an account expiry field.

## Capabilities
### Modified Capabilities
- `planning-models`: native subscription setup, reactivation, reminders, and website.

## Impact
VeyrandiCore (Subscription, Account, new engines), VeyrandiPersistence (archive fields, changed directly before release), VeyrandiApplication, VeyrandiUI, String Catalog. No dependency, no entitlement. Opening a website hands the address to the system; the app sends nothing to the merchant.
