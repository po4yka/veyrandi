# F-007 — Currencies and exchange rates

Status: In the app.

## Purpose

Preserve originals and conversion details for calculation checks.

## Scope

- Choose display, account, and transaction currencies.
- Store original and converted amounts with the accepted rate and its provenance.
- Offer automatic rate refresh and a manual rate override.
- Show rate freshness and supported fiat currency identifiers in entry and details.
- Preserve each supported currency's required decimal precision with asset quantity precision kept separate for later investment support.
- Keep accepted rates separate from current valuation rates.

## Acceptance

- Opening a converted record shows its original amount at supported precision, converted amount, rate, and rate date.
- Refreshing rates does not rewrite historical transaction or transfer values.
- When a required rate is unavailable, confirmation requests a valid rate or reports that conversion cannot complete; it never silently uses one.

## Dependencies and decisions

Initial money is fiat; later asset units use separate precision and identifiers. One app reporting currency applies across spaces. Use checked exact decimal and half-even conversion; retain accepted FX basis. Provider coverage, freshness policy and live availability need a verified direct route. Manual rates and offline incomplete states remain supported. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
