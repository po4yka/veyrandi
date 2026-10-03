# F-149 — Fact privacy and user controls

Status: Planned.

## Purpose

Let the user enjoy personal comparisons while controlling sensitive inputs, notifications, and disclosure.

## Scope

- Keep profile and ledger calculations local by default. Fetch public statistics without sending salary, wealth, transactions, or identifiers.
- Make location, household details, optional cohorts, fact topics, and lower-rank wording explicit user choices. Provide manual region selection.
- Respect book authority, hidden amounts, lock state, and notification privacy. Private books cannot enter a shared-space fact without authority.
- Offer share preview, field omission, generated-card deletion, and recalculation or removal after consent withdrawal or source-data deletion.

## Acceptance

- A declined location permission or disabled ranking topic leaves manual region selection and other eligible facts usable.
- Public-statistics requests contain no financial profile. A locked notification or share preview cannot expose hidden salary, wealth, or an unauthorized book.

## Dependencies and decisions

Depends on F-069–F-077, F-089, and F-148. Decide local cache scope, derived-value retention, notification wording, share revocation limits, and optional remote processing. Treat a percentile as sensitive even when exact money is omitted. Sharing a file can create copies outside later deletion control.
