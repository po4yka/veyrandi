## 1. Plan actual and deposit evidence (PlanActualDeposit.swift, PlanActualDepositValidation.swift)

- [x] 1.1 Test first: a foreign settlement without accepted evidence on an unselected or post-cutoff deposit leaves variance and unpaid cash available, and adds no duplicate gap (F454)
- [x] 1.2 Fix: the undated validation pass skips the comparison and adds no gap; only `project` adds the gap for current settlements of selected costs (F454)
- [x] 1.3 Test first: oversized plan actual input (10,001 links) is rejected and 10,000 is accepted (F456)
- [x] 1.4 Fix: add the 10,000 record limit to plan actual input and replace the per-record scans with dictionaries built once (F456)
- [x] 1.5 Test first: a 100 USD deposit with a 100 EUR return at a 3 EUR per USD observation passes with declared 33.33 and fails with declared 33.34 (F422)
- [x] 1.6 Fix: sum the exact converted shares per exposure and kind, quantize once to the exposure currency minor units with half-even rounding, compare with the declared amount, and use the quantized total in the projection (F422)
- [x] 1.7 Test first: a trashed settlement whose exposure and return event are also trashed does not throw (F421)
- [x] 1.8 Fix: for a settlement without financial effect run only the space check and continue before the exposure and actual lookups (F421)
- [x] 1.9 Test first: with two defective actuals the thrown error is the one of the smaller identifier, for both input orders and a set of generated identifiers (F459)
- [x] 1.10 Fix: iterate the actual, settlement and link groups in ascending identifier order (F459)

## 2. Plan actual engine and state (PlanActualEngine.swift, PlanActualState.swift)

- [x] 2.1 Test first: the result context captures the obligation record of a commitment, and a commitment whose calendar item names another obligation is rejected (F442)
- [x] 2.2 Fix: add `PlanCommitment` (obligation record plus calendar item), use it in `PlanActualRecords.commitments`, capture the obligation records, and remove `commitmentPlans` (F442)
- [x] 2.3 Test first: an active link to a trashed cost throws an invalid-state error and a link to an unselected variant adds a gap that names the link (F424)
- [x] 2.4 Fix: reject an active link to a cost without financial effect, and add one gap per active link whose cost is not in the selected estimate (F424)
- [x] 2.5 Test first: a commitment with an independent owner throws a missing-reference error, and a cancelled child owner counts as a surviving commitment (G-planning-plans-subs-16)
- [x] 2.6 Fix: read the commitment plan from `obligation.terms.owner`, accept only a plan of the estimate, and remove the root plan default (G-planning-plans-subs-16)
- [x] 2.7 Test first: a trashed root plan with a payable commitment returns no value and the inactive plan gap without throwing (F449)
- [x] 2.8 Fix: after link validation return no value with the estimate gaps when the estimate has no value (F449)
- [x] 2.9 Test first: a deposit exposure actual linked to an item cost is rejected, and an exposure on a cost that is not an active deposit cost is rejected (F446)
- [x] 2.10 Fix: require deposit costs for deposit purposes and for `DepositExposure.cost` (F446)
- [x] 2.11 Test first: the existing 300 USD deposit with a 200 EUR return at accepted 0.5 and market 2 gives refunded 100, net cash paid 200 and exposure 200 (F423)
- [x] 2.12 Fix: value return and retained links of a cost with an exposure from the accepted native settlement converted once to the reporting currency, in the deposit state (F423)
- [x] 2.13 Test first: a refund with no linked payment adds a refund-exceeds-paid gap and makes variance and unpaid cash unavailable, and a refund within the payment adds no gap (F452)
- [x] 2.14 Fix: compare refund and payment totals per cost on current links and add the gap without clamping (F452)
- [x] 2.15 Test first: a retained deposit link on a deposit cost without an active exposure adds a gap (F435)
- [x] 2.16 Fix: extend the exposure-missing gap loop to deposit return and retained deposit links (F435)
- [x] 2.17 Test first: an active plan commitment 100 and a cancelled child commitment 40 give payable 140 and surviving 40 (G-planning-plans-subs-17)
- [x] 2.18 Fix: add `payableCommitments` as the total and make `survivingCommitments` the cancelled-plan subtotal (G-planning-plans-subs-17)

## 3. Plan completion and comparison (PlanCompletionEngine.swift)

- [x] 3.1 Test first: the result context captures the stage obligation and the calculation lists the optional stages and required milestones (F460)
- [x] 3.2 Fix: use the `PlanCommitment` value for completion obligations, capture it, and add `optionalStages` and `requiredMilestones` to the calculation (F460)
- [x] 3.3 Test first: a trashed required milestone with status pending does not block completion (F441)
- [x] 3.4 Fix: ignore milestones without financial effect (F441)
- [x] 3.5 Test first: a required cost of an unselected variant and of a trashed variant does not block completion (F425)
- [x] 3.6 Fix: add `selectedVariants` to the completion records, check it is a subset of the variants, and ignore costs of unselected variants and variants without financial effect (F425)
- [x] 3.7 Test: parameterize a required stage over every `ObligationCalendarStatus` (only paid, waived and settled with zero cancelled and zero remaining pass) and add required milestone, cancelled plan, trashed plan and cancelled descendant cases (F831)
- [x] 3.8 Test first: two calculations with different or absent horizons are rejected by one basis, and equal horizons compare (F426)
- [x] 3.9 Fix: add `PlanCostInput.horizon`, retain it on `PlanCostCalculation`, replace `bases` by one `basis`, and compare both sides with its horizon (F426)
- [x] 3.10 Test first: an unpriced fee on one side does not appear when only items are included (F443)
- [x] 3.11 Fix: retain the cost kind of each component gap and return the gaps of included kinds and the gaps of no cost (F443)
- [x] 3.12 Test first: a comparison basis with no included cost kind is rejected (G-planning-plans-subs-18)
- [x] 3.13 Fix: make `PlanComparisonBasis.init` throw `invalidValue("plan comparison scope")` for an empty set and update the call sites (G-planning-plans-subs-18)
- [x] 3.14 Test first: a completion input with 10,001 costs is rejected and 10,000 completes (F456)
- [x] 3.15 Fix: add the 10,000 record limit to completion input and index fulfilment by component and variants by identifier (F456)

## 4. Plan costs and hierarchy (PlanCostEngine.swift, PlanCostHierarchy.swift, PlanCostState.swift)

- [x] 4.1 Test first: a plan with two candidate variants and no selection returns no value and a no-selected-variant gap, and a selected variant without components stays a known zero (F436)
- [x] 4.2 Fix: return no value and the gap when an effective plan has no selected variant (F436)
- [x] 4.3 Test first, uncertain: a selected optional component counts in cash, consumed and intent totals (G-planning-plans-subs-13)
- [x] 4.4 Fix only if 4.3 is red; otherwise document that `required` governs completion only (G-planning-plans-subs-13): not reproduced, the test is green on current code; the docs sentence is part of 8.1
- [x] 4.5 Test first: a tax base that lists an included child whose parent is trashed gives an unknown tax range and a gap without throwing, and a base outside the input components throws (F427)
- [x] 4.6 Fix: treat a dropped base component as unavailable in `resolveTaxes` and `includeTax`, and keep the throw for cycles and unknown ids (F427)
- [x] 4.7 Test first: a tax base that lists a trashed component or a component of an unselected variant gives an unknown tax range and a gap (G-planning-plans-subs-5)
- [x] 4.8 Fix: replace the selected-subset throw by the unavailable-base gap and validate base ids against the input components (G-planning-plans-subs-5)
- [x] 4.9 Test first: a trashed plan with a trashed variant that is still selected returns the inactive plan result, and an effective plan with such a variant throws invalid-state (G-planning-plans-subs-4)
- [x] 4.10 Fix: move the selected variant lifecycle check after the inactive-plan return (G-planning-plans-subs-4)
- [x] 4.11 Test first: components of a trashed descendant plan add nothing to cash, consumed, refundable or intent totals, and a cancelled descendant keeps cash (F428)
- [x] 4.12 Fix: exclude components owned by a plan without financial effect before `include` (F428)
- [x] 4.13 Test first: an included delivery with no price under an item adds no unknown-cost gap, and an included deposit with no price does (G-planning-plans-subs-12)
- [x] 4.14 Fix: add the unknown-cost gap of an excluded child at reclassification and only when exactly one of child and parent is a deposit (G-planning-plans-subs-12)
- [x] 4.15 Test first: a package of 100 with an included delivery of 30 and a base of both at 20 percent gives tax 20 and cash 120 (G-planning-plans-subs-1)
- [x] 4.16 Fix: drop a base component that is an included descendant of another base member (G-planning-plans-subs-1)
- [x] 4.17 Test first, uncertain: base 100 at 20 percent with `included` gives a tax component 20 that is excluded from totals (F658)
- [x] 4.18 Fix only if 4.17 is red; otherwise document that the base is the stated amount and `included` only controls exclusion (F658): not reproduced, the test is green on current code; the docs sentence is added
- [x] 4.19 Test first: an item of 100 with an included deposit estimated [10, 30, 50] gives consumed [50, 70, 90] and refundable [10, 30, 50] without throwing (F450)
- [x] 4.20 Fix: reclassify with interval subtraction and raise a negative low bound to zero (F450)
- [x] 4.21 Test first: an included deposit of 150 in an item of 100 throws an invalid-value error (G-planning-plans-subs-2)
- [x] 4.22 Fix: check each present endpoint of an included child against its parent (G-planning-plans-subs-2)
- [x] 4.23 Test first: a deposit included in an item that is included in a trashed component adds missing-parent gaps and does not throw (G-planning-plans-subs-3)
- [x] 4.24 Fix: resolve parent chain availability before `include`, record `parents` only for an available parent and skip reclassification when the parent kind is missing (G-planning-plans-subs-3)

## 5. Plan payments (PlanPayments.swift)

- [x] 5.1 Test first: a deposit exposure of 100 USD with a disputed amount of 10 EUR fails with a currency-mismatch error and a disputed amount above the outstanding amount fails with out-of-range (G-x-invariants-api-9)
- [x] 5.2 Fix: require the paid currency for the disputed amount before the range guard (G-x-invariants-api-9)

## 6. Subscription costs and actuals (SubscriptionActualValidation.swift, SubscriptionCostEngine.swift, SubscriptionCostState.swift)

- [x] 6.1 Test first: a trashed link whose actual changed counterparty does not fail evaluation (F451)
- [x] 6.2 Fix: for links without financial effect check only identity and space (F451)
- [x] 6.3 Test first: a subscription without counterparty accepts an expense with a counterparty, a subscription with counterparty A rejects counterparty B, and a bad link of another subscription does not fail this one (G-planning-plans-subs-6)
- [x] 6.4 Fix: require counterparty equality only when the owner has one, and apply association checks to links of the evaluated subscription (G-planning-plans-subs-6)
- [x] 6.5 Test first: the result context captures the occurrence records of the calendar context (G-planning-plans-subs-11)
- [x] 6.6 Fix: add the occurrence records to the captured inputs (G-planning-plans-subs-11)
- [x] 6.7 Test first: a slot with nominal date 2026-01-31 and due date 2026-02-02 is scheduled in January with the January term and reported as 2026-01-31 (G-planning-plans-subs-15)
- [x] 6.8 Fix: select the price term and the reported date by the nominal slot date (G-planning-plans-subs-15)
- [x] 6.9 Test first, uncertain: a trashed recurrence rule on an active subscription gives an unknown scheduled range and an inactive rule gap (F458)
- [x] 6.10 Fix only if 6.9 is red: guard on the rule financial effect and return the gap (F458)
- [x] 6.11 Test first, uncertain: a past paid slot gives scheduled 120 and actual 120 as separate views (F433)
- [x] 6.12 Fix only if 6.11 is red; otherwise correct the "future charges" wording in the docs (F433) (not reproduced: green; only the docs wording changed)
- [x] 6.13 Test first, uncertain: an archived price term is used by its slots and an archived rule agrees with `ObligationCalendar.expand` (F430)
- [x] 6.14 Fix only if 6.13 is red: use `hasFinancialEffect` for price terms and recurrence terms (F430)
- [x] 6.15 Test first: a slot without effective terms keeps its date in the scheduled dates (G-planning-plans-subs-14)
- [x] 6.16 Fix: append the nominal date in the missing-terms branch (G-planning-plans-subs-14)
- [x] 6.17 Test first: a trashed price term that overlaps its replacement does not fail evaluation (F429)
- [x] 6.18 Fix: run the overlap check on terms with financial effect only (F429)
- [x] 6.19 Test first: for the period 2025 with a different 2026 term the normalized monthly range uses the 2025 term (G-planning-plans-subs-7)
- [x] 6.20 Fix: date the normalization at the earlier of the cutoff and the period end (G-planning-plans-subs-7)
- [x] 6.21 Test first: a subscription whose terms and recurrence terms all end before the date has normalized zero and no gap, and a hole between terms keeps the gap (G-planning-plans-subs-8)
- [x] 6.22 Fix: return known zero when all terms end before the date and keep the gap otherwise (G-planning-plans-subs-8)
- [x] 6.23 Test: table-driven normalization for every `RecurrenceSchedule` case (monthly every N, yearly every N, daily, interval, weekly with several weekdays) with independently computed rationals, a positive actual and a refund reduction (F804)

## 7. Subscription discovery (SubscriptionDiscovery.swift)

- [x] 7.1 Test first: charges already linked to a tracked subscription give no candidate (F432)
- [x] 7.2 Fix: add `tracked` links to `evaluate` and remove their charges before clustering (F432)
- [x] 7.3 Test first, uncertain: the middle pair 10.00 and 10.01 gives the exact target 10.005 and an uncertain candidate (F457) (not reproduced: green)
- [x] 7.4 Fix only if 7.3 is red; otherwise document the exact midpoint (F457) (not reproduced: only the docs sentence was added)
- [x] 7.5 Test first: monthly 9.99 charges with one 49.99 purchase give the monthly candidate, and charges of 5, 50 and 500 at 7-day spacing give none (F431)
- [x] 7.6 Fix: cluster by amount within merchant and currency, read the cadence per cluster and keep one candidate per pattern (F431)
- [x] 7.7 Test first: four monthly charges and one extra charge on one of the same days give a monthly candidate that lists all five charges (G-planning-plans-subs-9)
- [x] 7.8 Fix: read the cadence from distinct dates and keep every charge in the candidate (G-planning-plans-subs-9)
- [x] 7.9 Test first: charges on February 28, March 31, April 30 and May 31 give a one-month cadence (F699)
- [x] 7.10 Fix: take the largest observed day as the nominal day and accept `min(nominal, month length)` (F699)
- [x] 7.11 Test: cadence for years and days, the two versus three charge threshold, mixed currencies, non-negative movements and the odd-minor-digit median (F448)

## 8. Docs

- [x] 8.1 Update `docs/remaining-financial-calculations.md`: minor-unit settlement comparison, settlement-backed refunds, refund gap, commitment ownership and names, unselected-variant completion, comparison basis with horizon, unknown empty selection, unavailable tax base, included child rules, optional and included-tax rules, scheduled view wording, nominal slot date, normalization date, and discovery clusters and tracking
- Removed after the independent review: `docs/planned-spending/calculation-rules.md` holds product rules, which the new engine rules do not change, and `docs/business-models.md` lists model types only, not engine inputs. Neither file names an old API, so `docs/remaining-financial-calculations.md` is the only document to change.

## 9. Verification

- [x] 9.1 Run the full `swift test --jobs 3 -Xswiftc -warnings-as-errors`
- [x] 9.2 Format changed Swift files and run `./tools/lint.sh`
- [x] 9.3 Run `./tools/openspec.sh validate fix-review-planning-plans-subs --strict --no-interactive`
- [x] 9.4 Fill `evidence.md` with the issue, test, command, red and green result of every task group

## 10. Independent review corrections

- [x] 10.1 Test first: an archived recurrence rule and archived recurrence terms give an unknown scheduled range and a gap, not a known zero (F430)
- [x] 10.2 Fix: treat a rule or terms that are not active as an inactive recurrence in `SubscriptionCostEngine` (F430)
- [x] 10.3 Test first: a trashed obligation adds no payable commitment and does not settle a payment stage (F442)
- [x] 10.4 Fix: skip commitments without financial effect in `PlanActualEngine` and `PlanCompletionEngine` (F442)
- [x] 10.5 Remove the default of `tracked` in `SubscriptionDiscovery.evaluate` and pin that a link of another space is rejected (F432)
- [x] 10.6 Test first: a 9.99 monthly series with a 25 one-off purchase, a one-off purchase in the month of a charge, a weekly series with an off-cycle purchase, and an irregular shopper with a coincidental triple (F431)
- [x] 10.7 Fix: read the cadence from the longest run of dates that holds more than half of the dates (F431)
- [x] 10.8 Reword the four commit subjects over 72 characters
