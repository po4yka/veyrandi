# Design

## Context

The audited revision is dfc9b72cbcd38473feffbe3dc20f810e3893f3d2. See proposal.md for scope. DESIGN.md, domain-model.md, product-decisions.md, data-model.md, ledger-models, planning-models, and the AI feature contracts own the expected meanings.

## Decisions

- Keep each HTML file self-contained. Correct the existing in-memory simulation; do not add native implementation or claim durable writes.
- Use exact minor-unit calculations and independent examples. Unknown balance and rate coverage stay distinct from zero. Deposits separate account movement, exposure, and consumption.
- Keep matching candidates separate from reviewed payment links. Refund review uses cumulative effective links in purchase currency.
- Bind AI claims and evidence to one immutable result snapshot. Presentation privacy and language operate on that snapshot; source changes mark it stale.
- Project generic Live Activity text and accessibility labels through the same permission boundary.
- Keep per-destination route state separate from presentation size. Clear scoped navigation on a space change.
- Adapt Overview tiles to their actual container width; isolate calendar chart-caption spacing from general form captions.

## Public test boundaries

Use tools/tests/mockup_runtime.cjs to dispatch artifact controls and inspect visible state and simulated ledger effects. Exercise same-day and pre-opening balances, signed eligible pools, deposit return/retention, cumulative refund edits, matching exclusions, stale AI evidence, and privacy precedence. Use the existing browser-test runner for real geometry, normal/larger text, EN/RU where supported, and iPad widths. Test fixes one at a time: observe red, implement, observe green, update handoff, then commit that fix. Production Swift TDD is not applicable because no native behavior changes.

## Integration and evidence

Financial and companion workers use isolated worktrees. The parent reviews and applies each atomic patch on main, preserving unrelated work. The parent owns tasks.md and final evidence.md; per-fix evidence goes under evidence/fNN.md. Use pinned Python 3.11.14. Run the full Python suite, strict spec validation, and the applicable repository check after integration. Heavy checks use build-gate once. Browser evidence is separate from native acceptance. No native build or Simulator run is required for unchanged native sources.

## Risks and limits

Existing tests may encode the audited defect; update their expected behavior only against the owning contract. Shared handoff append points may conflict during integration; preserve both sections. Fixed browser profiles do not establish native adaptation, VoiceOver, or device lock enforcement. No migrations or compatibility paths are added.
