# Proposal

## Why

Investment detail shows a provider quote identifier verbatim while amounts are hidden. Valid provider identifiers can contain financial amounts or direction words, unlike the already masked price comparison.

## What Changes

- Extract one pure public provider-origin label projection, initially preserving existing Detail behavior for an actual runtime red.
- After that red, show the existing localized Provider price label when hidden; preserve exact original provider text when revealed.
- Use only the Detail consumer. Keep price comparison, control tint, data, authority, quote clocks and financial calculations unchanged.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `capital-life-models`: Hidden provider quote labels do not reveal freeform financial text.

## Impact

NativeInvestmentDetail, one new pure UI label file and one Shell test file. Existing Manual price and Provider price EN/RU keys suffice. No catalog, dependency, graph, App or device changes.
