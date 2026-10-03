# F-003 — Transaction changes and batch actions

Status: Planned.

## Purpose

Correct records and reuse common purchases without losing control of the resulting balance changes. Single-record and batch actions must make their scope clear before the user commits them.

## Scope

- Edit transaction fields and recalculate affected account and report values.
- Duplicate a record into an editable draft, without saving immediately.
- Select several records for supported field edits or deletion.
- Provide row actions with a visible equivalent and confirmation for destructive batches.
- Show which records changed and preserve source information.

## Acceptance

- Editing a saved amount replaces its previous effect; duplicating changes no totals until the new draft is saved.
- A batch preview names the selected count and changed fields; unrelated records remain intact.
- A failed batch operation reports its outcome clearly and does not leave an undisclosed partial result.

## Dependencies and decisions

Depends on manual records and account calculations. Decide deletion recovery, supported batch fields, shared-edit permissions, and whether batch changes are atomic or explicitly partial.
