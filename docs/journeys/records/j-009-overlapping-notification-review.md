# J-009 — Overlapping notification review

Status: Planned.

## Goal and linked features

Distinguish duplicate messages from two separate purchases and from a planned bill. Uses F-020, F-022, F-004, F-037, F-068, and F-089.

## Preconditions

An eligible notification source and destination are configured. Synthetic evidence contains two messages about one 20.00 payment and a separate second 20.00 purchase. A matching recurring occurrence is pending.

## Main path

1. Capture the messages into review with their source, received time, and available payment fields.
2. Open a proposed duplicate pair and compare merchant, amount, event time, and source reference.
3. Link the two messages that describe one payment. Keep the separate purchase after reviewing its distinct evidence.
4. Compare the first payment with the pending recurring occurrence and accept its link.
5. Inspect the ledger, recurring history, and capture status.

## Result

Two actual 20.00 purchases contribute 40.00. Duplicate notification evidence and the linked recurring plan do not create extra charges. Source evidence remains traceable.

## Recovery and alternatives

A truncated message, missing identifier, or unknown template requires correction or manual entry. An uncertain match stays in review. Cancelled review creates no additional payment.

## Decisions

Choose notification eligibility, retention, and match signals. Equal amounts alone are insufficient proof of duplication.
