## Context

The native app already has Swift tests and local validation scripts. The owner
now requires OpenSpec and TDD. The current application remains unpublished.

## Goals / Non-Goals

Make the development contract visible to both agents and executable in CI.
No product behavior, database model, or runtime AI service is added.

## Decisions

- Use OpenSpec 1.14.0 as an exact npm dev dependency with a lock file. A global
  install or unpinned npx download would make workflow behavior machine-specific.
- Pin Node 24.13.1 in mise. The CLI needs Node; the Swift app does not.
- Keep the standard spec-driven schema with project rules for TDD and evidence.
  A separate custom schema is not needed for the existing four artifact types.
- Use one canonical skill tree and the existing Claude directory link. Generate
  integrations in a temporary project before copying them to preserve guides
  and existing skills. Track generator version, package integrity, and licenses.
- Route all CLI examples through tools/openspec.sh, including generated skills.
  Disable telemetry and update checks for this invocation only.
- Add strict spec and archive validation to the existing check script. CI installs
  locked development dependencies before running that same script.

## Risks / Trade-offs

- CLI structural validation cannot prove test chronology or product correctness.
  Each behavior change needs observed red/green evidence and a scenario review.
- Generated guidance can suggest migration or global tool use. AGENTS.md and
  project context retain the pre-release policy and local wrapper requirement.
- OpenSpec updates can rewrite integration files. Review generated output in a
  temporary project, retain licenses, and update the skill lock with the package.

## Validation

Use the actual CLI for strict change, canonical spec, and archive validation.
Check injected project rules through artifact and apply instructions. Run the
existing check script, actionlint, and a clean dependency-install smoke test.
Production TDD is not applicable to this documentation and tooling setup.
