# Fix design audit round 2, flows and spaces

## Why

Round 2 of the 2026-10-15 design audit (prefix R2F, flows and sheets) found defects in the read-only space screens, the join, members and sync-conflict pages, the trip members row, the purchase decision pages, and the jobs pages of the root mockup. Some give a wrong financial reading (a repayment shown as a payment, gross and net mixed in one difference). Some show ISO dates, browser form controls, or controls that cannot apply.

## What Changes

- Read-only spaces: no Cover action on an over envelope, and one status line under the space label that states the role.
- Join, Members and Sync conflict: a preview card on top, invitations for inviters only, and the previous value and the time of a conflicting change.
- Trip members: a repayment reads "paid back", never "paid".
- Purchase and job forms: native grouped forms, plain labels, and only the fields that apply.
- Purchase decisions: a plan page with its own facts, and app-format dates.
- Jobs: a net estimate that does not mix with gross, shift history in the app date format, the job name as the inline title, and "≈" with a period.
- Fixture rows for a job with shifts, a purchase option and decision, and a shared space with records.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. The change applies DESIGN.md sections 2, 4, 8, and 13 and owner decision 4 to the root mockup. It changes no production or workflow contract; skip_specs applies.

## Impact

Only `docs/design/mockups/root-screens.html`, its handoff, one test module, and this change. No Swift, provider, database, or dependency change. Other lanes edit the same HTML file in parallel; this change keeps its edits to the named flows and fixture rows.
