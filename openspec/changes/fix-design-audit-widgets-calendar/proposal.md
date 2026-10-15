# Fix the design audit findings of the widgets and the upcoming calendar

## Why

The design audit of 2026-10-14 (`plans/design-audit-2026-10-14.md`, section "Widgets and the upcoming calendar") found 30 defects in the two offline mockups `widgets.html` and `upcoming-calendar.html`. The Budget widget contradicts the Cash flow widget and the root ledger. The rectangular Upcoming Lock Screen widget cuts off its amount. The 12-month comparison reads a partial total as a saving. Copy and estimate marks do not follow the owner decisions of 2026-10-14.

## What Changes

- Fix findings WC-01 to WC-30 in `widgets.html`, `upcoming-calendar.html`, and their two handoffs. Each finding or tight cluster is one commit.
- Apply owner decisions 3 (percents), 4 (estimates), 5 (summary sentence connector), and 7 (copy) to these two files.
- Align the Budget widget fixture with the root ledger: Groceries 243.10, Eating out 168.40, Transport 96.22.
- Add the calendar hidden mode and the Accounts large widget with AX sizes if DESIGN.md defines them; otherwise record them as declined.
- Update the template tests of both artifacts. Record red and green results in `evidence.md`.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. The change applies decisions that DESIGN.md already holds or that the owner made on 2026-10-14. It changes no production or workflow contract; `skip_specs` applies.

## Impact

Only the two HTML artifacts, their handoffs, their template tests, and this change. No Swift code, dependency, schema, or provider changes. `DESIGN.md`, `docs/design/mockups/README.md`, `docs/design/index.html`, and other mockups belong to other lanes; hand-offs are listed in the final report.
