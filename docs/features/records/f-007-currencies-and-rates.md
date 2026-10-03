# F-007 — Currencies and exchange rates

Status: Planned.

## Purpose

Preserve originals and conversion details for calculation checks.

## Scope

- Choose display, account, and transaction currencies.
- Store original and converted amounts with the accepted rate and its provenance.
- Offer automatic rate refresh and a manual rate override.
- Show rate freshness and supported fiat or crypto currency identifiers in entry and details.
- Preserve each supported currency's required decimal precision without treating a crypto asset as fiat money.
- Keep accepted rates separate from current valuation rates.

## Acceptance

- Opening a converted record shows its original amount at supported precision, converted amount, rate, and rate date.
- Refreshing rates does not rewrite historical transaction or transfer values.
- When a required rate is unavailable, confirmation requests a valid rate or reports that conversion cannot complete; it never silently uses one.

## Dependencies and decisions

Depends on precision rules and network consent. Decide rate provider, asset identifiers, coverage, refresh, offline handling, and rounding. Holdings and trades belong to F-041–F-042. Avoid unsupported currencies or arbitrary counts.
