# Proposal

## Why

The Plans mockup does not provide the requested search, lifecycle, fulfilment or decision journeys. A plan balance cannot show what was delivered or compare a change before applying it.

## What Changes

- Add scoped search and type/status/date/category/book filters, archive visibility and empty-result recovery.
- Add reviewed hold, reopen, completion, cancellation and archive commands, independent booking/delivery facts, required milestones, waivers and in-app reminder states.
- Add retained affordability/timing scenarios and aligned option comparisons with explicit cash, receipts, commitments, funding, costs and earnings assumptions.
- Keep proposed changes separate until review. Preserve accepted payments, deposit exposure and one funding identity. Update handoffs and regression tests.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `planning-models`: executable plan workflow and decision mockup contracts.

## Impact

Root HTML, design catalog/index, audit follow-up, Python/Node/browser tests and handoff. Native UI, durable writes, notifications, provider execution and unrelated purchase-decision features remain deferred. Use the existing five destinations and current-space authority. No dependency, migration or compatibility layer. Commit on main; no push.
