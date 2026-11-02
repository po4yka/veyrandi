# Evidence

Scope: executable capital and life-tool HTML workflows. Synthetic in-memory data, fixed 24 September 2026 cutoff, EUR reporting and date-only UTC basis. Native UI, durable storage, system permissions and provider execution are excluded.

The public test boundary is the actual list/editor/review/record command. Each slice records expected red and observed green below. Worked examples are independent specification inputs, not values copied from the implementation. Renders prove browser behavior only.

## Goals

- `PYTHONPATH=tools/tests python3 -m unittest test_capital_life_workflows.GoalJourneyTests`: observed red for the missing Life tools route; the first pooled command test passed after implementation.
- Extended linked-transfer/recurrence tests observed missing reverse/occurrence routes. Three tests passed after those commands: pooled 100 minus 30 leaves goal 70, cash 1000 and pool 930; linked 100 moves Pocket 1000 to 900 and Reserve 0 to 100; failure retains both balances, retry creates two principal rows once, reversal restores both. A 25 recurring suggestion posts no cash until accepted once; the next date is 24 October.
- Known zero parsing and dynamic action-field registration were repaired. A constant income predicate needed a direct contract edit rather than reassignment. These were implementation failures, not claimed behavior red results.

## Debt

- `PYTHONPATH=tools/tests python3 -m unittest test_capital_life_workflows.DebtJourneyTests`: missing debt route supplied red, then both initial settlement/terms tests passed. Principal 100 paid 70 then 40 leaves zero principal and credit 10; cash 1000 becomes 890 and principal spending is zero. Reversing 40 restores cash 930. Effective 36.5 percent for ten days then 73 percent for thirteen days gives interest 3.60; initial 23 days at 36.5 percent gave 2.30.
- Portfolio-priority regression observed red for the single-debt-only scenario. The scenario now preserves minima 20/10 and allocates extra 20: snowball gives high-rate/small debt 20/30, avalanche 40/10. Six combined goal/debt tests passed, with no actual from scenario save.
- Goal/plan integration first found an uninitialized demo reserve; initialization restores its 3000 received goal purpose. All 24 goal/plan-funding tests passed afterward.
- Canonical known-lot costs include acquisition fees. The trade scenario was corrected before implementation: purchase 2 at 50 plus fee 1 gives basis 101, remaining basis 50.50 and realized result 8.50 after a sale at 60 minus fee 1. Cash remains 958.

## Investments and valuation

- Missing investment routes supplied red. Buy 2 at 50 plus fee 1, then sell 1 at 60 less fee 1 passed: cash 899 then 958, remaining basis 50.50, realized 8.50, two fees total 2 and four linked cash rows. Overselling was refused. Unknown opening basis stayed unknown after a 2-for-1 split and sale.
- Capital references now store account identity, not a mutable display name. Nine combined goal/debt/investment tests passed after the reference update.
- The independent partial-lot example retains exact 20000/3 minor units after selling one of three units with opening cost 100; display quantization is separate.
- Quote and noncash-asset routes supplied red. Manual price, provenance, history, ownership and growth snapshot implementation follows below.
- Both valuation tests passed: quantity 2 at ownership 50 percent and manual quote 50 values at 50; quote 70 values at 70, retaining two quotes with no cash record. Starting growth at 100 with zero return/inflation/cost/flow ends at 100; editing the source asset leaves the snapshot at 100 and marks it Source changed.
- Capital integration first observed missing basis navigation and unsafe generic edit of a managed trade row. Four integration/valuation tests passed after owner-history routing and economic-identity reads. Linked account/debt 30 counts once against cash 1000, giving 970; a conflicting duplicate 20 shows incomplete coverage.
- Fixture Family loan and index-fund rows now open their owned records. Generic edit/duplicate/trash of managed capital movements leads to owner history; those records are not independently selectable for batch deletion.

## Work

- `PYTHONPATH=tools/tests python3 -m unittest test_capital_life_workflows.WorkJourneyTests`: missing job routes supplied red; both tests passed. Eight hours at 10 with two overtime hours at 1.5 give 90 gross and 81 net at user deduction 10 percent. Cash remains 1000 until explicit receipt 81, then becomes 1081. Correcting to nine paid hours gives 100 gross/90 net with the same receipt. The initial nine-hour oracle 99/89.10 was corrected by the independent arithmetic before implementation.
- Excess break and overlapping shifts are refused; purchase price 100 at hourly 10 gives ten work hours and no cash effect. Fixed/piece terms, effective dates, optional reference hours and missing/zero pay are explicit.

## Business

- Missing business routes supplied red; `BusinessJourneyTests` passed two public journeys. Income 100 and expense 20 yield profit 80 and user rate 10 percent gives tax estimate 8. A personal expense 30 remains outside; an unpaid request 200 posts no record. Cash is 1050 after the two business actuals and personal expense, with three records total. Export contains only explicit source/client allocations.
- A 70 allocation against actual 100 leaves coverage 30; another business cannot claim 40. Missing tax inputs remain unresolved. Export CSV neutralizes formula-leading text and offers a local download; it is not a filing.

## Shopping

- Missing list routes supplied red; `ShoppingJourneyTests` passed two public journeys. Quantity 2 at 10, line discount 2 and user tax 10 percent gives 19.80. Checked items alone post nothing. Failed checkout keeps cash 1000, retry produces cash 980.20 and one expense; another checkout is refused while that actual remains linked.
- Unknown and known-zero prices remain distinct. An unavailable activity leaves the same in-app list available. System activity permission/execution is not performed.

## Habits and weekends

- Missing habit routes supplied red; both `HabitJourneyTests` passed. Three avoided daily slots at 5 estimate 15; changing one to consumed estimates 10, with cash 1000 and no actuals. Pause/resume is dated, and unknown/future slots do not extend a streak or invent savings. An unknown baseline remains unavailable.
- A stated weekend budget 30 and actual spending 12 show remaining 18, cash 988 and no saving allocation. Activity unavailable retains the window. A linked goal requires its separate reviewed contribution command.

## Owned items and warranties

- Missing owned-item/wishlist routes supplied red; both `WarrantyJourneyTests` passed. A confirmed purchase 60 links proof/terms, has zero days left on 24 September, and is expired after changing its end to 23 September. Cash remains 940 with one expense; viewing proof or editing coverage posts none.
- Bought status requires a confirmed actual; planned price 100 with actual 90 remains a separate price basis. Missing warranty terms remain unknown. The cancel fixture was corrected: a name prefilled from the purchase plan is already the clean draft, so Cancel requires no discard alert.
- All 23 current public capital/life tests passed together.

## Integration and browser review

- `PYTHONPATH=tools/tests python3 -m unittest test_capital_life_workflows test_budget_workflows test_root_mockup_p1.PlanFundingTests test_space_record_journeys`: 89 tests passed. Design-index discovery passed 79 tests.
- Three recovery tests passed: shared Viewer/removed-member/foreign confirmation preserves input and cash; a changed generation requires refresh; failed save/retry applies once; Escape keeps entered data. The foreign confirmation test uses the public command handler because the neutral foreign view has no confirm control.
- RU, hidden and larger iPad source tests passed. Typed names remain typed; values and derived money signs are masked.
- Served browser on loopback 8765: compact EN/light goal review and debt overpayment/failed-save/retry; explicit credit alert was confirmed, one principal record produced credit 10, and keyboard Tab/escape kept input 5.00. Retry uses the dock button's unique ID because both recovery and confirm controls dispatch the same command.
- Compact shopping creation/item editing rendered the independently checked 19.80 basket. Initial render had duplicate hero/basis amounts (A3/A4); basis now shows known subtotal only when incomplete. Hero captions are inside the lead; entry titles use singular nouns.
- Larger landscape iPad RU/dark: job/shift review showed gross 90 and net 81, confirmation stayed reachable, and hidden Capital exposed no values. The sampled sheet audits found only intentionally clipped .vh Close labels; hidden Capital had 10 targets and no findings. Screenshots under .local-output/life-* were inspected. No horizontal overflow or undersized controls were found in those sampled states.
- The only observed browser console error was the loopback favicon 404; no application runtime error was observed.
- Taste review A-C retains solid content, one hero, existing native component candidates, original tokens/fonts/icons and existing motion. Native VoiceOver, keyboard insets, materials, durable atomic storage, source services, system activity/notification execution and real proof bytes remain unverified.

## Final command completeness and repository regression repairs

- Five `CompleteCommandTests` first failed for missing priority, allocation, client-edit and older-history routes and unapplied job order. All 31 capital/life tests then passed. A first-month pause sends all budget 50 to the active debt; next month preserves minima and allocates 40/10 by entered priority. Valued holdings 60/40 with 50/50 targets give adjustment estimates -10/+10; zero or unpriced totals supply no weights. Excluded receipt 50 remains in income 150, while only taxable 100 yields user tax 10. Client rename preserves both source references; older 1 August occurrence is correctable with no cash.
- The initial repository gate ran 1986 Python tests and failed in seven existing tests. Repairs removed a duplicated read-only Life tools route, preserved the established Review changes translation and kept one declared record-edit handler. Menu and locale tests now assert the intentional command pages and added reading routes. Targeted repairs passed 32 checks except one test fixture that had incorrectly read the root instead of the unchanged valuation sheet; all 13 localization tests passed after fixing that fixture.
- The unpriced allocation fixture initially had zero quantity. Zero holdings correctly have known zero valuation. The corrected fixture holds one unpriced unit and now verifies Price not set, with no weights.
- Final compact browser renders inspected portfolio comparison and the 19.80 shopping basket with one hero. The shared tab dock temporarily overlays below-fold rows at the initial scroll position; scrolling to the end exposes Archive fully above the dock. This is not a blocked command. Final larger RU/dark iPad business review shows one profit hero, income 50, expense zero and tax zero for an excluded receipt, with no horizontal overflow. The frozen-source screenshot was inspected. The final repository gate follows below.

- Final source consistency regression first failed when the long-name fixture had no owned-position route. The position now derives its name and optional quote from the same selected fixture used by Capital. Missing-price review cannot invent a quote, and resetting to normal restores the fixture valuation. `ValuationFixtureSourceTests` joins the complete module.

- The fixture adapter first passed a Number to the ledger string parser and produced an implementation error. It now uses the same exact user-amount parser on the fixture string. All 32 capital/life tests passed. Two superseded repository runs were stopped through their verified owned process trees; neither is credited as a pass. The final frozen-source gate is `.local-output/life-repository-verified.log`.

## Final validation

- `build-gate -- mise exec -- ./tools/check.sh`: exit 0 on the frozen implementation. All 1992 Python tests passed (125 batches, four concurrent worker processes). All 2150 Swift package tests passed across the seven package targets. Production Swift line coverage is 93.13 percent (21178/22740), above the 93.08 percent floor. Project, skill, lint, privacy, security and OpenSpec checks passed.
- `./tools/openspec.sh validate complete-capital-life-workflows --strict` and `git diff --cached --check` passed. The staged review contains only the 16 intended mockup/document/spec/test paths. Embedded fonts and symbol tables, the historical audit matrix and native sources are unchanged.
- All 32 new capital/life boundary regressions passed. Served compact and larger iPad states were inspected as recorded above. No native UI, durable storage, real permission, provider, file-byte, activity or notification acceptance is claimed. Commit is on main; no push is authorized.
