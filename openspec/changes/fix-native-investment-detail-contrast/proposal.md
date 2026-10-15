## Why

The actual light investment detail renders necessary regular values and context at 3.4389:1. Position quantity, ownership, full cost basis, market value, unit, currency and position date are below the required 4.5:1 floor.

## What Changes

- Set native semantic primary foreground on read-only investment values, context and necessary explanatory captions.
- Preserve exact quantity, ownership, capital-basis and money formatters, hidden projection, controls and layout.
- Add exact value-leaf pixel gates to the existing real holding and quote journey.

## Capabilities

### New Capabilities
None.

### Modified Capabilities
- `typography`: Readable native investment detail facts.

## Impact
One existing native detail file, narrow existing native test edits and one new test helper. No financial arithmetic, App, catalog, schema or dependency changes. Root owns graph registration and native execution.
