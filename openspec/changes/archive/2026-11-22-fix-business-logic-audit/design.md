# Design

## Context

The affected paths share the accepted ledger but differ in how they identify records, apply cutoffs, and select effective terms.

## Decisions

- Keep bank row identity in the ledger across import generations. Recognize explicit Undo from the accepted command and validate that restoration cannot make two copies effective.
- Keep account candidates grouped by normalized source name. Resolve an ambiguous group only by an explicit choice of target, creation, or skip.
- Read settlement and challenge progress through their cutoff. Keep planned payments effective by occurrence and keep future settlements visible in the forecast once.
- Derive due months from retained snapshots. Use the effective asset for target validation. Recheck income links and use explicit subscription charge links.
- Use the current unreleased store format for new fields. Check each behavior through its command or calculation and then run the full host suite.
