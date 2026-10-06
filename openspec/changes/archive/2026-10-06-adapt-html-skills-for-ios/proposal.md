# Proposal

## Why

The Veyrandi HTML adapter already preserves the approved appearance. It needs a clear
route from a screen mockup to native components, exact financial examples, and
OpenSpec scenarios with observed native checks.

## What Changes

- Keep the six pinned Effective HTML skills unchanged and extend the local adapter.
- Add native component mapping and a reusable native handoff reference.
- Separate fixed device render profiles from adaptive iPhone and iPad behavior.
- Select synthetic financial states from current contracts and use exact values.
- Connect each affected scenario to suitable unit, UI, e2e, or screenshot checks.
- Clarify routing for screens, reports, plans, and diagrams in the shared inventory
  and agent entry point. Preserve current design, authority, and pre-release rules.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `development-workflow`: Define project routing, financial presentation evidence,
  and the handoff from HTML exploration to native implementation.

## Impact

Changes affect the project-authored `ios-html-mockup` skill, two new references,
the skill inventory, the shared agent guide, and skill integrity metadata. The
existing integrity tests copy the owner documents that the new references link to.
There are no app, build graph, runtime dependency, or upstream skill changes.
Production TDD is not applicable to this instruction-only workflow change.
