# Proposal

## Why

The Analytics root has no hero mark: its lead is a figure and a caption. The owner selected the spectrum for this place and answered each question of its record on 2026-11-29 (`docs/design/lumen-elements-spectrum.md`). The shared hero kit is on `main`, so the spectrum can use the kit and not a copy of the lab code.

## What Changes

- The lead of the Analytics root shows the spectrum below the expense figure: the total comes in as one bundle of 24 threads, goes through a glass prism, and divides into one group of threads for each of the four largest categories and Other. Each group ends at a label with its name, its amount, and its whole percent.
- A tap on a group or on its label opens the records of that category. A touch and hold, then a drag, moves a focus from group to group.
- The spectrum has forms for hidden amounts, an incomplete total, a negative category, an empty period, Increase Contrast, and an accessibility text size.
- The spectrum takes its groups from the grouping that the category strip and the Flow chart use.
- The spectrum uses the hero kit: the thread split, the thread paint, the highlight band at its one limit, and the hero loop clock.
- The lab prototype of the spectrum and its three target forms leave the DEBUG gallery. One lab page shows the production mark with synthetic data.
- Not in this change: a trace on a physical device, the Flow bands as thread groups, and the mark on the category page.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `app-shell`: the Analytics root gets the spectrum as its hero mark, with its action, its states, and its accessibility forms.

## Impact

- `Sources/VeyrandiUI/Analytics/NativeAnalyticsLead.swift`: the lead shows the spectrum.
- `Sources/VeyrandiUI/DesignSystem`: new production files for the spectrum math, paint, and view; the lab files of the spectrum and the fan go.
- Tests: host tests of the spectrum math, snapshot cases for each state, and a UI test of the action.
- Documents: `DESIGN.md` sections 4 and 5, the decision log, and the spectrum record.
- No new data access, permission, dependency, or stored format.
