---
name: ios-ui-stress-test
description: Prepare or run difficult-data audits for a native SwiftUI screen. Use for fixture planning, UI resilience audits, or recovery-state checks; distinguish source findings from observed behavior.
license: PolyForm-Noncommercial-1.0.0
---

# UI resilience audit

Produce a reproducible report for one screen or component. Keep the approved
meaning of its data and actions. This audit does not authorize product changes.
For a preparation-only request, deliver the field map, case IDs, expected meaning,
and observation plan. Mark cases as prepared, not passed. Stop before execution;
report any source findings separately from the unperformed runtime audit.

## Map the boundary

Read the relevant parts of [DESIGN.md](../../../DESIGN.md) and the current feature
contract. Inspect the actual view and its input boundary. Map each displayed
field, including counts, statuses, actions, media, and collection length:

| Field | Source/type | Meaning | Accepted limit or unknown | Missing value |
| --- | --- | --- | --- | --- |

Separate a valid zero from missing, stale, and unavailable data. Record a limit
that cannot be found; do not invent a new limit or validation rule for the audit.
For financial screens, read [financial cases](references/financial-cases.md) and
select only cases supported by the current contract.

## Prepare synthetic cases

Feed fixtures through the same input boundary as ordinary data. Keep their types
and stable identities. Use plausible limits, long and short labels, mixed optional
fields, and empty/one-item collections where applicable. Add a large collection
only when its size is plausible and performance belongs to the question.

Use a combined fixture to expose interactions between fields, then a small case
to isolate each failure. Give each case an ID, expected meaning, and contract
source. Test invalid input at its validation boundary, rather than bypassing it
to create an impossible valid record.

Use local, isolated inspection artifacts. Adding tracked test fixtures or fixing
production code requires an implementation task. Financial expected results come
from approved rules or identified presentation fixtures; the audit adds no
calculation, service, dependency, or data migration.

## Observe the real surface

Render or run the real view in an isolated surface with the selected cases. A
test-only case selector may help comparison; keep it outside the shipped app.
Compare ordinary and difficult data at the view's actual container width.

For text, focus, gestures, or adaptive layout, use
[accessibility guidance](../ios-accessibility/SKILL.md). For keyboard, safe areas,
feedback, resizing, or material interactions, read
[native UI quality](../ios-build-test/references/native-ui-quality.md). For hidden
values, shared data, or capture, use [privacy guidance](../ios-privacy/SKILL.md).
Select the applicable checks through [build and test](../ios-build-test/SKILL.md).
Use [SwiftUI expertise](../swiftui-expert-skill/SKILL.md) when an implementation
cause needs investigation. These sources own the environment and API checks.
Match each visible failure against the [failure signatures](references/failure-signatures.md).

Check the selected cases and relevant environment combinations. Keep observed
layout, executed actions, code-based hypotheses, and unverified behavior distinct.
A snapshot does not prove spoken output, interaction, or large-list performance.
If rendering is unavailable, report code findings and the exact missing check.

## Report and stop

For each finding, give the case ID, screen/container, environment, observed
failure, evidence, likely cause, source location, and smallest proposed correction.
Prioritize wrong or unreadable values, unreachable actions, private-data exposure,
and lost work. Tag each finding with one severity, which refines this order:

- **Broken:** a wrong or unreadable value, an unreachable action, private-data
  exposure, or lost work.
- **Ugly:** readable, but visibly wrong.
- **Fragile:** correct now, but one realistic value from a break (no limit, no fallback).

Use the headings "Held up" for the cases that passed and "Decisions for the
owner" for breaks with more than one correct answer. State which checks did not run.

Complete the audit when each selected case has an outcome and each finding has
evidence or an explicit inference label. Leave design choices visible. Apply
fixes only within an authorized implementation task; follow the project's
[development workflow](../../../docs/development-workflow.md) and recheck both
the failing case and ordinary data after a fix.
