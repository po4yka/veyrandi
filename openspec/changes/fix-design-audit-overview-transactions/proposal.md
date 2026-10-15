# Fix design audit: Overview, Transactions, and shared root items

## Why

The design audit of 2026-10-14 (`plans/design-audit-2026-10-14.md`) found defects on the Overview and Transactions root screens and in shared root items. The RU category "Health" is overwritten by an Ask AI run status. Estimates do not follow one rule. The Overview tiles do not follow the period control. Several figures repeat or do not reconcile.

## What Changes

- Give the Ask AI run status its own source key so that «Здоровье» stays the RU category (OT-01, AS-1).
- Apply the owner decisions of 2026-10-14 across the root mockup: "≈" on every estimated or converted figure, "Estimate" once in the hero caption with its reason, no "estimated" in sentences; a colon in the summary sentence; Overview tiles that follow the period control.
- Fix each finding of the audit section "Root screens: Overview and Transactions" (OT-02 to OT-27 and the critic items), the shared 44 pt menu row (OT-21, PC-24, AS-24), and the iPhone Add label (OT-27).
- Out of scope: prototype-text strings (AS-5, OT-03), the iPad part of OT-27, and the Planning, Capital, Analytics, and iPad findings. Other lanes own them.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. The change applies DESIGN.md and the owner decisions to one offline artifact. It changes no production or workflow contract; skip_specs applies.

## Impact

`docs/design/mockups/root-screens.html`, its handoff, the root mockup tests in `tools/tests/`, and this change. No Swift behavior, dependency, or stored data changes. The pre-release data policy stays in force.
