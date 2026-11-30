# Proposal

## Why

The HTML mockups in `docs/design/mockups/` draw every chart that DESIGN.md section 5 decides, but the native app has only the Overview charts (Over time, Flow, the share strip, and the six tiles). The Planning budget pace chart and budget bars, the Capital net worth history and balance bar, the account balance history, the subscription 12-month plan, the subscription price history, the subscription cost views, and the small bars (insight hours, Transactions day totals, share tracks) have no native view. Two existing tile charts also deviate from the trend-line and zero-line rules. The owner asked for the native implementation of all mockup charts with their interactions, correct UI and UX, and motion.

## What Changes

- Add a shared native chart kit: chart geometry (axis steps, line runs, elapsed share), the shared style constants, a share track, the planned stripes pattern, the Health-style chart readout, and a reusable trend-line chart that follows the DESIGN.md trend-line rule.
- Add the budget pace chart (cumulative daily spending step line, limit rule, today marker, readout) to the budget detail and a budget bar to every budget row.
- Add the net worth history line chart with a range control, snapshot selection, and the snapshot list to the Net worth detail; add the Capital balance bar; correct the Liabilities tile line and the Net worth tile columns.
- Add the account balance history line with its Opening, Lowest, and Latest rows to the account detail.
- Add the subscription 12-month radial plan page (By month and By subscription, readout, selection, list equivalent), the subscription price history step line, and the cost views: renewal calendar, charge stream, comparison with the last 12 months, share of the month, a month or 12 months switch, and what-if.
- Add the insight hours bar, the Transactions day-total bar, and the share-of-assets tracks.
- Add English and Russian strings, previews, Swift Testing projection tests, and component crosswalk rows.
- Record the owner questions that block two parts: the even-pace basis (DESIGN.md section 5 requires a domain definition before the even-pace line and tick exist) and the subscription type (the months-by-type view needs a stored type that the native Subscription record does not have). Both parts stay out of this change.

## Capabilities

### New Capabilities

- `native-charts`: the native presentation contract of the chart forms of DESIGN.md section 5 outside the Overview Cash flow block: color roles, hidden amounts, trend lines, the budget pace chart and bars, the net worth history, the balance bar, the account balance history, the subscription plan and cost views, the small bars, accessibility equivalents, and motion.

### Modified Capabilities

None. The Overview tile corrections implement rules that `service-models` (Native Overview period scope, Goal tile mark of the native Overview) and DESIGN.md already state; no requirement text changes.

## Impact

- `Sources/VeyrandiUI/Charts/` (new), `Sources/VeyrandiUI/Planning/`, `Sources/VeyrandiUI/Overview/`, `Sources/VeyrandiUI/Finance/`, `Sources/VeyrandiUI/OverviewContent/`, `Sources/VeyrandiUI/Destinations/`.
- `Sources/VeyrandiApplication/Planning/` and `Sources/VeyrandiApplication/Overview/` projections; possibly one public helper in `Sources/VeyrandiCore/Domain/Planning/` for the per-day budget spending series.
- `Sources/VeyrandiUI/Resources/Localizable.xcstrings`, `.agents/skills/ios-mockup-implementation/references/component-crosswalk.md`, `docs/design/mockups/root-screens.handoff.md` (a dated native section).
- No persistence, network, permission, entitlement, or production dependency change. No schema change. Widgets stay out of scope: `project.yml` has no widget extension target.
