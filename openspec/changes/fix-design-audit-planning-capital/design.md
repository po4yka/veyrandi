# Design

## Context

The audit lists the findings with their evidence. The owner decisions of 2026-10-14 apply: the selected tab item uses the tint; estimated and converted figures carry "≈" and the word Estimate appears once in the hero caption; percents are whole on compact surfaces and two decimals in full views; the summary sentence uses a colon flush to the chip; the Planning week strip and the Upcoming agenda stay; EN and RU copy uses sentence case with no em dash in EN.

## Goals / Non-Goals

Goals: fix each finding in the lane, or record a declined finding with the reason. Keep one commit per finding or per cluster with one cause.

Non-goals: prototype text (AS-5, OT-03), iPad layout, the Analytics and system surfaces, native work, and DESIGN.md edits. A need in a file that another lane owns goes to the hand-off list in the final report. The critic asks that the audit rejected (remove the Emergency fund ring, remove the Planning week strip) stay rejected.

## Decisions

- Test first where the behavior is testable in the Node VM harness (`tools/tests/mockup_runtime.cjs`), in `tools/tests/test_root_mockup_audit_oct14_pc.py`. Layout-only defects get a before and after render in `.local-output/fix-pc/`.
- Existing tests that assert the old wording change with the behavior, with the same strength of assertion.
- A declined finding is recorded in `evidence.md` with its reason.

## Risks

The VM harness does not prove layout. Render checks use headless Chrome through the audit harness and show one state each. VoiceOver and native checks are unrun.
