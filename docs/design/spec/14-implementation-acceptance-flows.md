# 14. Implementation acceptance flows

This file holds section 14 of the [Veyrandi design](../../../DESIGN.md) router.

These are acceptance scenarios for implemented features, not test results or a
checklist for every edit. Select scenarios affected by the change. Use synthetic
data and the [testing procedure](../../testing.md) for local check selection.

1. Complete short setup, reach the initial dashboard, and add the first operation.
2. Add, hide, and reorder blocks; relaunch; verify the selected space's arrangement.
3. Switch cash flow modes and periods; inspect underlying records; keep summary
   and scope consistent, including zero, missing, negative, and multi-currency data.
4. Add a record from the amount, use another way of entry in the same form, undo the
   new record, correct a draft,
   and exercise invalid input, permission refusal, cancellation, and failed save.
5. Inspect a trip/event cost, linked records, currency basis, and missing map data.
6. Read an insight, inspect its basis/source, correct an input, and see a valid
   recalculation or an honest unavailable state.
7. Ask AI for changes, inspect/edit/exclude the proposal, cancel once, confirm
   once, and exercise changed inputs, permissions, and partial application failure.
8. Switch personal/shared spaces and membership states; verify data isolation and
   unresolved offline edits.
9. Change palette and theme; exercise large text, contrast/material settings,
   Reduce Motion, VoiceOver, keyboard, and pointer use.
10. Hide sensitive values and enable optional protection; verify detail, spoken
    values, previews, and implemented external surfaces.

Inspect the changed native screen on a representative Simulator. Add iPad,
rotation, or other input checks when the change affects those layouts or actions.
Compare existing snapshots when affected; new baselines are optional when they
add useful regression coverage. Native material, a screenshot, or a build alone
does not prove an interaction. Full acceptance flows belong to broad app changes
and release validation.
