# Fix root mockup P1 defects

## Why

The root-screen HTML accepts markup from its URL, shows transaction totals that
disagree with the chart, and presents controls without an outcome. These defects
prevent a reliable design review.

## What Changes

- Accept only supported URL values and escape displayed metadata.
- Derive monthly amounts, category totals, weeks, and transaction rows from one
  synthetic ledger with exact minor units.
- Give visible controls an offline review outcome. Mark simulated actions and
  previews explicitly. Do not claim a saved record or a provider response.
- Add regression tests and a native handoff. Make one commit for each P1 defect.

## Capabilities

### New Capabilities

None. This change repairs a design artifact and its regression checks.

### Modified Capabilities

None. The existing development-workflow requirements own exact financial
examples, hidden presentation, and native handoff. `skip_specs: true` applies
because no production or workflow contract changes.

## Impact

Only the root-screen HTML, its handoff, tooling tests, and this change are affected.
Keep the existing local budget-chart edits out of these commits. No Swift code,
dependency, bank connection, AI service, or stored app data changes.

Acceptance: unsupported URL input cannot become markup; all ledger summaries
reconcile; each visible action has a working review route or a clear unavailable
state; hidden mode removes financial values and derived cues. Run focused checks,
the repository gate, and source review. Report browser and native evidence gaps.
