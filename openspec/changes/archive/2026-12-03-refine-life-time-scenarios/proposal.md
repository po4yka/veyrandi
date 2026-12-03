## Why

After stage 5 (`add-life-time-scenarios`) the owner answered the open design questions of its review on 2026-12-03. The purchase check line was about four lines long, the target showed fraction digits that the rounded value does not have, the hidden Financial independence page gave no action, and the healthy-years share sat inside the value of the Time row.

## What Changes

- The purchase check line shows the delay with the withdrawal rate and the real return only; the amounts stay on the Financial independence page.
- The target shows no fraction digits.
- The hidden Financial independence page offers Show amounts.
- In the purchase check, the shares of remaining life time and of remaining healthy years are rows of their own under Time.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `life-time-scenarios`: the Financial independence delay requirement states what the page and the purchase check line show, and how to show hidden amounts.

## Impact

- **Code:** `Sources/VeyrandiUI/Purchases/NativeIndependencePage.swift`, `Sources/VeyrandiUI/Purchases/NativePurchaseCheckLines.swift`, the String Catalog.
- **Tests:** `UITests/NativeLifeTimeScenarioTests.swift`.
- **Dependencies:** none added.
