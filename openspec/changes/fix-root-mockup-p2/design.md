# Design

## Context

The audit's HTML P2 findings are items 4, 5, and 6. Design findings 9–14 are
outside this request. P1 commits already repaired Cover nesting and inherited
URL keys; retain those fixes and their regression checks.

## Goals / Non-Goals

Goals: keep the review location, show income in its semantic color, and make
annotation status precise. Keep one commit per finding.

Non-goals: native integration, new product design, localization, responsive
layout, additional financial data, and unrelated cleanup.

## Decisions

Keep temporary view state in the HTML runtime, scoped by root destination.
Capture the current scroll before replacing the app DOM, restore the destination
after replacement, and recompute scroll-dependent chrome from the restored value.
An overlay or appearance switch keeps the same content position. Root switches
restore that root's previous position; never copy another root's position.

Use a scoped semantic selector for positive row amounts so the existing row color
does not override it. Income keeps a plus sign and an Income label; color is an
additional cue. Verify existing Cover and URL behavior rather than duplicate fixes.

Annotations distinguish what the artifact shows, what remains a proposal, and
what was checked. Tests must not turn template checks into browser or native
evidence. Remove obsolete assertions of completed audits or native fidelity.

## Scenarios and boundaries

- Scroll Transactions, switch to Planning, and return: each restores its own
  position. Change palette, theme, or text size: keep the current review position.
- Open and close a detail or change the hash: keep the affected root's position;
  update scroll chrome after restoration.
- Income and expense rows: the positive rule wins without changing normal,
  negative, or hero colors. Cover has no interactive ancestor, and unsupported
  URL keys keep a supported screen.
- Read annotations on each root: shown behavior, proposals, and actual checks
  are separate; browser rendering and native acceptance remain unverified.

Use the existing Node VM harness for template and dispatched-event checks.
CSS source checks can establish cascade specificity, not rendered contrast.
Production TDD is not applicable to this offline artifact. Observe red then green
for changed runtime behavior; prose corrections need text and link review.

## Risks / Trade-offs

Absolute scroll positions can be clamped when content becomes shorter. Retain a
small per-root map; no persistent storage or URL schema expansion is needed.
The prior browser tool denied local-file access. Do not bypass that restriction;
report browser layout, focus, and visual checks as unrun if access remains blocked.
