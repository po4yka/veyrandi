# F-003 — Transaction changes and batch actions

Status: In the app.

## Purpose

Correct records and reuse common purchases without losing control of the resulting balance changes. Single-record and batch actions must make their scope clear before the user commits them.

## Scope

- Edit transaction fields and recalculate affected account and report values.
- Duplicate a record into an editable draft, without saving immediately.
- Select several records for supported field edits or deletion.
- Provide row actions with a visible equivalent and confirmation for destructive batches.
- Show which records changed and preserve source information.
- Keep grouped financial records in trash for 30 days; restore their effect once.
- Make detailed audit optional while retaining technical revision and retry bookkeeping.

## Acceptance

- Editing a saved amount replaces its previous effect; duplicating changes no totals until the new draft is saved.
- A batch preview names the selected count and changed fields; unrelated records remain intact.
- A failed batch operation reports its outcome clearly and does not leave an undisclosed partial result.

## Dependencies and decisions

Depends on accepted commands and revisions. Manual batches are atomic; import permits a reviewed subset. Trash keeps records for 30 days. Detailed audit is optional; technical revisions and replay outcomes are mandatory. Shared authority follows the later encrypted-sharing contract. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
