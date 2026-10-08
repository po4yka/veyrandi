# Design

## Context

See proposal.md and specs/summary-card/spec.md. `VeyrandiUI` holds `VeyrandiTypography` and a placeholder `HomeView`; no Overview screen exists yet. The deployment target is iOS 26.0 with Swift 6 strict concurrency; local builds use Xcode 27 and the iOS 27 SDK. Money in `VeyrandiCore` is `Money` (`ExactDecimal` and `Currency`). The owner decisions of 2026-10-07 are in DESIGN.md §1, §2, and §4 and in `docs/iconography.md`.

Facts checked locally on 2026-10-07 (spikes in the session scratchpad, SDK interfaces, font tables):

- Geist digits are proportional by default (advances 449–693 units). Geist has `tnum`, and `Font.custom(...).monospacedDigit()` turns it on: "1111.11" and "8888.88" heroes had the same width.
- Geist has no U+2009, U+202F, or U+2060 glyph; native fallback draws the first two. Its natural line height is 1.30 (hhea 1005 / -295 on 1000 units).
- `Decimal.FormatStyle.Currency` writes the sign as U+002D in en and ru; ru puts U+00A0 before "€" and between digit groups. `Date.IntervalFormatStyle` writes "1 – 24 Sep" (U+2009 around U+2013) in en_GB and "1—24 сент." in ru. `Date.FormatStyle(capitalizationContext: .beginningOfSentence).month(.wide)` writes "October" and "Октябрь".
- `Text + Text` is deprecated in iOS 26. `TextRenderer`, `TextAttribute`, `Text.customAttribute(_:)`, and `Text.Layout` are available. iOS 26 adds `View.lineHeight(_:)` with `.multiple(factor:)`.
- A `Text` with a custom attribute keeps it when it is interpolated into a localized `Text`, also after a positional translation reorders the placeholders; a `TextRenderer` then finds those runs.

## Goals / Non-Goals

Goals: the public views `HeroFigure`, `SummarySentence`, and `DifferenceCard` and the pure content model `DifferenceCardContent` in `VeyrandiUI`; the accepted defaults only (flat chip; category, account, and trip kinds; lead sheet and page card).

Non-goals: the Overview screen, data reads, navigation destinations, the period control, the chart, other surfaces (Planning, Capital, trip, insight), and every mockup proposal (sticker styles, other chip kinds, several chips, other card styles, new hero kinds).

## Decisions

### Public types and the unit-test boundary

The owner gives one value, and the card returns intents. All types are `Sendable` value types.

- `DifferencePeriod`: `start` and `end` (`Date`, inclusive calendar days), `calendar` (it carries the space time zone), and `timing` (`.past`, `.inProgress`, `.future`). The owner computes `timing` from its clock; the card reads no clock.
- `DifferenceSummary`: `period`, `currency` (the reporting `Currency`), `isHidden`, and `phase`: `.loading`, `.failed`, or `.loaded(totals)`. `DifferenceTotals` holds `income` and `expense` (each `nil` or a `Side` with `amount: Money` and `isEstimated`), `largest` (the tied categories with the largest expense, each with id, name, glyph name, color, and amount), and `missingRates` (`nil` or the side, the record count, and the currency codes).
- `DifferenceCardContent(summary:locale:)` derives the state by the precedence of the spec (Loading, Error, Incomplete, Future, Empty, Estimate, Values; Future and Empty need a period without records), the hero (`.value(Money)`, `.hidden(Currency)`, `.stateWord`, `.placeholder`), the caption with its status (Estimate when a shown side is estimated, in the Incomplete state too, which then also offers Conversion basis), the sentence forms with typed values, the chip with its trailing punctuation, the resolving action, the ordered menu intents, and the accessibility label as `String`.
- `SummaryChip`: `kind` (`.category(color)`, `.uncategorized`, `.account`, `.trip`), `name`, and `glyph` (a symbol name or nil). Its pure `style` resolves the bundled glyph (the generic `tag` glyph for a category glyph that is not bundled; `circle-dashed`, `wallet`, and `plane` for the other kinds), the glyph color role (category color or label), and the fill role (category tint or neutral). `SummarySentence(chip:trailing:sentence:)` takes the chip, the punctuation that follows it in the resolved sentence, and a closure that builds the localized `Text` from a chip `Text`; it calls the closure once for the capsule form and once for the plain form. The content model finds `trailing` in its resolved `String` sentence (en "", ru ":"), so a translation that moves the chip keeps the fit rule correct.
- `DifferenceCardIntent`: `openDetail`, `openCategory(id)`, `conversionBasis`, `showAsList`, `hideAmounts`, `showAmounts`, `addTransaction`, `addRate`, `retry`.

The state and form selection lives once, in `DifferenceCardContent`. Swift Testing asserts exact strings, the chip, the action, and the menu order for each state in en_GB and ru_RU. SwiftUI `Text` has no inspection API, so the views only render this value; a view-inspection library would be a new dependency.

### One localized string per sentence

Each sentence form is an enum case with typed values. The accessibility label renders a case with a `LocalizedStringResource` that has its `locale` set and `bundle: .atURL(Bundle.module.bundleURL)`, then `String(localized:)`; `String(localized:locale:bundle:)` does not select the translation by its locale argument (it returned English for ru_RU in a spike). The view renders the same case with `Text(_:bundle:)` and styled `Text` arguments, and the card builds its content with `@Environment(\.locale)`, so the label and the shown text use one language. Both use the same key (for example "You earned %@ and spent %@."), so one String Catalog entry serves both, and a positional translation can reorder the placeholders. The compiled catalog omits English entries whose value equals the key, so a test reads the `Localizable.xcstrings` source (through `#filePath`) and checks that every case key has English and Russian values.

A count (records, categories, currencies) is its own plural phrase with an `Int` argument (`%lld`), for example "%lld records in %@"; the phrase is then a typed `%@` placeholder, and the sentence has no word that agrees with the count (owner decision 2026-10-07). Each phrase key is specific to its sentence, so the Russian translation selects the case ("для 1 операции", "у 3 категорий"). The label head and the caption use explicit keys, one for each shape: value or state word, period, and status; value or state word and period; period and status (hidden); period only (hidden); and Loading with the period. The caption keys put U+00A0 before each separator dot ("Difference\u{00A0}· %1$@\u{00A0}· %2$@"); the status word is a typed placeholder, so Estimate can use the label color. Automatic grammar agreement does not support Russian, so a Russian chip follows a dash or a colon in the nominative case (DESIGN.md §4). `Package.swift` gets `defaultLocalization: "en"`, and `VeyrandiUI/Resources` gets `Localizable.xcstrings`.

### Period text

The period uses `Date.IntervalFormatStyle` with the day and the abbreviated month in the period calendar and time zone; a future month uses the abbreviated month and the year. The month in the Future sentence uses `month(.wide)` with `capitalizationContext: .beginningOfSentence`. The card then replaces U+0020 with U+00A0 and U+2009 with U+202F and puts U+2060 on both sides of the interval dash, so the period never breaks: U+202F alone still allows a break after an en dash (UAX #14 LB12a), and an em dash allows a break on both sides. U+2060 is default-ignorable and draws nothing in Geist. The year is not shown for a past or current range, as in the mockups. A unit test lays out each caption and each sentence that contains the period with Core Text (`CTTypesetterSuggestLineBreak`) at every width from the width of the period to 400 pt, in English and Russian, and asserts that no break falls inside the period and that no line starts with "·" or "—"; below the width of the period, an emergency break is unavoidable. A Core Text spike on 2026-10-07 confirmed the rule in Geist and in the system font: the raw system text and a version with only U+00A0 and U+202F break inside the period, and the Russian one then starts a line with a dash; the version with U+2060 around the dash does not break.

### Inline chip: `TextRenderer` plus `ViewThatFits`

The chip is a `Text` (glyph `Image`, U+00A0, and the name with U+00A0 for spaces and U+2011 for hyphens) in Geist Medium at 0.86 of the sentence size, marked with `.customAttribute(ChipMark())`. Capsule padding is part of the text, because a renderer cannot change layout: a separate `Text("\u{00A0}").kerning(pad)` at each end, with `pad` as a `@ScaledMetric` (about 1.4 pt, which gives about 6 pt with the 4.6 pt NBSP at 19 pt). Kerning on the whole chip would add space after every character. UAX #14 forbids a break before "." and ":", so the punctuation stays with the chip.

`ChipRenderer: TextRenderer` draws, for each line, one continuous rounded rectangle behind the union of the chip runs, intersected with the line bounds so that it is never taller than the line, and then draws the line. It draws no capsule when chip runs occur on more than one line. `displayPadding` stays zero; a nonzero value made the drawn line wider than the measured one and clipped the period. `draw` runs several times per layout and keeps no state. Layout stays native: wrapping, bidi, and the accessibility text do not change.

The fit rule selects the variant before layout, because the plain form is other text (breakable spaces, the sentence font, the glyph joined to the first word with U+00A0). `ViewThatFits(in: .horizontal)` holds the capsule sentence and then the plain sentence. The capsule sentence sits in `ChipFitLayout`, a two-subview `Layout` that answers the ideal-size query (`proposal.width == nil`) with the width of a hidden, fixed-size probe (the chip and its punctuation) and otherwise sizes the sentence normally. So `ViewThatFits` picks the capsule form exactly when the chip and its punctuation fit on one line, in one pass with no state. A spike showed the capsule form at 300 and 340 pt and the plain form at 150 pt, in English and in Russian at AX2.

Fill: a category capsule mixes the category color into the surface at 14% in the light appearance and 22% in the dark appearance (the mockup values); an account or trip capsule uses the system tertiary fill, and its glyph uses the label color.

Alternatives: measure both widths with `onGeometryChange` and pick in a second pass (state and a layout round trip); `AttributedString.backgroundColor` (square corners, no inset); an `ImageRenderer` image in the text (no Dynamic Type update, stale colors, no text for VoiceOver); a `UITextView` with `NSTextAttachmentViewProvider` (a UIKit bridge, a sizing round trip, and a second text system); a flow `Layout` of word views (breaks localization, line breaking, and the single accessibility element). The iOS 27 SDK has no API for inline views in `Text`.

### Chip glyph is a custom symbol

Owner decision 2026-10-07: each selected Lucide icon becomes a custom symbol template (`.symbolset`) in `VeyrandiUI/Resources/Symbols.xcassets`, loaded with `Image(_:bundle: .module)`. Only symbol images scale and align with text inside `Text`. Categories are user-defined, and no product document lists default categories, so the first set is the nine category glyphs of the mockups (house, shopping-basket, utensils, bus, calendar-sync, heart-pulse, receipt-text, plane, circle-dashed for Uncategorized), wallet for an account, and tag as the generic glyph for a category glyph name that is not bundled. The complete Lucide license ships as `Sources/VeyrandiUI/Resources/Lucide-LICENSE.txt`; the source revision, each file, and each local change go into a new "Imported assets" table in `docs/iconography.md`, as that document requires.

### Hero figure from the formatter's attributed output

`HeroFigure.parts(for:locale:)` returns an `AttributedString` whose runs carry a `HeroRole` attribute (`.figure` or `.symbol`); the view maps the roles to fonts and colors, and tests assert the characters and the roles. It formats with `Decimal.FormatStyle.Currency(code:locale:).sign(strategy: .always(showZero: false)).attributed` (plain `.always()` also puts "+" on zero). The `.currency` run and the unattributed U+00A0 next to it get `.symbol` (Geist Medium at 0.58, caption color). Every other run gets `.figure` (Geist Bold with `.monospacedDigit()`): digits, both separators, and the sign; the decimal separator run has no `numberPart`, so the rule keys on `.currency` only. A U+002D sign becomes U+2212 (owner decision 2026-10-07). The locale keeps its order, including a sign after the symbol (nl_NL "€ -1.234,56"). Hidden mode receives the currency only, formats a zero to get the locale order, drops the sign, and puts "••••" in place of the number runs; `.redacted(reason: .privacy)` is not used, because it also hides the symbol. `ExactDecimal` gives the `Decimal` through its canonical string; no floating point touches the value.

The view is one `Text(AttributedString)`, so the runs share the baseline, and `.lineLimit(1)` with `.minimumScaleFactor(0.3)` scales all runs by one factor; a higher floor, such as 0.9, truncates instead.

### Styles and sizes

`VeyrandiTypography.Specification` gains `size` (nil for a system style), so tests can assert sizes. Display styles: `heroLead` (Geist Bold 48, Large Title), `hero` (34, Large Title), `summary` (Geist SemiBold 22, Title 2), `summaryCard` (20, Title 3), `summaryChip` (Geist Medium 19, Title 2), and `summaryCardChip` (17, Title 3); the chip styles are 0.86 of their sentence. A state word uses the system font, semibold, in the Title style on a lead sheet and the Title 2 style on a page card (the mockup draws 28 and 24 pt). The sentence uses `.lineHeight(.multiple(factor: 1.2))` (DESIGN.md §4); Geist alone gives 1.30. The hero follows the Large Title curve (about 73 pt at AX3, where the mockup shows 64) and shrinks to fit.

### Card structure and intents

`DifferenceCard(content:surface:onIntent:)` is a `VStack`: on a page card, the block header ("Cash flow" and a chevron) as a `Button`; then the region; then the optional resolving action as a capsule `Button`. The region is a `Button` with a plain style and a pressed overlay (no scale), `.accessibilityLabel(content.accessibilityLabel)` on the `Button` itself (a `Button` is already one element; `.accessibilityElement(children: .ignore)` wraps it in a second element without the button trait, as the Simulator check of task 6.4 found), `.accessibilityActions` from `content.menuIntents`, and a `.contextMenu` with the same list. The header and the resolving action are siblings, so each is its own VoiceOver stop. Every route calls `onIntent` once; the owner navigates or changes data. The card keeps no state. Loading draws static rounded placeholders in the sheet fill.

### Motion

The card adds no `.animation(_:value:)`; it animates only inside the owner's transaction, so the first view, a tab return, a space change, and loading to values change at once.

- Hero: `.contentTransition(.numericText(value:))`; the `Double` is only the direction hint, and the text comes from the `Decimal` format. The roll covers the span from the first to the last changed glyph. A change of the sign, the currency, the hero kind, or the hidden flag changes `.id` with an opacity transition, because a sign change shifts the layout.
- Text: the same forms with new values use `.contentTransition(.numericText())`, so the unchanged words do not move. A change of a form, the chip, or the state changes `.id` with an opacity transition; identical glyphs in the same place stay visually static during that crossfade.
- Hide and show: `.transaction(value: isHidden)` sets `animation = nil` on hide, so the values leave at once and a running show stops; on show it sets a 0.2 s ease-in opacity animation only when Reduce Motion is off, and the hero uses `.identity` in place of the roll. A child transaction modifier runs after the root one, so this closure checks Reduce Motion itself.
- Reduce Motion: the card root reads `accessibilityReduceMotion` and sets `animation = nil` in every transaction, so every change shows the final value at once. No Apple source says that `numericText` follows Reduce Motion by itself.

### Accessibility and intent test

`VeyrandiSnapshotTests` hosts the card in a `UIHostingController` in a key `UIWindow` and reads the UIKit accessibility tree in-process, as AccessibilitySnapshot does. The test asserts the element order, the region label, the custom action names, and the separate header and action elements; it activates the region, the resolving action, and each custom action, and asserts one matching intent each. If SwiftUI does not expose the tree in the test process, this check falls back to the manual VoiceOver check of task 6.4, and evidence.md records the reason.

## Risks / Trade-offs

- [Each sentence form has a `Text` and a `String` rendering] → One enum owns the selection; a test checks that every key exists in both languages; the label tests cover the strings, and the snapshots cover the styled text.
- [The renderer padding depends on font metrics] → The kerning comes from Geist metrics; snapshots at L, xxL, and AX3 catch drift.
- [`ViewThatFits` and the probe are layout details that unit tests cannot reach] → Snapshots cover the capsule and plain forms at 335 and 400 pt content width and at AX3.
- [VoiceOver speech of "+€2,031.78" and of U+2212 is not documented] → The manual VoiceOver check listens to the label; if the sign or the currency is not spoken clearly, the label uses `.presentation(.fullName)` and a localized sign word.
- [Motion, Reduce Motion, and VoiceOver speech need a running app] → Check them manually in an Xcode Preview with test controls and in the Simulator, and record the results; the Overview screen change adds the XCUITest.
- [`ChipFitLayout` answers every ideal-size query with the chip width] → A parent that asks for the ideal width (`fixedSize()`, a horizontal `ScrollView`) wraps the sentence to the chip width. The card sits in a fixed-width column, so this does not occur there; a surface that needs an ideal width replaces `ViewThatFits` with one layout that holds the capsule, plain, and probe subviews.
- [Core Text can treat the leading U+00A0 pad as hanging whitespace in a window of about 5 pt] → The renderer then draws no capsule for that one width. The snapshots do not show it; if a render shows it, ignore whitespace-only runs when the renderer counts chip lines.
- [`numericText` may not animate text drawn by a custom `TextRenderer`] → Task 6.4 checks the roll of the capsule form.
- [Snapshot baselines are new for two Xcode profiles] → Record candidates, inspect every image, then pass comparison mode; recording is not acceptance.

## TDD applicability

TDD applies to `DifferenceCardContent`, `SummaryChip.style`, `HeroFigure.parts(for:locale:)`, the hero width, the period line breaks, the typography specification, the glyph resources, and the accessibility and intent test, each through its public boundary. API stubs come first (`DifferencePeriod`, `DifferenceSummary`, `DifferenceTotals`, `DifferenceCardContent`, `DifferenceCardIntent`, `HeroRole`, `HeroFigure` with `parts(for:locale:)`, `SummaryChip` with `style`, `SummarySentence`, `DifferenceCard`, `DifferenceCardSurface`, and `VeyrandiTypography.Specification.size`), so each red result is an assertion failure and not a compile error. Appearance has no red/green cycle: snapshot candidates are inspected against the spec and then compared.

## Sources

- [TextRenderer](https://developer.apple.com/documentation/swiftui/textrenderer), [Text.Layout.Run](https://developer.apple.com/documentation/swiftui/text/layout/run), [customAttribute(_:)](https://developer.apple.com/documentation/swiftui/text/customattribute(_:)), [WWDC24 10151: Create custom visual effects with SwiftUI](https://developer.apple.com/videos/play/wwdc2024/10151/)
- [Text + Text deprecation](https://developer.apple.com/documentation/swiftui/text/+(_:_:)), [Text.kerning(_:)](https://developer.apple.com/documentation/swiftui/text/kerning(_:)), [ViewThatFits](https://developer.apple.com/documentation/swiftui/viewthatfits), [WWDC22 10056: Compose custom layouts with SwiftUI](https://developer.apple.com/videos/play/wwdc2022/10056/)
- [UAX #14 line breaking](https://www.unicode.org/reports/tr14/), [WWDC25 280: Code-along: cook up a rich text experience](https://developer.apple.com/videos/play/wwdc2025/280/)
- [Decimal.FormatStyle.Currency.attributed](https://developer.apple.com/documentation/foundation/decimal/formatstyle/currency/attributed), [NumberFormatAttributes.SymbolAttribute.Symbol](https://developer.apple.com/documentation/foundation/attributescopes/foundationattributes/numberformatattributes/symbolattribute/symbol), [Font.monospacedDigit()](https://developer.apple.com/documentation/swiftui/font/monospaceddigit()), [minimumScaleFactor(_:)](https://developer.apple.com/documentation/swiftui/view/minimumscalefactor(_:))
- [ContentTransition.numericText(value:)](https://developer.apple.com/documentation/swiftui/contenttransition/numerictext(value:)), [accessibilityReduceMotion](https://developer.apple.com/documentation/swiftui/environmentvalues/accessibilityreducemotion), [Reduced Motion evaluation criteria](https://developer.apple.com/help/app-store-connect/manage-app-accessibility/reduced-motion-evaluation-criteria), [privacySensitive(_:)](https://developer.apple.com/documentation/swiftui/view/privacysensitive(_:))
- [AccessibilityChildBehavior](https://developer.apple.com/documentation/swiftui/accessibilitychildbehavior), [accessibilityAction(named:_:)](https://developer.apple.com/documentation/swiftui/view/accessibilityaction(named:_:)), [String Catalog plurals](https://developer.apple.com/documentation/xcode/localizing-and-varying-text-with-a-string-catalog), [InflectionRule](https://developer.apple.com/documentation/foundation/inflectionrule), [AccessibilitySnapshot (in-process tree parsing)](https://github.com/cashapp/AccessibilitySnapshot)
- Practitioner examples of a capsule behind tagged runs: [Alexander Weiß](https://alexanderweiss.dev/blog/2024-06-24-using-textrenderer-to-create-highlighted-text), [Fatbobman](https://fatbobman.com/en/posts/mixing_text_and_graphics_with_text_in_swiftui/)
