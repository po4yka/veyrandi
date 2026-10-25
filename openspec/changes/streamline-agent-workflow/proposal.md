# Proposal

## Why

Session startup emits thousands of characters of unrelated change names. Stop
hooks repeat Git queries, and project guides repeat procedures and stale status.

## What Changes

- Replace the startup inventory with a count and an on-demand list command.
- Record edits without eager formatting, validation, or project generation; run
  selected checks once after related edits. Keep migration and stop feedback.
- Reuse successful results while relevant inputs are unchanged; avoid a separate
  unsigned build before a test action and a second failed token-matrix run.
- Reuse stop-hook tracking results and scan Swift markers only in Swift files.
- Shorten project guidance and correct stale architecture/CI descriptions.
- Select targeted local checks for guidance and agent hooks; retain full CI and
  repository checks when broad impact or build inputs require them.
- Consolidate demonstrated duplicate tests and remove incidental source assertions.
- Require tests and temporary checks to cover an identified gap; prefer extending
  existing tests and keep expectations independent of implementation.
- Vendor Ponytail's core, review, and audit skills at one upstream revision,
  with licenses and hashes, for both clients through existing discovery paths.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `development-workflow`: compact shared startup feedback, local Ponytail discovery, and test-value policy.

## Impact

Agent hooks, Python tooling and FX tests, shared instructions, skill inventory and lock.
No application behavior, production dependency, CI gate, permission, or device change.

## Instruction consolidation follow-up

Replace remaining blanket TDD, new-test, matrix and verification-loop rules at
their local sources. Keep docs/testing.md as the shared test and acceptance
policy; align Ponytail and scoped skills, preserve required CI and safety gates,
and report user-level conflicts without modifying global files.

## Investigation follow-up

Reduce repeated guidance loads and wide output observed in project sessions.
Reuse valid findings, scope searches and reads, and delegate only independent
substantial work. Keep workspace freshness, required reviews and selected gates;
add no orchestration or monitoring tool.

## Publication and CI follow-up

Keep logical checkpoints local and publish one complete authorized batch through
one branch owner. Batch later review fixes; allow earlier authorized publication
for concrete collaboration or remote-only validation. Apple CI keeps ready PR,
main-push, manual and full-scope nightly validation, defers heavy draft jobs,
and shares cancellation only for the same workflow/ref and validation purpose.
Security schedules and all normal acceptance jobs remain.
