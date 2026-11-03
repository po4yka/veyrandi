## Why
The purchase-decision features (F-261 to F-266, F-268) and their executable mockup contracts exist, but the native app has no waiting list, no purchase review, no patterns, no commitments or challenges, and no Wallet capture.

## What Changes
- A per-book purchase decision store with waits, review answers and return windows, commitments, challenges, Wallet drafts, and review settings.
- Rules: wait tiers and local end times, buy candidates and variance, not-spent estimates, review eligibility and timing, return reminders, patterns with a five-answer minimum, small purchases, commitment changes with the 48-hour delay, cap status, and challenge status and day states.
- A Shortcuts action "Record a Wallet payment" that saves a deduplicated draft; the app moves it into the open book for review.
- A Purchase decisions page from Planning: Wallet payments to review, the waiting list, Was it worth it?, commitments, challenges, and spending patterns.

## Capabilities
### Modified Capabilities
- `planning-models`: native purchase decisions.

## Impact
VeyrandiApplication (models and rules), VeyrandiPersistence (a new per-book SwiftData store), VeyrandiUI (page, sections, forms), App (store wiring, inbox, App Intent), String Catalogs. No dependency and no entitlement. A confirmed Wallet payment is an ordinary expense through the existing entry path.
