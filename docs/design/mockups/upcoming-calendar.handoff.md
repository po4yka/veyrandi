# Upcoming calendar handoff

## Artifact and sources

[upcoming-calendar.html](upcoming-calendar.html) demonstrates the month sheet,
Planned and Recorded views, and entry routes. Sources are [DESIGN.md](../../../DESIGN.md),
[Upcoming events](../../features/experience/f-065-upcoming-events.md),
[record dates](../../features/records/f-004-dates-and-planned-records.md), and
[the P2 repair design](../../../openspec/changes/fix-mockup-audit-p2/design.md).
The calendar owns this month composition. The root-screen mockup owns root
navigation; this artifact does not prove that integration.

## Recorded entry

Recorded opens Add record. Planned retains Add subscription. The record draft
captures the selected calendar date and Personal space. This bounded expense
demo uses Everyday in EUR and Uncategorized; account, type, and category pickers
are not implemented here. The amount and name are editable. Invalid or empty
amounts and empty names cannot save.

Save adds one synthetic row to the in-memory Recorded list before showing Saved.
Done returns to the list with the updated day and month totals. Close on a changed
draft asks for Discard; Keep editing retains the inputs. Reload restores the
original fixture. This is not durable storage or a native financial command.
The subscription save example remains separate from this record repair.

The checked example uses 9 September 2026, Personal, EUR, and an expense of
`12.34`. The independent expected month sum is `1378.22 + 12.34 = 1390.56`.
Planned rows do not change. Existing number-based presentation fixtures are not
evidence of production money arithmetic.

## Components and decisions

The week-start review control offers Monday and Sunday. Monday is the demo
default, not a global product rule; see [product decisions](../../product-decisions.md).
It rotates weekday columns and month placement without changing financial dates,
the selected day, or the datasets. The `weekStart` hash field keeps this review
choice. Native settings remain owned by the calendar preference contract.

Native implementation should use one sheet with a navigation title, a decimal
amount field, a name field, scoped date/account/category rows, a save action, and
a discard confirmation. Use native SwiftUI controls on the project deployment
target; no new API availability requirement is introduced. Existing SF Symbols,
Geist, and Lucide notices remain in the HTML. This repair adds no assets.

## Subscription draft

The subscription sheet keeps one draft across repeat selection, trial toggles,
service selection, appearance changes, and discard/keep
editing. Amount, custom service name, and Note inputs update that draft. Selecting
a different service changes its identity; unrelated amount, cycle, trial, and
note stay. A candidate supplies amount and category only for the first selection
of a new draft. An explicit review preset or a new draft loads its example.
The drawn decimal pad is a visual reference; direct text input is functional.
The search, date, account, currency, and reminder pickers remain visual examples.
The Saved subscription state shows the retained draft but does not create durable
subscriptions. This bounded repair does not implement subscription scheduling.

## Evidence and limits

`python3 -m unittest tools.tests.test_upcoming_mockup_audit_p2 -v` observed two
expected failures: Add subscription opened where Add record was required.
After the repair, both generated-content and event tests passed. A further
boundary test observed a missing future-date label, then passed after the row
label and displayed date range were corrected. The three record tests pass. They cover
selected date and space, invalid input, save/list totals, unchanged planned data,
the separate subscription route, discard/keep editing, and a record on 30 September
that says Dated after today and extends the displayed range to that date.

Two subscription tests first failed because repeat/back reset the trial and lost
the typed custom name. Both pass after the repair. A further regression observed
that a clean form's Close action discarded newly typed input. An action-time dirty
check now protects Close and the backdrop; explicit Discard and Saved Done remain
direct. All six tests pass.
The week-start regression then observed a missing preference control. After the
repair, all seven tests pass. The added check covers Monday/Sunday order, the
placement of 1 September, unchanged selected-day labels and financial data, hash
round-trip, and rejection of an unsupported preference value.
They cover repeat/back/save, service replacement, appearance changes, invalid
amount recovery, and discard/keep editing. Test-local CSSOM values let the font-fit
pass run in the existing VM; they do not establish actual size or layout.

The tests use the existing Node VM runtime. Browser navigation was denied with
a no-workaround rule. No browser render, clipping check, VoiceOver speech,
keyboard layout, iPad layout, or native persistence check was run. The month
stepper remains a static example. Full financial entry and subscription behavior
require their own native implementation and acceptance.

## Native validation plan

The first proposed native TDD slice is the public expense-save boundary: a valid
EUR `12.34` record reaches the selected day and space once; a failed save keeps
the draft and adds no record. Use Swift Testing for the exact command result and
XCTest for input, discard, and return navigation. Add a relaunch check for durable
storage, then inspect normal and larger text on iPhone and iPad. All native checks
are proposed and unrun. This mockup repair does not authorize native integration.

The picker-preset regression observed `12.99` instead of the first Electricity
candidate amount `50.50`. Picker presets now start without a selected service.
The first candidate applies its amount and category; a later candidate keeps the
edited amount, category, note, cycle, and trial. Review-panel and hash entry are
covered. The current focused suite has 9 passing tests.
