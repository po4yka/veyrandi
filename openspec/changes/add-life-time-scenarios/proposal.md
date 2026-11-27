## Why

The owner asked for two more methods that give the work time of a cost a context: the delay of financial independence and the remaining healthy years. This is stage 5 of five. It depends on `add-life-time-display` (the earning basis and the purchase check line) and on `add-life-time-estimate` (healthy years use the estimate).

## What Changes

- Add the delay of financial independence for a cost, with each assumption shown.
- Add remaining healthy years where an approved source exists.

## Capabilities

### New Capabilities

- `life-time-scenarios`: the financial independence delay, its unavailable result, and healthy years.

### Modified Capabilities

None.

## Impact

- **Dependencies on other changes:** `add-life-time-display` and `add-life-time-estimate`.
- **Code:** a pure calculation area in `Sources/VeyrandiCore/Domain`; inputs and results in `Sources/VeyrandiUI/Preferences/NativePersonalFactsHub.swift`; one more line in the purchase check.
- **Data:** healthy years need an approved source. Eurostat `hlth_hlye` is the candidate; the source and the method are open.
- **Dependencies:** none added.
