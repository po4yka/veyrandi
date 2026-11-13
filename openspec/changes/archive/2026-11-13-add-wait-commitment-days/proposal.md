## Why
The calculation rules say that "Wait 14 days at or above 200.00" gives a 240.00 item 14 days, but a wait commitment holds no days. A rule can only ask for one day when no tier applies, so the check, the form, and the store cannot express the rule.

## What Changes
- A wait commitment has days from 1 to 365. The form sets them, the list row and the check show them, and the store keeps them. The stored format changes directly, with no migration.
- The wait is the larger of the tier and the days of each active rule that the price meets.
- A rule is evaluated when its days are more than the tier, and it names a missing rate when it can still change the wait.
- A shorter wait is less strict and waits 48 hours; a longer wait is stricter and applies at once.
- The check shows "Your rule: wait {n} days at or above {amount}" when a rule raises the wait.

## Capabilities
### Modified Capabilities
- `planning-models`: wait commitments with their own days.

## Impact
VeyrandiApplication, VeyrandiPersistence (purchase wire format), VeyrandiUI, String Catalogs, and the purchase decision documents. No dependency and no entitlement.
