# Fix root mockup design P2 defects

## Why

The audit found six defects in the root-screen design: an incorrect snapshot date,
incomplete chart equivalents, fixed-size layouts, partial Russian text, repeated
root composition, and missing difficult-data review states.

## What Changes

- Show exact snapshot dates, covered ranges, and snapshot values.
- Provide complete category values and source-record routes for charts.
- Use actual container widths, wrapping labels, and growing controls.
- Localize application copy, dates, amounts, and accessible labels in Russian.
- Put search and filters first in Transactions and a supported comparison in Analytics.
- Add isolated review scenarios for empty, negative, missing-rate, incomplete,
  private, and long-name states.
- Keep each audit finding in a separate commit on main.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. This review artifact applies DESIGN.md. It changes no native product or
workflow contract. skip_specs applies.

## Impact

The HTML mockup, its handoff, regression tests, and this change only. No new
production dependency, native behavior, data migration, or provider. Keep the
normal ledger unchanged. Browser rendering and native acceptance remain unrun.
