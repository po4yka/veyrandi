# F-008 — Currency converter and travel defaults

Status: Planned.

## Purpose

Check conversion before spending and reduce currency selection during travel. Identify estimates separately from an issuer's final charge or a saved transaction.

## Scope

- Convert an entered amount between selected currencies without adding a ledger record.
- Show original and estimated converted values together with rate freshness.
- Choose a temporary travel currency while retaining the home display currency.
- Reuse the chosen currency in eligible entry drafts and active-trip views.
- Allow an explicit rate for a calculation when an automatic rate is unavailable.

## Acceptance

- Changing either currency recalculates the estimate and clearly identifies the source rate.
- Using the converter leaves account balances and transaction counts unchanged.
- Offline use shows the cached rate date or an unavailable state instead of claiming a current rate.

## Dependencies and decisions

Depends on currencies, entry defaults, and travel planning. Decide whether travel defaults affect all new entries or only the active trip. Estimates must identify fees and issuer-rate differences as excluded.
