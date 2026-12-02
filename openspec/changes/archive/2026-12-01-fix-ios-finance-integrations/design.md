## Context

The system entry points reuse local books and cached data. The app must verify which book, date, and request each result belongs to.

## Decisions

Check export rights near delivery. Use the full book identity for filenames and the capture scope for Wallet comparisons. Apply one cutoff to the trip balance. Store the Shortcut request receipt with the draft. Use the bank message parser before acceptance. Reconcile reminders against pending requests and preserve retry on failure. Run time zone reconciliation independently of mounting the ledger. Use the snapshot period to qualify an empty due-date answer.

## Verification

Exercise book boundaries, retries, a partial schedule failure, a delayed status read and date boundaries with synthetic local data. Compile both the app and its extensions on iOS.
