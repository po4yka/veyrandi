# Proposal

## Why

A code review of the plan and subscription calculations (plan actuals and deposits, plan completion, plan costs and hierarchy, plan payments, subscriptions) produced 52 findings, 46 confirmed and 6 uncertain. They show deposit settlement evidence that foreign rates can never satisfy, trashed or unselected records that still block or silently change totals, a refund path that values one deposit return at two different rates, tax and included-child arithmetic that duplicates or subtracts the wrong amounts, comparisons that never check their horizon, and subscription windows, terms and discovery that disagree about lifecycle, dates and cadence. Several rules have no test.

## What Changes

- Compare converted deposit settlement evidence with the declared amounts at the exposure currency minor unit, validate it without dated gaps, ignore trashed settlements, and tie deposit purposes to deposit costs. (F422, F454, F421, F446, F435, G-x-invariants-api-9)
- Value settlement-backed deposit returns and retained deposits once, from the accepted native settlement, so refunded, net cash and exposure reconcile. Report a refund above its paid allocation as a gap. (F423, F452)
- **BREAKING**: plan commitments carry their `Obligation` record. The plan comes from the obligation owner, never from a default. `commitmentPlans` is removed. The result names all payable commitments and the cancelled-plan subtotal separately. (F442, G-planning-plans-subs-16, G-planning-plans-subs-17)
- A trashed plan returns an unavailable result instead of throwing. An active link to a trashed cost is rejected, and a link to a cost outside the selected estimate is a gap. (F449, F424)
- Make validation order deterministic and bound the size of plan actual and completion inputs. (F459, F456)
- **BREAKING**: completion takes the selected variants, ignores trashed milestones and costs of unselected variants, captures its obligations and returns its decision sets. (F425, F441, F460)
- **BREAKING**: comparison takes one basis, retains the plan horizon, rejects an empty cost scope, and reports only the gaps of included cost kinds. (F426, F443, G-planning-plans-subs-18)
- An empty selection is unknown, not zero. A tax base that is unavailable is a gap, not a throw. An inactive plan is reported before selection validation. Components of a trashed descendant plan have no effect. (F436, F427, G-planning-plans-subs-5, G-planning-plans-subs-4, F428)
- Included children never duplicate their parent in a tax base, reclassify with interval bounds, are checked against their parent, and need an available parent chain. An unknown included child only warns when its value is used. (G-planning-plans-subs-1, F450, G-planning-plans-subs-2, G-planning-plans-subs-3, G-planning-plans-subs-12)
- Subscription lifecycle uses financial effect. Trashed terms do not overlap. A trashed rule gives an unknown schedule with a gap. Inactive links are not validated as claims, and only a counterparty-bearing subscription requires a matching counterparty. (F429, F430, F458, F451, G-planning-plans-subs-6)
- Subscription scheduling uses the nominal slot date for the window, the price terms and the reported date. Normalization is dated at the earlier of the cutoff and the period end, and an ended subscription normalizes to known zero. Occurrence revisions are captured. (G-planning-plans-subs-15, G-planning-plans-subs-14, G-planning-plans-subs-7, G-planning-plans-subs-8, G-planning-plans-subs-11)
- **BREAKING**: discovery clusters charges by similar amount, reads the cadence from distinct days, accepts month-end series, and skips charges already linked to a tracked subscription. (F431, G-planning-plans-subs-9, F699, F432)
- Pin the uncertain rules with tests and docs instead of code: optional costs count in cash totals, an included tax value is base times rate, scheduled and actual are separate views, and the even-count median is exact. (G-planning-plans-subs-13, F658, F433, F457)
- Add the missing completion, normalization, subscription and discovery tests. (F831, F804, F448)

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `planning-models`: ADDED requirements for deposit settlement quantization, dated gaps, trashed settlements and deposit pairing, settlement-backed deposit valuation, refund bounds, plan commitment ownership and capture, unavailable and unselected plan costs, deterministic validation and bounded size, completion selection and lifecycle, comparison basis alignment, unknown empty selection, unavailable tax bases, inactive plan precedence, trashed descendant plans, included child arithmetic, subscription lifecycle, actual association, schedule dates, normalization date, and discovery clusters, cadence and tracking.

## Impact

- Code: `Sources/VeyrandiCore/Domain/Planning/PlanActual*.swift`, `PlanCompletionEngine.swift`, `PlanCost*.swift`, `PlanPayments.swift`, `Subscription*.swift`.
- Tests: `Tests/VeyrandiCoreTests/Planning/` plan, deposit, completion, comparison, subscription and discovery tests.
- Docs: `docs/remaining-financial-calculations.md`, `docs/planned-spending/calculation-rules.md`, `docs/business-models.md`.
- Pre-release policy: no migration or compatibility shim. Every call site changes with its contract.
