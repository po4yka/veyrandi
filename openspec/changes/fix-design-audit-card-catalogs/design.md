# Design

## Context

Both catalogs are self-contained pages with a shared card template and their own fragments. The audit findings CC-01 to CC-20 come from renders of every board. Owner decisions of 2026-10-14 apply: percents (whole on compact surfaces, two decimals in full views), one "≈" mark per estimated figure with the word Estimate once in the hero caption, the summary sentence connector as a colon flush to the chip, and sentence-case copy with no em dash in English, no exclamation mark, and no emoji.

## Decisions

- The lead header follows `root-screens.html` at commit e91b8f16: a 34 pt large title, the space name as a subtitle button, and a period stepper (or an as-of date on Capital). The title row wraps, so a larger text size moves the control under the title.
- The first board of each catalog is the root default state: in progress, Estimate, with the hero, the caption, and the sentence of the Overview lead.
- The root fixture is the source of truth: the September ledger, the three envelopes, the five subscriptions, the Tbilisi trip, the Emergency fund goal, and the net worth. Rent is 702.00 and the Housing category is 752.50 (rent plus utilities), as in the root ledger. Both catalogs carry the same fixture block between `fixture:begin` and `fixture:end` markers. A test compares the block of each catalog with the root and checks every board against it.
- Scenario boards (on pace, over, during a trip) keep their own scenario values and name them as scenario values. Entity facts (names, dates, amounts of a record, the space) always come from the fixture.
- A fix to the shared template is applied to both catalogs.

## Risks

Browser layout is verified with the render harness only. VoiceOver, native rendering, and device checks are not run.
