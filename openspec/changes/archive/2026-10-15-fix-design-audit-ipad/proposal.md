# Fix design audit: iPad and adaptive layout

## Why

The design audit of 2026-10-14 (`plans/design-audit-2026-10-14.md`, section "iPad and adaptive layout", and the Add label of OT-27) found that the iPad layouts of the root mockup waste width, flow dashboard blocks in an order that differs from Customize, truncate the Transactions title, open the landscape Transactions screen on an empty detail pane, and show no keyboard commands. Earlier lanes handed two more defects to this lane: the Add label that the iPad xxL rule hides, and the Ask AI toolbar label.

## What Changes

- Fix findings IP-01 to IP-12 and IP-14 to IP-16 (there is no IP-13) in `docs/design/mockups/root-screens.html`, with a dated section in `root-screens.handoff.md`.
- Add template tests in `tools/tests/test_root_mockup_audit_oct14_ip.py` and adjust the older tests that asserted the old layout values.
- Declined or changed findings are named in `evidence.md` with the reason.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. The change applies DESIGN.md section 11 (width classes, dashboard columns, Transactions panes, menu bar commands) and the owner decisions of 2026-10-14. It changes no production or workflow contract; skip_specs applies.

## Impact

Only the root HTML artifact, its handoff, its tests, and this change. No Swift behavior, provider, database, or dependency changes. The pre-release data policy is unchanged. Hand-offs to other lanes (`DESIGN.md`, `mockups/README.md`, `docs/design/index.html`, skills) are listed in `evidence.md`.
