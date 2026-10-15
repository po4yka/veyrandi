# Design

## Context

The audit lists the findings with their evidence. The owner decided on 2026-10-14: the selected tab item uses the tint (already true); Overview tiles follow the period control; estimated and converted figures carry "≈", the word "Estimate" appears once in the hero caption with its reason in the detail, and sentences do not repeat "estimated"; the summary sentence uses a colon flush to the chip.

## Goals / Non-Goals

Goals: fix each finding in the lane, or record a declined finding with the reason. Keep one commit per finding or per cluster with one cause.

Non-goals: prototype text (AS-5, OT-03), the iPad layout, other screens, native work, and DESIGN.md edits. A need in a file that another lane owns goes to the hand-off list in the final report.

## Decisions

- Test first where the behavior is testable in the Node VM harness (`tools/tests/mockup_runtime.cjs`). Layout-only defects get a before and after render in `.local-output/fix-ot/`.
- Existing tests that assert the old estimate wording or the old sentence form change with the behavior, with the same strength of assertion.
- A declined finding is recorded in `evidence.md` with its reason.

## Risks

The VM harness does not prove layout. Render checks use headless Chrome through the audit harness and show one state each. VoiceOver and native checks are unrun.
