## Why

The actual retained investment quote review renders necessary Original/Proposed prices, currency, date, source, selection and section headers below the regular-text contrast floor.

## What Changes

- Apply native semantic primary foreground to the read-only quote facts and their necessary section headers.
- Keep the exact original and proposed quote, selection, source, date, captured basis and retained operation unchanged.
- Add exact glyph contrast checks at both direct correction and real failed-save/relaunch retained review boundaries.

## Capabilities

### New Capabilities
None.

### Modified Capabilities
- `typography`: Readable native investment quote comparison facts.

## Impact
One existing pending A5 quote-review file, one test helper and narrow existing quote-test calls. Requires the separately accepted A5 exact quote-context implementation; it is not yet on this change's main baseline. No clock, Session, financial arithmetic, App, catalog, graph or schema change.
