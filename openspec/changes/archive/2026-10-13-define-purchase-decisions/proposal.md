# Proposal

## Why

The owner asked for product scope that helps a user decide about a purchase before payment and learn from purchases after payment. Market research on impulse-purchase apps shows a crowded category of standalone timers and wishlists without access to the user's real budget. Veyrandi already plans a ledger, budgets, goals, plans, and pay bases, so it can show the real effect of a purchase. The current catalog has wishlists (F-059), work-hour equivalents (F-144), and habit estimates (F-058), but no path from a possible purchase through a wait, a decision, the actual payment, and a later review.

## What Changes

- Add the Purchase decisions family: ten Planned features F-260–F-269 and nine Planned journeys J-170–J-178.
- Add family documents: overview, calculation rules with worked examples, and screen contract.
- Reuse existing contracts for the wishlist record, allowance, goal time, work hours, annual cost, plan-to-actual links, funding, refunds, reminders, capture, Shortcuts recipes, and installments.
- Record owner decisions of 2026-10-11: selected defaults accepted, and the purchase check offers Buy now, Wait, and Skip with equal weight.
- Update registries, coverage, gap review, product brief, product decisions, delivery plan, domain and data model, platform capabilities, and cross-links in seven existing features.

## Capabilities

### New Capabilities

None. This change documents future product scope; `skip_specs: true` applies.

### Modified Capabilities

None. The development-workflow and test-validation contracts remain unchanged.

## Impact

Documentation only. Acceptance means each new feature has a description in the catalog template, every new feature has at least one complete journey, all links resolve, catalog totals agree (200 features and 150 journeys), and the rules keep estimates, intentions, drafts, and actuals separate. No app screen, model, dependency, provider, notification, or schema is implemented. Production TDD is not applicable to prose.
