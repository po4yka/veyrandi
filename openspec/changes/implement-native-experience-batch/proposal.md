## Why
The native app has no currency converter, no travel currency, no calendar day view, no edit-conflict choice, no "Waiting to sync" marker, no What's new sheet, no month review story, no shared trip balance, and no shader effects. The mockup contracts describe all of them.

## What Changes
- A currency converter (Settings > Currency and rates, and the trip page): direct, inverse, and cross rates from the saved manual rates, rate age, a "No rate" state, and a rate entered for one calculation.
- A travel currency on a trip. New records of the trip default to an account in that currency.
- A shared trip balance: people, who paid each linked record, equal shares with remainder cents, the fewest transfers, and Settle up that records the payments and writes no transaction.
- An edit-conflict choice in the record editor ("Keep mine" or "Keep the other change") when another change to the record was saved first.
- A "Waiting to sync" row marker, driven by state that only a sync transport changes.
- A calendar day view from Transactions, a What's new sheet after an update, and a month review story from the Reports list.
- Four shader effects (frost reveal, ink bleed, scrub lens, scan sweep) with Reduce Motion handling.

## Capabilities
### Modified Capabilities
- `currency-rate-sources`: native converter and travel currency.
- `ledger-models`: shared trip balance, edit conflicts, sync marker.
- `app-shell`: calendar day view, What's new, month review story.
- `motion-system`: shader effects.

## Impact
VeyrandiApplication (converter, trip sharing and balance, story and release notes), VeyrandiPersistence (the Overview trip format gets travel currency, people, payers, and settlements; no migration, by the pre-release rule), VeyrandiUI (sheets, sections, routes, shader modifiers), App (What's new hook), String Catalog. No dependency and no entitlement.
