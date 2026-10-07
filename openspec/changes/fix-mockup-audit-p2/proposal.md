# Proposal

## Why

The 2026-10-07 mockup audit found lost drafts, broken return paths, missing widget
context, and design text that conflicts with accepted financial contracts.
Repair the confirmed P2 findings before native implementation.

## What Changes

- Preserve root and subscription drafts through supported transitions; confirm discard.
- Restore parent details and connect summary sentences to their source records.
- Align Planning day selection and Expand with the shared agenda contract.
- Give Recorded its own Add record route with date and space.
- Preserve widget scope, freshness, and displayed-row counts.
- Correct repayment and week-start descriptions to the accepted domain rules.
- Record which artifact owns composition and each demonstrated interaction.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. Restore existing development-workflow financial presentation and handoff
requirements, DESIGN.md interaction contracts, F-084, product week preferences,
and capital-life-models overpayment semantics. No canonical requirement changes.

## Impact

Three current HTML mockups, their handoffs, DESIGN.md, the debt feature text,
and focused mockup regression tests. No app source, new dependencies, persistence,
networking, or production behavior. One separate commit per atomic P2 repair.
Unrelated Difference card work remains outside these commits.
