## Why

The original Goal, near-complete Overview and light Goal contrast UI regressions query accessibility labels using visible currency-symbol strings. Goal money intentionally has a full-currency-name spoken label. The current public all run failed at this fixture boundary; retained financial values are not yet proved by those executions.

## What Changes

- Correct only the Goal, near-complete Overview and light Goal contrast fixtures to require complete exact spoken amounts and currency on unique native row owners.
- Retain target 300 to 400, funded 0 or 100, needed 200, unassigned 400, cash 500, Save, correction, and relaunch assertions.
- Retain Overview target 5000 and funded 3000, correction to target 3001, needed 1, and the original open-ring/viewport checks.
- Preserve the light Goal contrast route: exact target 300 and funded 0, actual light canvas, original caption, retained captures and the full unhandled system contrast audit.
- Reject partial numeric matches, currency-symbol prefixes, leading or trailing signs/punctuation, wrong currencies, and duplicate owners with the same strict whole-positive token boundaries as the existing Planning Goal fixture.

## Capabilities

No capability change. `skip_specs: true` applies because production money, persistence, formatting, and VoiceOver contracts are unchanged.

## Impact

Only `UITests/NativeGoalFundingTests.swift`, `UITests/NativeGoalTests.swift` `UITests/NativeOverviewRecoveryTests.swift`, and only the Goal fixture in `UITests/NativePlanningContrastTests.swift`. No production changes, test-cap changes, dependency, skip, or assertion waiver.
