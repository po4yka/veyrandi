# F-131 — Provider autopayment mandate lifecycle

Status: Planned.

## Purpose

Plan control of an external instruction that can pay repeatedly. Keep this instruction separate from a reminder or a local recurrence rule.

## Scope

- Describe fixed-date, bill-triggered, and threshold-triggered mandates where supported, with funding account, payee, amount limits, start/end, and next execution.
- Send create, edit, pause, resume, skip, or revoke requests through the authorized provider route. Show the confirmed mandate state and its effective time.
- Display provider execution history, insufficient funds, rejected limits, fees, retry state, and unknown outcomes. Reconcile actual charges once.

## Acceptance

- Pausing a local reminder leaves the external mandate active; a provider pause changes its state only after confirmation.
- A failed or retried execution does not imply a paid obligation; repeated callbacks do not duplicate the final charge.

## Dependencies and decisions

Depends on F-036–F-039, F-066, F-090–F-092, and F-130. Conditional future scope requires provider and mandate authority decisions. Decide retry ownership, race handling, revocation evidence, and visibility of outstanding obligations.
