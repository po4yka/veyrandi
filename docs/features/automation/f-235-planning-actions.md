# F-235 — Planning and obligation shortcut actions

Status: Planned.

## Purpose

Compose purchase, expense, goal, and obligation tasks through the same reviewed domain flows.

## Scope

- Create or find a purchase/expense plan, update an estimate or date, inspect funding need, and open a timing scenario.
- Expose goal contributions, reviewed assignment proposals, due obligations, and payment matching only through their existing owners.
- Keep planned versus actual, contribution versus expense, and reservation versus transfer distinct in every action/result.
- Use explicit scope and review for changed assignments or payment links; creation of a plan cannot book, order, or pay.

## Acceptance

- A ticket plan action changes no account balance; recording an advance links one actual record through its normal contract.
- A contribution or funding action cannot allocate the same cash to another goal or silently consume a credit limit.

## Dependencies and decisions

Uses F-004, F-036–F-040, F-100–F-106, F-200–F-208, F-220–F-224, F-232. Planning actions use shared typed drafts, reviewed commands and atomic manual batch rules under [domain rules](../../domain-model.md). Select supported action schemas and validate system review availability in each implementation slice. See [automation contracts](../../automation/action-contracts.md) and [platform eligibility](../../automation/platform-capabilities.md).
