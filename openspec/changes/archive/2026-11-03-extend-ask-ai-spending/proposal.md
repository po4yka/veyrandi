# Proposal

## Why

The first spending explanation covered only this month, only accounts in one
currency, and showed record counts without the records. Its model path was not
run against a real model.

## What Changes

- Period: This month (default), Last 7 days, Last 30 days, or From a chosen
  day through the cutoff. A day-based period compares with the same number of
  days just before it.
- Currencies: accounts in several currencies convert to the reporting currency
  of Settings at the saved exchange rates. The reviewed request keeps those
  rates, so a reopen and the freshness check use the same values. A missing
  rate marks the totals as approximate.
- Records: each category row opens a list of its records, and each record opens
  the record page.
- Live checks: an opt-in on-device test runs the Apple model when it is ready,
  and an opt-in cloud test runs a provider with a key from an environment
  variable that the person sets. Normal test runs skip both.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `ledger-models`: the spending explanation gains periods, conversion, and
  record links.

## Impact

Changes the stored format of Ask AI history directly (no migration). No new
dependency.
