# Tasks

Row states on 2026-11-15 are in [status-2026-11-15.md](status-2026-11-15.md).

For each row: check the current code first. Then implement the row in a bounded
change with its spec deltas and tests, or record the owner deferral and its date
next to the row key. Tick a task when every row in it is implemented or deferred.

## 1. Overview, records, entry, capture and import

- [ ] 1.1 OV-8, OV-18, OV-34.

## 2. Capital and life tools

- [x] 2.1 CA-7. Done before this change: see status-2026-11-15.md.

## 3. Analytics and purchase decisions

- [ ] 3.1 AN-10, AN-12, AN-13 (purchase and plan integration, Buy now, entry points).
- [ ] 3.2 AN-15, AN-16, AN-19 (work-time comparison and pay basis).
  - [x] AN-15 (2026-12-06): saved inputs are references (plan, accepted purchase record less its linked refunds, or entered price; own jobs with net or gross pay and hours from shifts, or an exact rate an hour from the pay terms that several jobs average; or entered pay and hours), resolved at each read, so a correction updates the card, page, bar, and accessibility values. A missing input names its gap and opens its setup. Outside Personal the jobs come from the viewer's Personal book, read-only, and the page and the inputs sheet show "Uses your own jobs and pay". Evidence: `NativeWorkComparisonTests.swift`, `NativeOverviewContentAvailabilityTests`, `NativeOverviewStoreTests`, `NativeWorkComparisonSpaceTests`; checks in PR #99 (the coverage floor of 95.75% already fails on main at 95.47%; this branch measures 95.48%).
  - [x] AN-16 (2026-12-06): each non-Personal space shows the row after the purchase block, or both rows in one group under the empty state of an empty space; the sub line shows the hours, the gap, or "Amounts are hidden"; the untouched default cost follows the first priced purchase plan; the cost list has "Choose a cost", priced plans, and accepted purchase records; an unavailable saved cost reads "The selected purchase is unavailable."; a Viewer gets the read-only line. Evidence: `NativeWorkComparisonSpaceTests`, `workComparisonDefaultCost`.
  - [ ] AN-19: open; the pay basis and fix actions of the purchase check lines are a later pass.
- [ ] 3.3 AN-17, AN-22, AN-29 (system surfaces and notifications).
- [ ] 3.4 AN-18, AN-20, AN-21, AN-23, AN-24, AN-25, AN-27, AN-28 (effects, waits,
  patterns, commitments).
- [ ] 3.5 AN-30, AN-32 (month story and equivalents).

## 4. Settings, connections and services

- [ ] 4.1 SE-10 to SE-16, SE-38 (sync, backup, restore, storage full).
- [ ] 4.2 SE-7, SE-19, SE-20, SE-21, SE-23 (automation and connections).
- [ ] 4.3 SE-27 to SE-32, SE-36, SE-37 (setup, spaces, menus, Help, appearance, rows,
  author).

## 5. System surfaces, visuals and iPad

- [ ] 5.1 SY-6, SY-16, SY-24, SY-25, SY-27, SY-28, SY-29, SY-35, SY-36 (glyphs, tracks,
  bars, motion, proposals).
- [ ] 5.2 SY-15, SY-30 (iPad sheets and sidebar).
- [ ] 5.3 SY-17 to SY-23, SY-33, SY-34 (notifications, Siri, trip cover, Live Activity,
  hidden snapshot).
