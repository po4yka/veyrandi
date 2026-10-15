# Apply design decisions of 2026-10-15

## Why

The owner decided six open items of the design audit on 2026-10-15: the work-time qualifier (12), the planned-row caption (13), the iPad account page (11), the card height when amounts are hidden (9), the row menu height (10), and the widget catalog tile of a tracked service (8). DESIGN.md, the root mockup, the calendar and widget mockups, and their tests still state the earlier text or an open decision. DESIGN.md also has about 67 sentences longer than 25 words (round 1 finding DM-24, partial).

## What Changes

- Replace the qualifier "A money comparison, not time lost" and "An earnings comparison, not time lost" with "Shown in money terms" (EN and RU) in DESIGN.md, the root mockup, the purchase decision documents, and the tests.
- Show one caption above each planned-payment list and the category only in each planned row; the accessible label still says planned and not paid.
- Show records and a trailing balance-history column on the iPad account page at about 1100 pt and wider.
- Record the card height animation with the settle curve when amounts are hidden; animate it in the root mockup.
- Record that the row menu is the native Menu with system row height; draw 42 pt rows in the mockup.
- Record that a widget catalog tile of a tracked service reads "Added" and opens that subscription.
- Shorten the DESIGN.md sentences longer than 25 words without changing their meaning.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. These are owner decisions on the design contract and the offline mockups. No production behavior changes; skip_specs applies.

## Impact

DESIGN.md, docs/design/decision-log.md, docs/purchase-decisions/*.md (qualifier only), the root, calendar, and widget mockups with their handoffs, and the tests that hold the old text. No Swift code, dependency, or data format changes. Another lane edits the same two mockups for other findings; edits here stay local to these tasks.
