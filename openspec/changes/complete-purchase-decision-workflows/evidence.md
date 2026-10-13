# Evidence

Scope: executable root HTML only. Native UI, durable stores, intents, Wallet, notifications and external services were not implemented or exercised.

## Observed regression slices

Command: `mise exec -- python3 -m unittest discover -s tools/tests -p 'test_purchase_decision_workflows.py'`.

- Check red: missing Add route; green: equal actions, missing basis and no writes after dismissal.
- Wait red: missing reflection fields; green: 240.00 starts 22 Oct 19:30 and ends 29 Oct 19:30 in Europe/Berlin, failed save/retry and early skip.
- Financing red: missing interest/frequency fields and principal settlement route; green: explicit zero, 33.33/33.33/33.34 remainder, editable monthly/weekly/custom dates, four 156.00 payments on 624.00 total, and principal payment without another expense.
- Review red: missing actual review route; green: return-date validation, day-14 eligibility, reminder date, refund route and deleted-answer exclusion.
- Rules/challenges red: missing creation routes; green: delayed loosening, cancel, immediate strict cap, Over/Unknown/On track, source records and draft review.
- System red: missing snippet route; green: confirmation cancel, repeated/declined/timeout events, no unconfirmed cash effect and one confirmed Expense.
- Outcomes red: missing new-actual match card and goal origin link; green: candidate range/date/currency checks, explicit link with -12.00 variance, one actual and one link, separate skip estimate and confirmed goal amount.
- Fresh Analytics red: missing review route; green: review and patterns in empty/fresh books as well as the demo root.
- Additional boundaries: entered pay source and annual 119.88, hidden/read-only, stale review refresh, five-answer minimum and source record links.

Final focused run: 17 tests passed (`.local-output/purchase-scope-green.log`), also covered by the full repository run. Root-menu suite: 7 passed. Plan workflows: 21 passed. Integration repairs: 13 passed (`P1HygieneTests`, purchase-only chooser, plan menu and denied notification states). Strict OpenSpec: passed. `git diff --check`: passed. Production/native TDD is not applicable because no Swift production behavior changed; HTML regressions used the real artifact script and dispatched controls.

## Browser evidence

Served from owned loopback port 8766. Inspected EN/light normal text and RU/dark xxL at the 400-point Split View profile, long item name, unavailable basis rows, reflection ratings, six family list routes and hidden amounts. No horizontal overflow or undefined/NaN in the check. The three choices have equal 120×44 regions in normal text; in larger RU they stack at 336×44. Ratings have 44-point height. Fixed unequal wrapped choice widths and hyphenated header words. Hidden check disclosed no purchase amounts. Screenshots and browser snapshots are in `.local-output/purchase-browser/`.

Taste A–C: source and rendered review found the two layout issues above; corrected. Existing fixture debt name is source text, not translated input. Selected screens preserve current tokens, labels, sheet chrome and ordinary grouped rows. No new artwork or motion was introduced. Mobbin previews were inspected; local references are in `.local-output/purchase-design-research.md`. 60fps research was unavailable.

The first full check found purchase integration issues plus headless Chrome timeouts and skill-lock changes from concurrent color work. Purchase issues passed their repairs. Final `build-gate -- mise exec -- ./tools/check.sh` passed: 2060 Python tests in 129 batches, zero failed workers/import errors, 2150 Swift package tests, and 93.13% coverage over a 93.08% floor. Log: `.local-output/purchase-repository-final.log`. Native VoiceOver, platform callbacks, focus under the native keyboard, notification delivery, persistence/relaunch and financial engine integration remain unrun.
