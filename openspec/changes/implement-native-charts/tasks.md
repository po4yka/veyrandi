# Tasks

## 1. Shared chart kit

- [x] 1.1 Implement `NativeChartGeometry` (axis step, axis domain, runs) with its geometry tests green. The tests and the helpers were written in one step; no red run was observed, and the elapsed share helper was removed again in the integration pass because nothing consumes it until the even-pace basis exists.
- [x] 1.2 Add `NativeChartStyle`, `NativeShareTrack`, `NativePlannedStripes`, `NativeChartReadout`, and `NativeTrendLineChart`; verify the iOS typecheck and the Simulator build.

## 2. Budget pace chart and budget bars

- [x] 2.1 Observe the per-day budget spending and pace projection tests red (two days, over the limit, past period, incomplete inputs); implement the Core helper and the projection; observe green.
- [x] 2.2 Add the pace chart with its readout and hidden mode to the budget detail; add the budget bar to the budget rows; add previews. The even-pace line, tick, and Ahead status stay out (no domain basis); cash-assignment rows show the name only (owner question).

## 3. Net worth history, balance bar, and tile corrections

- [x] 3.1 Observe the range rule and history row tests red (seven points, two points, missing month); implement the projection; observe green.
- [x] 3.2 Add the history chart with range control, selection, snapshot list, and the balance bar to the Net worth detail; correct the Liabilities and Net worth tiles; add previews.

## 4. Account balance history and small bars

- [x] 4.1 Observe the balance history projection tests red (one month, opened today, lowest day); implement; observe green.
- [x] 4.2 Add the history section to the account detail (window at least 1100 pt wide), the hours bar to the insight, and the share tracks to the asset rows; add previews. The Transactions day bar is out of scope: the native list has no day headers.

## 5. Subscription plan and price history

- [x] 5.1 Observe the plan projection tests red (equal months, yearly renewal, shares, other currency, fewer than three subscriptions, price steps); implement; observe green.
- [x] 5.2 Add the Subscription costs page with the radial plan, readout, selection, and rows; add the price history to the subscription detail; link the page from Planning and the Overview Subscriptions block; add previews.

## 6. Subscription cost views

- [x] 6.1 Observe the calendar flags, stream spans and price changes, share of the month, and what-if tests red; implement; observe green.
- [x] 6.2 Add the renewal calendar, charge stream, share of the month, the month or 12 months switch, and the what-if to the page; add previews.
- [ ] 6.3 Comparison with the last 12 months: deferred. The ledger persists no subscription actual links, so the recorded series has no data source; the requirement stays in the spec for the follow-up that adds the persisted link collection.

## 7. Integration and validation

- [x] 7.1 Merge the strings in both languages, the component crosswalk rows, and the dated handoff section; run `./tools/lint.sh`, `swift test`, and `./tools/check.sh`.
- [ ] 7.2 Run `./tools/build.sh` and the relevant Simulator lanes on the dedicated device; inspect the new charts in light, dark, hidden, Russian, and one accessibility size; record the results and the unrun checks in `evidence.md`. The build, the lanes, and the light, English, and hidden renders are done; dark, Russian, and accessibility-size renders are not inspected (evidence.md, checks that did not run).
- [x] 7.3 Validate the change strictly, commit the intended files, push the branch, and open the pull request. Done: PR 16 merged into main as de5f1c77 (see evidence.md).
