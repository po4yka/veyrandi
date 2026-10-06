# Design

## Context

The guides repeat full local gates and broad accessibility matrices. Normal CI
already runs the complete test suite. Several design and skill files have existing
uncommitted edits; keep their unrelated content intact. See proposal.md for motivation.

## Goals / Non-Goals

**Goals:** Make local acceptance proportional, shorten reports, and remove
exhaustive combinations and token metrics as automatic handoff blockers.

**Non-Goals:** Change application behavior, CI jobs, test assertions, compiler
safety, permissions, or stored formats. Do not rewrite existing active changes.

## Decisions

- Keep docs/testing.md as the owner of local check selection. Guides and skills
  link to it. Existing full CI provides broad regression coverage.
- Keep OpenSpec and observed TDD for behavior work. Text maintenance uses ordinary
  review. This workflow contract change has specs and a concise evidence file.
- Keep accessibility support as a product goal. Select checks by the changed
  boundary; numeric color metrics help review and do not replace visible usability.
- Update hashes for edited skill documents and the now-authorized token reporter.
  Preserve unrelated lock changes and report the existing cache mismatch.
- Remove numeric contrast floors from acceptance. Keep ratios as diagnostic
  references; low contrast, nearby hues, and absent Increase Contrast overrides
  produce warnings and exit 0. Missing or unsupported input still exits 2.
- Sync the two changed canonical contracts so current instructions do not conflict.
  Keep this change active if a required check is blocked.

## Risks / Trade-offs

- Narrow checks can miss unrelated regressions → normal CI retains all test layers.
- Optional metrics can miss poor contrast → inspect changed colors and keep readable
  text, non-color meaning, and primary actions as the acceptance boundary.
- Existing skill integrity failure can block the repository check → report its
  exact cause and keep the validation task open.

## Validation

Production TDD is not applicable to the guide edits. For the token command, run
CLI regression tests and observe the expected failure before changing its result.
Use strict OpenSpec validation, the repository check, targeted skill integrity
inspection, and final diff review. No app build or Simulator run is needed.
