# Evidence

Observed on 2026-10-13.

## TDD applicability

The change edits agent guidance and one review script. No app code or product behavior changes, so no production red-to-green cycle applies. The render audit script was built test first.

## Render audit

- Red: `python3 -m unittest tools.tests.test_mockup_review_scripts` failed with 4 failures (no `small-text`, `text-overlap`, `slop-phrase`, or `emoji` findings) before the checks existed. Green: 23 tests passed.
- Mutation: each new check was broken on purpose and restored: the 11 pt floor, the container rule, the ancestor skip, one slop word, the emoji test, and the exclamation test. Each mutation failed at least one test. The ancestor skip first passed its mutation; `test_text_inside_text_is_no_overlap` was added and then failed it.
- Real render: the audit was injected into a scratch copy of `docs/design/mockups/root-screens.html` and run in headless Chrome at these states: Overview, Overview `size=xxL`, Transactions, Transactions `size=xxL`, Planning `lang=ru`, Planning `lang=ru&size=xxL`, Capital, Analytics `mode=dark`, Analytics `lang=ru`, and Settings. The first run found two false positives: the tab bar labels (measured SF 10) as `small-text`, and two amounts on adjacent lines of the summary sentence as `text-overlap` (their 34 pt inline boxes touch by 2 pt; the screenshot shows no collision). The fixes are a tab bar exemption and a minimum overlap of a quarter of the lower box. After the fixes, no state reports a text finding.
- Positive control: in the same page, planted 9 px text with "Effortless", an exclamation mark, an emoji, ™, and ↗, and two colliding spans. Chrome reported `small-text`, `slop-phrase`, `emoji` (not for ™ or ↗), `exclamation`, and `text-overlap`.

## Review

An independent review requested changes. All findings are fixed:

- Major: the App Review sources were overstated. Each rule now cites its own source (3.1.1, 3.1.2(c) with Schedule 2, 5.1.1(i), the subscription guidance). Store screenshots now come from the native app in the Simulator (Guideline 2.3.3), not from mockups.
- Major: `text-overlap` measured element boxes, so a full-width heading collided with a header link. The check now measures the line boxes of the text nodes. New tests cover a block heading, a wrapped span, and a scroll container; mutation of each rule fails a test.
- Major: the category quick test and rubric line 2 scored down structure that DESIGN.md decides (the account hero, the Overview tiles). Both now exempt decided structure.
- Major: the signature storyboard asked for a haptic on each beat; DESIGN.md section 10 plays one for each result. Fixed, and the goal-reached moment is named as decided.
- Minor: the contrast citation (section 11), the `chrome` option now adds to the tab bar exemption, C7 limits are marked as proposals, C5 exempts DESIGN.md names, purchase and store rules are marked as proposed defaults, the slop regex has an end boundary (tests: "Streamlined" reported, "Supercharger" and "Power of attorney" not), the `SubscriptionStoreView` claim is narrowed, the trigger phrase is the same in all files, the critic brief uses plain words, and the motion text matches the file wrapping.

A second review pass confirmed the fixes and found three Minor items, all fixed: the test count above, the render check wording for line boxes, and "-ing" forms of words that end in "e" ("Elevating" was not reported; a test now covers it, and its mutation fails the test).

## Checks

- `python3 -m unittest tools.tests.test_mockup_review_scripts`: 30 tests passed.
- `python3 tools/verify-skills.py`: 44 skills verified.
- `./tools/openspec.sh validate adopt-app-designer-practices --strict`: valid.
- `./tools/check.sh`: 2383 Python tests ran; 2381 passed. Two mockup render tests (`test_mockup_device_chrome` iPad split view, `test_mockup_glass_review` glass states) timed out in headless Chrome while other sessions ran tests in the same checkout. Both read files that this change does not touch. Run alone, both passed (2 tests in 21 s). The other gate steps (lint, workflow audit, secret scan, skill verifier) passed.

## Gaps

- The independent critique procedure and the selling screens reference were not run on a real task. Their first use is the first representative task.
- App Store screenshot sizes and the Apple sources were checked on 2026-10-13. They change; the reference tells the reader to check them again.

## Conflict settlement (2026-10-14)

- Red: `python3 -m unittest tools.tests.test_mockup_review_scripts -k em_dash` failed before the check existed (`test_english_em_dash_is_reported_and_russian_dash_is_not`).
- Green: the full module, 32 tests passed, including `test_em_dash_guard_works_per_element`. Mutation: without the Cyrillic guard, the test failed; restored, it passed.
- Real Chrome, scratch copy of `root-screens.html` with the current audit: no `em-dash` finding in EN overview, transactions, planning, capital, and analytics, or in RU overview, analytics, and planning. A planted EN dash was reported; a planted RU dash and the real RU dashes were not.
- Independent review: REQUEST CHANGES (2 Major, 11 Minor). Fixed: the false "already compliant" claim, the `ios-localization` copy row and checklist, the owner decision paragraph, the separator dot and Trash examples, the §4 dash example, the App Preview line, and the recording stop and frame steps. Not changed: the alternative dash characters (no current use), the DESIGN.md palette table placeholder (owned by `rebuild-color-system`).
- Existing text that breaks the new rules. Other sessions have uncommitted edits in both files, so this change does not edit them:
  - `docs/design/mockups/root-screens.html`: the Period rows join dates with " — " (lines near 21356 and 21391); the "Largest day" tile shows "—" when empty (near 4003); "Save as Planned" (near 13160 and 13540); "Fact Trash" (near 21231).
  - `Sources/VeyrandiUI/Resources/Localizable.xcstrings`: "Difference, Loading, %@." capitalizes "Loading" (used in `DifferenceCardContent+Assembly.swift`).
- `xcrun simctl io` lists `recordVideo` on this Xcode.
