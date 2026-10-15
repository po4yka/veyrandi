# Tasks

## 1. False positives

- [x] 1.1 Hit region: read `::before` and `::after` boxes from the containing block, with `inset` and `translate`. Red test, green, mutation check, reference row, lock hashes.
- [x] 1.2 Visually hidden text: skip a clipped box of about 1 px in the clipped, text-overlap, and small-text checks.
- [x] 1.3 Floating chrome: no overlap finding for content that scrolls under a tab bar, a toolbar, a docked bar, a sticky composer, or a sticky header.

## 2. Blind spots

- [x] 2.1 Open sheet or dialog: count only the controls inside a modal; report `animating`.
- [x] 2.2 SVG text: measure the rendered size for small-text.
- [x] 2.3 Add the `word-break` check (AS-7).
- [x] 2.4 Add the `bad-value` check for "undefined" and "NaN" (PC-01).

## 3. Real renders

- [x] 3.1 Render the baseline states with the edited script; false positives gone, real findings kept; record the file names.
