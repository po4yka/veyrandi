# J-144 — Run a scheduled or contextual finance review

Status: Planned.

## Goal and linked features

Run a scheduled or contextual finance review. Features: F-234, F-221, F-039, F-066, F-224, F-230.

## Preconditions

The user selects an eligible time, app, location, NFC, or keyboard trigger and a bounded review action.

## Main path

1. Configure the trigger and explicit book, period, output, and lock-safe policy.
2. Test the review action independently with synthetic data.
3. When invoked, query current scoped totals or due candidates without creating an inferred payment.
4. Inspect observed completion, delayed/blocked state, and an in-app manual equivalent.

## Result

Context starts a review or prompt, not proof of spending, delivery, or income.

## Recovery and alternatives

Denied permission, missing protected data, repeated invocation, missed execution, or timezone changes require explicit status and recovery. AI or external report delivery needs separate consent.

## Decisions

Use explicit captured date/zone basis, stable policy/period replay identity, generic notifications and best-effort scheduling under [product decisions](../../product-decisions.md). Supported triggers and actual delivery need runtime evidence.
