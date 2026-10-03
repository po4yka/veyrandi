# F-095 — Spreadsheet export destinations

Status: Planned.

## Purpose

Create a report in an authorized cloud spreadsheet. Inspect destination and fields before export.

## Scope

- Connect a supported spreadsheet account with the minimum required export rights.
- Choose the account, destination, period, categories, and ledger fields to export.
- Preview totals and optional transaction, income, expense, and chart sheets.
- Create an identifiable exported copy and show its destination and completion state.
- Disconnect export access and explain that existing external copies have separate access controls.

## Acceptance

- An accepted export creates the selected rows and matching totals in the chosen destination.
- Editing the exported spreadsheet does not silently change ledger records.
- Denied access, cancellation, or partial delivery shows the outcome and supports a reviewed retry without an unexplained second copy.

## Dependencies and decisions

Depends on ledger export (F-025), reports (F-047), and privacy controls (F-071, F-077). Decide supported services, chart layout, file naming, and retry identity. External sharing requires its own explicit action; export alone must not publish a link or invite collaborators.
