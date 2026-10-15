# Design

## Context

The iPad lane changed `docs/design/mockups/root-screens.html` and listed its values in the 2026-10-14 section of `root-screens.handoff.md` and in `openspec/changes/archive/2026-10-15-fix-design-audit-ipad/evidence.md`. Each value is checked against the mockup source before it enters the contract (`IPD_COL_MIN`, `ipdCap`, `ipdTileCols`, `ipdKeyCommands`, the sidebar and scrim rules).

## Decisions

- The new text is marked as a prototype design default, like the existing iPad bullets. It does not change an owner decision.
- The tile strip at xxL shows two across on iPad. This does not conflict with the accessibility rule: xxL is not an accessibility size, and accessibility sizes keep one column.
- The account page keeps one column. A trailing balance-history column stays an open design question and is not recorded as a default.
- DESIGN.md keeps its hard-wrapped style (about 84 columns). The design index keeps its single-line entries.

## Risks

The values are prototype values until a Simulator check confirms them. Native `UIKeyCommand` or `CommandMenu` wiring, real Liquid Glass, and hardware keyboard behavior are unrun.
