# Evidence

TDD applies at the template boundary (Node VM and headless Chrome tests in `tools/tests/test_mockup_design_audit_p2_catalogs.py` and `tools/tests/test_mockup_card_catalogs_audit.py`). Layout-only defects are checked with the render harness; the render file names are in `.local-output/fix-catalogs/` (ignored by git). VoiceOver, native rendering, and device checks are not run.

## 1.3 Estimate marks and the connector (CC-10, owner decisions 4 and 5)

- Red: `EstimateMarkTests` run against the catalogs of e7c1c352 (copied to `.local-output/fix-catalogs/orig/`): 255 failing subtests (no ≈, "estimated" in sentences, no colon).
- Green: `python3 -m unittest discover -s tools/tests -p 'test_mockup_card_catalogs_audit.py' -k EstimateMarkTests`: 4 tests pass. They draw every board of both catalogs in EN and RU in the Node VM and check each figure of the estimated Expense and Difference for ≈, the word Estimate at most once, no "estimated", and the colon connector.
- Regression: `test_mockup_design_audit_p2_catalogs.py` classes CurrentDecisionStateTests, SystemSurfacePrivacyTests, StoryPageClaimTests: 9 tests pass.
- Render: `.local-output/fix-catalogs/dc-a2.png` (RU) shows the colon beside the capsule. The capsule edge is not visible yet (CC-09).

## 1.1 Lead header and root default board (CC-01, CC-04)

- Red: `LeadHeaderTests` on the original files: the header had no stepper or space button; at AX3 no board had a control under the title.
- Green: `-k LeadHeaderTests`: 3 tests pass (34 pt title, Personal or Личное as a 44 pt control, stepper labels, disabled next button, first caption "Difference · 1–24 Sep · in progress · Estimate", control below the title on every AX3 board).
- Render: `dc-b1.png` (light, L) and `dc-b2.png` (dark, xxL and AX3).
- Also green: ColorTokenTests `test_tint_text_keeps_a_non_color_cue`, `test_the_contrast_gate_passes`, `test_the_generated_region_is_current_and_the_removed_tokens_are_gone`.

## 1.2 Planning and Capital like the root (CC-02, CC-11) and the fixture block (CC-03, part 1)

- Red: `PlanningAndCapitalRootFormTests` on the catalogs of e7c1c352: 17 failing subtests; `SharedFixtureTests`: 4 errors (no fixture block).
- Green: `-k PlanningAndCapitalRootFormTests` (4 tests) and `-k SharedFixtureTests` (4 tests). `SharedFixtureTests` evaluates `FIXTURE_INPUT`, `TP`, and `PL_MERCHANTS` of root-screens.html in Node and derives income, expense, categories, expense by account, rent plus utilities, the converted record, the budget (limit, spent, remaining, even pace, the envelope most over), the upcoming items, the subscriptions, the net worth, the growth, the trip, and the goal with Decimal.
- Render: `uc-c1.png` (Planning over the limit, Planning ahead of pace, Capital default, Capital Incomplete).
- Deviation from the brief: the brief says Rent is EUR 752.50. The root ledger has Rent 702.00 (1 Sep and the planned 1 Oct) and Utilities 50.50; the Housing category is 752.50. The fixture follows the root: Rent 702.00, Housing 752.50.
- Gates: `token-matrix.py --gate` for both catalogs: 0 failures; `color_tokens.py --check --gate` passes.

## 1.4 One fixture behind every board (CC-03, part 2)

- Red: `BoardsMatchTheFixtureTests` on the catalogs of e7c1c352 (copied to `.local-output/fix-catalogs/orig/`).
- Green: `-k BoardsMatchTheFixtureTests`: 8 tests. They draw every board of both catalogs in English and Russian (Node VM, real `board()`), and check that no board or note restates a stale value (Lisbon, Streamly, Main card, Home, 620.00, 15.99, 24,318.50, 48,210.55, 22–28 Sep, 6–12 Oct, and so on), that every Rent amount is 702.00, every subscription amount is the root amount, every trip board has the dates 3–9 Oct and the plan 900.00, every board header names the Personal space, every net worth board shows the root net worth with its assets and liabilities, every limit is 400.00 (except the sync conflict), and the goal is the Emergency fund.
- Scenario boards keep their own values (the trip on day 3 of 7, a budget on pace, a goal that is behind) and carry "scenario" in their sub title.
- Also changed with this fixture: the AI change preview uses records of the root ledger (Vela 9 Sep and 13 Sep, Kalia 22 Sep, Bank fees 12 Sep) and the root category totals; the agenda uses the root Upcoming items; the entity pages use the root rent, utilities, and subscriptions.

## 2.1 Ranges (CC-05)

- Red: `RangeBreakTests` on the catalogs of e7c1c352: 92 boards with a breakable range. Green: 1 test; every digit-dash-digit of every board in EN and RU has U+2060 after the dash.
- Render: `dc-e1.png` (AX3): "1–24 Sep" stays on one line.

## 2.2 Russian month labels (CC-06, CC-07)

- Red: `RussianMonthTests` on the catalogs of e7c1c352: 125 failing subtests. Green: 2 tests (the stepper of the first board, the Aug and Oct boards of difference-card, and no capitalized abbreviation in any Russian board). The expected strings come from `toLocaleDateString('ru-RU')` in Node.

## 2.3 Entity row targets (CC-08)

- Red: `EntityRowTargetTests` (headless Chrome, 26 rows): minimum height 34. Green: minimum 44. Render: `uc-f1.png`.
- The 34 pt row of DESIGN.md is the widget row; an app row is a control and keeps a 44 pt target.
- Not changed: the 24 pt `info` glyph buttons of the Planning and Capital captions keep a 44 pt hit region with `::after`, as the root does; the render audit does not read that region (see the audit false positives).

## 2.4 Sticker capsule edge (CC-09)

- Red: `StickerPillEdgeTests` (headless Chrome, light and dark): no box shadow on the four capsule styles. Green: an inset 0.5 pt hairline in `--sep`; edge against the ground 1.67 (light) and 1.66 (dark), against the pill 1.43 and 1.23 or more.
- Render: `dc-g1.png` (RU light) and `dc-g2.png` (dark).

## 2.6b Chip baselines (CC-19)

- Red: `ChipBaselineTests` (headless Chrome): offsets flat -2.2, sticker, tile, stack, and disc -0.75, outline +1.13 pt. Green: all eight style boards and the kind boards are within 0.6 pt of the sentence baseline (the style boards read 0).
- Render: `dc-h1.png` (flat, sticker, outline, tag).

## 2.6a Lari sign (CC-18)

- Red: `LariSignTests`: bare lari signs in the GEL and rate boards. Green: 2 tests (every sign is a `.lari` span; the span uses the system font and a gap of at least 0.06 em). Render: `dc-i1.png`.

## 3.4 Decided boards only (CC-17)

- Red: `ShowDecidedTests` (headless Chrome): no Boards group in the panel. Green: with `show=decided` no board carries Open, Proposal, or Not accepted, no group is empty, the boards drop from the full count, the address ends with `&show=decided`; the default address has no `show` key. Both catalogs.

## 3.3 Counterexample (CC-16) and copy rules (owner decision 7)

- Red: `CounterexampleTests` (headless Chrome): the board had no counter class, no tag, and full opacity. Green: class `counter`, tag Not allowed, lead opacity 0.45, the stamp "Not allowed" in the review color.
- `CopyRulesTests` (Node, every board in EN and RU, drawn and VoiceOver text): no exclamation mark, no emoji, no em dash in English, no Title Case form of the fixed English names, and no "transaction"; the counterexample is exempt. This test is a guard: it passed when added, because the boards were already clean. The stale source text "Add transaction" of card-use-cases (used by no board) now reads "Add a record".

## 2.5 Title mark with a long name (CC-15)

- Red: `TitleMarkTests` (headless Chrome): the long category chip of the page title had the plain form (no tile). Green: the title chip keeps the sticker form for the short and the long name, stays inside the card, and the long name wraps to two lines. Renders: `uc-k1.png` (before), `uc-k2.png` (after).

## 3.2 Notifications and Siri (CC-13, CC-14)

- Red: `NotificationAndSiriTests` on the previous commit: 14 failing subtests (title repeated in the body, the vault glyph on a black tile, the stack reading the title behind). Green: 5 tests. Render: `uc-l1.png` (before), `uc-l2.png` (after).

## 3.1 Hidden and empty sentences (CC-12)

- Red: `HiddenAndEmptySentenceTests`: 22 failing subtests (fragments before "Amounts are hidden.", state words repeated, a second No budget board, the target twice). Green: 4 tests.
- Partly declined: the Incomplete sentence "The expense is incomplete: no current rate for 1 record in GEL." repeats the hero word Incomplete, but DESIGN.md section 4 and the summary-card spec fix its text, so it is unchanged and the repetition test skips the Incomplete hero. The root Capital sentence ("Your net worth is incomplete: ...") is the root text.

## 3.5 Percents (owner decision 3)

- Red: `PercentRuleTests` (the detail of each percent board lacked the exact ratio with two decimals). Green: 3 tests. Each whole percent (55, 60, 13, 56, 67) and each two-decimal ratio (54.60, 60.00, 13.35, 56.00, 66.65) is derived again with Decimal and compared with the drawn text, the VoiceOver text, and the review text of the board. The boards take their percent from the ratio in code (integer cents, half up), so a literal cannot drift.

## 4.1 Close

- `python3 -m unittest discover -s tools/tests -p 'test_mockup_card_catalogs_audit.py'` (48 tests, on a snapshot of the commit before the last two test commits): 46 passed; the two failures were the word joiner in the header caption check, fixed in 2662faa0 and rerun alone: passed.
- Render audit with the updated `render-audit.js` of main (the new bad-value and word-break checks), one board per render, 42 renders (both catalogs, EN and RU, light and dark, L and AX3, Slate and Graphite): no bad-value, no word-break, no overlap, no clipped text. Two findings remain: `small-text` for the 10.9 pt initial of a person chip in the Seven filters board (a decorative, aria-hidden mark, the same chip as the root; not part of CC-01 to CC-20) and `exclamation` in the counterexample board (intended). The catalogs have no sheet or dialog state, so `motion=reduced` is not needed. The summary is in `.local-output/fix-catalogs/audit-summary.txt`.
- `python3 tools/color_tokens.py --check --gate`: exit 0. `token-matrix.py --gate --fail-only` for both catalogs: 0 failures. `./tools/openspec.sh validate fix-design-audit-card-catalogs --strict`: valid. `git diff --check` over the change: clean.
- `python3 tools/run-python-tests.py` on the final commit: 2467 tests in 155 workers, 2 failed workers. Both were headless Chrome 120 s timeouts under load from other lanes (`LeadHeaderTests.test_the_header_control_moves_under_the_title_at_ax3` for card-use-cases.html, and `test_mockup_tab_bar.TabBarMotionTests.test_travelling_lens_is_the_capsule`). Each passed when rerun alone (17 s and 2 s).
- Not run: VoiceOver, native rendering, device checks, Simulator lanes (no native code changed).

## Declined findings

- CC-20 (the card height changes by about 50 pt when amounts are hidden): declined. The hidden sentence is a different, shorter sentence by the owner decision of 2026-10-06 (DESIGN.md section 4), so the card is shorter by the missing lines (28 pt on the Overview lead, 115 pt on Planning, which also drops the figures row and the action). Reserving the height would add blank space that carries no content, and the catalogs have no chart whose tracks would keep the height, as the root screens do. Whether the native card animates the change or keeps its height is a motion decision (DESIGN.md section 10). Hand-off below.

## Hand-offs

- `DESIGN.md` section 10 (motion) and section 4 (hidden variant): state whether a card keeps its height or animates the change when amounts are hidden (CC-20); the catalogs show the final states only.
- `docs/design/README.md` (shared review state) and `docs/design/index.html`: the card catalogs have a new review key `show` (`all` default, `decided`). Add it to the key table of the README next to `chips`, `lead`, `card`, and `width` on the card catalogs.
