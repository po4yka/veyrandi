## Context

The source of each statement is the code on main at `07c1fa6f1` and the commits between the archive (`2c89f847a`) and the merge of the pull request. The owner decisions of 2026-11-28 in `docs/design/decision-log.md` cover the hidden mask, the footer of the reflection question, and the switch that shows on Overview only in the money unit.

## Decisions

1. **The specification follows the code.** Each difference is a behavior that the review of the pull request added on purpose (a fix commit names each one). No difference is a defect of the code, so no code changes.
2. **Statements stay at the level of behavior.** The specification does not state sizes, glyphs, or the layout of the switch; `DESIGN.md` and the design specification own them.
3. **The purchase check and the converter are not surfaces of the selected unit.** Each shows the time of an entered amount in each unit, because the entry field always uses money.

## Risks

- A statement can be wrong where the code was read and not run. The evidence file names the scenarios that an existing test covers and the scenarios with no test.
