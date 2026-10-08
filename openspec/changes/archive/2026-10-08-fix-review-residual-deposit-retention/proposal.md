# Proposal

## Why

Finding F50 of the code review is still open. `LedgerEvent` forces every retained deposit movement to be a new outflow equal to the component amount. A user who paid a deposit as a deposit exposure (cash already left) and then lets the landlord keep part of it must book a second outflow, so the cash balance falls twice for one payment. The plan actual calculation already treats retention as a reclassification of the paid exposure into expense (no new gross cash), so the ledger and the planning area disagree. `docs/domain-model.md` carries a `TODO(author)` paragraph that names the problem and does not remove it.

## What Changes

- A retained deposit is a cash-neutral reclassification. Its movement names the account unit that held the deposit and has a zero amount, so the balance of every unit is unchanged. A retained deposit with a nonzero movement is rejected, so a second cash outflow cannot be booked. (F50)
- `AccountMovement` accepts a zero amount. `LedgerEvent` now owns the rule: every movement of a component is nonzero, except that every movement of a retained deposit component is zero.
- A retained deposit needs no conversion basis, because it moves no money.
- Funding use resolution no longer treats a retained deposit as an outgoing actual. The funding was consumed when the exposure left the account.
- The default spending set of a cash retention request no longer contains the retained deposit purpose. The cash left at the exposure, and the replay skips a zero movement.
- Reports keep one row per account for a retained deposit, with an expense flow and no cash flow.
- `docs/domain-model.md` states the rule and the `TODO(author)` paragraph is removed. `docs/data-model.md` states the nonzero rule with its exception.

Plan actual calculation (`PlanActualState`) and the deposit settlement validation already match this representation: gross cash is counted once, at the exposure, and consumed cost is counted at the retention. They get tests, not code changes.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `ledger-models`: MODIFIED account and event integrity, deposit component directions and draft completeness.
- `planning-models`: ADDED requirements for the plan actual result of a retained deposit and for funding use.
- `capital-life-models`: ADDED requirement for the default cash retention spending set.

## Impact

`AccountMovement`, `LedgerEvent` validation, `FundingUseResolution`, `CashRetentionModels`, `CashRetentionStep`, `ReportRowSelection`, the test fixtures that build retained deposit events, `docs/domain-model.md`, and `docs/data-model.md`. No production dependency and no migration path. The pre-release policy applies: a retained deposit event with a nonzero movement from an earlier draft of the model is now invalid, and nothing converts it.
