# Tasks

## 1. Contract and documentation

- [x] 1.1 Validate the proposal, the `summary-card` delta, and the design with `./tools/openspec.sh validate add-summary-card --strict --no-interactive`.
- [x] 1.2 Record the owner decisions of 2026-10-07 in DESIGN.md §1, §2, and §4, `docs/iconography.md`, and `docs/design/index.html`; apply them and the review findings to the five mockups; `python3 -m unittest discover -s tools/tests` passes, and a browser check of the changed boards is recorded in `evidence.md`.

## 2. Setup

- [x] 2.1 Add the `VeyrandiCardTests` Swift Testing target for `VeyrandiUI` to `Package.swift`, `project.yml`, the `unit` lane of `tools/test-ios.sh`, and `docs/testing.md`; add `defaultLocalization: "en"`, an empty `Localizable.xcstrings`, and an empty `Symbols.xcassets` to `VeyrandiUI`; regenerate the project; `swift build --build-tests` passes.
- [x] 2.2 Add API stubs with no behavior: `DifferencePeriod`, `DifferenceSummary`, `DifferenceTotals`, `DifferenceCardContent`, `DifferenceCardIntent`, `HeroRole`, `HeroFigure` with `parts(for:locale:)`, `SummaryChip` with `style`, `SummarySentence`, `DifferenceCard`, `DifferenceCardSurface`, and `VeyrandiTypography.Specification.size`; `swift build --build-tests` passes, so that later tests compile and fail on assertions.

## 3. Hero figure

- [x] 3.1 Add tests for `HeroFigure.parts(for:locale:)`: "+€2,031.78" (en_GB), "−412,33" + U+00A0 + "€" with U+2212 (ru_RU), "€0.00" with no sign, the symbol run with the `.symbol` role and every other run with `.figure`, and the hidden parts "€••••" and "••••" + U+00A0 + "€" with no sign; observe the assertion failures.
- [x] 3.2 Implement the parts from `Money` with the attributed currency format; observe the tests pass.
- [x] 3.3 Add a test that renders heroes for 1111.11 and 8888.88 EUR with `ImageRenderer` and asserts equal, nonzero widths; observe the failure against the stub view.
- [x] 3.4 Implement the `HeroFigure` view (fonts by role, tabular digits, one line, scale factor 0.3); observe the test pass.

## 4. Content model and chip

- [x] 4.1 Add tests for the Values state in English: the two-sentence text with the Housing chip and its empty trailing punctuation, the caption, the hero, no resolving action, the menu order, and the accessibility label of the spec scenario; observe the assertion failures.
- [x] 4.2 Implement the state derivation, the Values forms, the label and caption heads, and their English catalog entries; observe the tests pass.
- [x] 4.3 Add tests for the eight income and expense forms (exact, estimated, and none) and the Estimate state (caption word, Conversion basis in the menu); observe the failures.
- [x] 4.4 Implement the forms and the Estimate state; observe the tests pass.
- [x] 4.5 Add tests for two tied categories and three tied categories (no chip, names or count phrase, no Open action) and for Uncategorized as the largest share (Open Uncategorized); observe the failures.
- [x] 4.6 Implement the tie forms and the Uncategorized chip; observe the tests pass.
- [x] 4.7 Add tests for the Incomplete state: each incomplete side, one and two currencies, the English plural phrase for 1, 3, and 5 records, an estimated complete side (status Estimate and Conversion basis), the Add rate action, and the menu; observe the failures.
- [x] 4.8 Implement the Incomplete forms and the plural phrases; observe the tests pass.
- [x] 4.9 Add tests for the Empty, Future, Error, and Loading states (hero word, text, action, menu, label with the period, no caption status) and for the precedence (loading of a future month shows Loading; a future month with a record shows Values); observe the failures.
- [x] 4.10 Implement these states and the precedence; observe the tests pass.
- [x] 4.11 Add tests for hidden mode over every state: no amount, sign, direction word, or chip in the text, the label, or the menu; Incomplete keeps its state word and Add rate; the menu is Open Cash flow and Show amounts; observe the failures.
- [x] 4.12 Implement hidden mode; observe the tests pass.
- [x] 4.13 Add tests for `SummaryChip.style` (category tint and color glyph; neutral fill and label-color glyph for Uncategorized, an account, and a trip; `tag` for a category glyph that is not bundled); observe the failures.
- [x] 4.14 Implement `SummaryChip.style`; observe the tests pass.
- [x] 4.15 Add tests for the period text (U+00A0, U+202F, and U+2060 in place; month and year for a future month; "Октябрь" at a sentence start), the Core Text line-break test of the design for the captions and sentences in English and Russian, the Russian forms of the spec tables (including "Больше всего" + U+00A0 + "—", "для 1 операции", "для 3 операций", "для 5 операций", "у 3 категорий", and the trailing ":" of the Russian chip), and the catalog test that every sentence key has English and Russian values in the `.xcstrings` source; observe the failures.
- [x] 4.16 Implement the period formatting and add the Russian translations and plural variations; observe the tests pass.

## 5. Styles and glyphs

- [x] 5.1 Update the typography tests with sizes for `heroLead` (Geist Bold 48, Large Title), `hero` (34), `heroLeadSymbol` (Geist Medium 28, Large Title), `heroSymbol` (20), `summary` (Geist SemiBold 22, Title 2), `summaryCard` (20, Title 3), `summaryChip` (Geist Medium 19, Title 2), `summaryCardChip` (17, Title 3), the state words `stateWordLead` (system semibold, Title) and `stateWord` (system semibold, Title 2), and `cardCaption` (system, Subheadline); observe the failures; implement; observe the tests pass. The hero view of task 3.4 uses these styles, so this task runs before 3.3.
- [x] 5.2 Add a test that the eleven glyphs of the design (house, shopping-basket, utensils, bus, calendar-sync, heart-pulse, receipt-text, plane, circle-dashed, wallet, tag) load from `VeyrandiUI` as symbol images; observe the failure.
- [x] 5.3 Convert the eleven Lucide icons into custom symbol templates in `Symbols.xcassets`; add `Sources/VeyrandiUI/Resources/Lucide-LICENSE.txt` and an "Imported assets" table (files, source revision, local changes) to `docs/iconography.md`; observe the test pass.

## 6. Views

- [x] 6.1 Add the accessibility and intent test of the design (hosted card: element order, region label, custom action names, header and action as separate elements, one intent for each activation); observe the failure against the stub card. Outcome: the test was removed in 6.2 by the fallback of the design (see evidence.md), and task 6.4 covers its checks.
- [x] 6.2 Implement `SummarySentence` (`ChipRenderer`, `ChipFitLayout`, `ViewThatFits`, fills, glyph fallback) and `DifferenceCard` (surfaces, header, region, resolving action, context menu, accessibility actions, intents, motion rules, loading placeholders) with previews; observe the test of 6.1 pass, or record the fallback to 6.4 with its reason; `./tools/build.sh` passes.
- [x] 6.3 Add snapshot tests for Values (en, light, lead sheet), Values (ru), the long name at 335 pt (plain form) and 400 pt (capsule form) content width, AX3 (capsule on its own line), Estimate, Incomplete, Error, Hidden, the page card (dark), Uncategorized, a `SummarySentence` with an account chip, and the 9876543.21 EUR hero at AX3; observe the missing-reference failure, record candidates for both profiles, inspect every image against the spec, and pass comparison mode.
- [x] 6.4 In a preview with test controls and in the Simulator, check the digit roll on a value change, the crossfade on a sign or state change, the immediate hide and the 0.2 s show, Reduce Motion (including show), and VoiceOver speech of the label; record the results and any unrun check in `evidence.md`. Outcome: the checks ran in a temporary Simulator harness with test controls instead of a preview; they found and fixed two accessibility defects; VoiceOver speech did not run, because the Simulator has no VoiceOver (see evidence.md).

## 7. Completion

- [x] 7.1 Update the style lists in DESIGN.md §2 and `docs/typography.md` to the implemented styles, the test lanes in `docs/testing.md`, and the Difference card row of `docs/design/mockups/README.md`; review the text and run `git diff --check`.
- [x] 7.2 Run `./tools/check.sh`, `./tools/analyze.sh`, `./tools/build.sh`, and the full Simulator gate `./tools/test-ios.sh`, because the new test target changes the app graph; record the commands and results in `evidence.md`.
