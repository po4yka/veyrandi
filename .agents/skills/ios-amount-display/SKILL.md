---
name: ios-amount-display
description: Show, enter, hide, and test money amounts in Veyrandi SwiftUI views, including exact formatting from Money, locale and currency order, signs, zero and unavailable values, multiple currencies, percents, hidden mode, and amount input. Use when a view shows or accepts an amount or a percent of money.
---

# Amounts in Veyrandi

This skill turns the amount rules into SwiftUI code and tests. It does not own the
rules. When a rule here and its owner differ, the owner is correct: report the
difference.

| Rule | Owner |
| --- | --- |
| Hero figure: Geist Bold, tabular digits, symbol at 0.58, one line, U+2212 sign | DESIGN.md section 2, `docs/specs/summary-card.md` |
| Exact values; whole units only on a compact surface with an exact accessible value; minor units, zero, large values, shrink floor, symbol or code | DESIGN.md section 2, Number display (owner decision 2026-10-05) |
| Estimates: "≈" and a no-break space before each estimated or converted figure; the word Estimate once, in the hero caption | DESIGN.md section 2, Number display (owner decision 2026-10-14) |
| Sign and color by record type | DESIGN.md section 6 |
| Percent precision (whole on compact surfaces, two decimals in full views, spoken equals shown) and the Russian percent space | DESIGN.md section 4 (owner decisions 2026-10-11 and 2026-10-14) |
| Hidden mode: no amount, sign, direction word, or one-sign chart part | DESIGN.md sections 2 and 12, [ios-privacy](../ios-privacy/SKILL.md) |
| Locale and currency are independent; ISO codes disambiguate; locale-aware input | `docs/features/experience/f-083-locale-calendar-currency.md`, `docs/journeys/experience/j-047-locale-accessibility-and-events.md` |
| Arithmetic, conversion, and the one rounding step | `docs/numerical-contracts.md` |
| Aligned digits in financial columns | `docs/typography.md` |
| Spoken amounts | [ios-accessibility patterns](../ios-accessibility/references/swiftui-patterns.md#amounts) |

Chart labels and axes: [ios-charts](../ios-charts/SKILL.md). Sentences with
amounts, plurals, and translations: [ios-localization](../ios-localization/SKILL.md).
This skill covers money and percents of money only. Dates, counts, and other plain
numbers are not in its scope: use [ios-localization](../ios-localization/SKILL.md).

## Data path

- An amount is a `Money`: an `ExactDecimal` and a `Currency`. `Currency.minorUnits`
  comes from the pinned catalog, not from the locale.
- A view gets a final `Money`. A value that is not final, such as an
  `ExactRational` share or a converted total, is quantized in the domain with
  `DecimalQuantization`. The view does not round.
- Format `money.amount.decimalValue`, which is a `Decimal`. Do not convert an amount
  to `Double` or `Float` for text, sorting, or comparison. Chart geometry and the
  `.contentTransition(.numericText(value:))` animation hint need a `Double`; get it
  only from `NativeChartValue` in `Sources/VeyrandiUI/DesignSystem`, the one UI adapter
  that converts. The shown text stays exact.
- `.precision(.fractionLength(n))` rounds silently (half-even): `0.129` EUR shows as
  `€0.13`. Call `money.requireEntryPrecision()` before display, or show the value at
  the scale its contract states. A precision failure is a defect, not a display case.

## Format

Each target formats an amount with its own formatter. Find the formatters with
`rg -n --glob '*.swift' 'FormatStyle\.Currency|\.currency\(code' Sources App Widgets`.
Use the formatter of the target that you edit:

- `VeyrandiUI`: `Localizer.money(_:signed:)` makes the strings for sentences
  and labels; it adds a sign only when `signed` is true. `HeroFigure.parts(for:locale:)`
  makes attributed runs with a role for each run and the hidden variant. By default
  it shows the sign of a change, such as the Overview Difference, with a plus sign.
  A level, such as a net worth, passes `signed: false`, so only a negative value
  shows a sign.
- Widgets: `SystemSurfaceText.money(_:precision:signed:)` in `Widgets/Shared`. It also makes
  the hidden mask and the spoken amount.
- Intents and Wallet payment (`App/SystemSurfaces/Intents`, `App/Purchases`): a
  `.currency(code:)` style at the call site. Use `.precision(.fractionLength(minorUnits))` on it; `FinanceEntities.swift` does, and `RecordWalletPaymentIntent.swift` does not yet.
- Notifications: `NativeUpcomingDueNotificationCodec.money(_:locale:)` in `Sources/VeyrandiIntegrations/Notifications`.

The base style is below. Its value is final: it already has the currency precision.

```swift
func amountText(_ money: Money, signed: Bool, locale: Locale) -> String {
    var style = Decimal.FormatStyle.Currency(code: money.currency.code, locale: locale)
        .precision(.fractionLength(money.currency.minorUnits))
    if signed { style = style.sign(strategy: .always(showZero: false)) }
    return money.amount.decimalValue.formatted(style).replacingOccurrences(of: "-", with: "\u{2212}")
}
```

- Reuse the formatter of the target. Add no new copy of the style in a target
  that has one. When two view types in one target need the same amount text, use one shared,
  tested formatter.
- Read the locale from `@Environment(\.locale)`. The currency comes from the
  `Money`. A locale change never changes the stored amount or its currency.
- The system sets the symbol position and the separators. Do not build them by hand.
  Observed strings are in [observed formats](references/observed-formats.md).
- A symbol can be ambiguous: `en_US` writes `$` and `en_GB` writes `US$` for USD;
  `ru_RU` writes `$`. Where the screen can show two currencies with one symbol,
  use the ISO code (`.presentation(.isoCode)`), as F-083 requires. The owner has not
  set an exact rule for when a code replaces a symbol: record your choice in the
  change's `design.md`.
- Do not use compact names such as `1.2M`. DESIGN.md allows whole units on a compact
  surface, not abbreviations. Ask the owner first.

## Surfaces

| Surface | Use | Notes |
| --- | --- | --- |
| Hero figure | `HeroFigure(.amount(money), size: .lead or .card)` | Shrinks as one unit; never truncates |
| Row, detail, list | `amountText` with `.monospacedDigit()` | Sign and color by record type (DESIGN.md section 6) |
| Summary sentence | `Localizer.money` in a typed placeholder | One localized string for each sentence |
| Chart axis or label | Whole units allowed | Exact value in the accessible value and the detail |
| Widget | Small and Lock Screen: whole units; medium and large: the exact amount | DESIGN.md section 16; the accessible value is exact; on a locked device and in hidden mode the system mask covers the amount (owner decision 2026-11-22, not built) |
| Percent | `percentText` in the reference | The domain rounds; the view only formats |

A row keeps the whole amount on one line: give the amount `.fixedSize()` and let
the title wrap. At an accessibility text size, stack the title above the amount
([ios-accessibility patterns](../ios-accessibility/references/swiftui-patterns.md#focus-larger-text-and-input)).

## Life-time unit

A figure that follows the display unit uses the renderer in
`Sources/VeyrandiUI/Figures/FigureRenderer.swift`: declare
`@Figures private var figures`, then ask `figures.text(NativeFigure(.dated(money, date),
as: .cost))`, or `figures.times(_:)` for a comparison block. A nil result means:
show money as before. Give the meaning of the money form (`cost`, `income`, `level`,
`change`); the renderer keeps its sign and wording. Do not read `\.lifeTimeUnit` or
`\.nativeLifeTime` in a view; `LifeTimeUnitReadersTests` keeps the list of the files
that may (change `extend-life-time-display`, in Git history).

These values keep money in each unit: unit prices and quotes, exchange and interest
rates, percents and shares, quantities, durations, amount entry fields, the review
of entered values before a save, an original-currency amount next to a converted
one, capital (investments, net worth), AI answers, notifications, exports, widgets,
and the Mac app.

## States

- **Zero** is a value: `€0.00` with no sign. **Unavailable** is not a value: a
  missing rate, missing data, or a loading result shows a state word or a sentence,
  never `0` (`.agents/skills/ios-ui-stress-test/references/financial-cases.md`).
- **Multiple currencies:** show original amounts with their currencies. A converted
  total states its basis. A missing rate gives the Incomplete or Estimate state of the
  owning specification; it does not give a number.
- **Negative:** U+2212, in the size, weight, and color of the digits.
- **Extreme:** an `ExactDecimal` has at most 38 significant digits. The system format
  kept all 38 digits in the observed test. Test the largest accepted amount at the
  smallest width and the largest text size.

## Hidden amounts

Read `@Environment(\.amountsHidden)`. In hidden mode, show the currency symbol in
locale order with `••••`, with no sign and no color: `HeroFigure.parts(for:
.hidden(currency), locale:)` writes `€••••` and `••••\u{00A0}€`. Hide direction words,
sign words, and sensitive derived facts, such as a percentile (DESIGN.md section 12).
The accessibility label says that amounts are hidden and contains no value. Follow [ios-privacy](../ios-privacy/SKILL.md) for
widgets, snapshots, previews, and the privacy cover.

## Amount input

Reuse `NativeLocalizedDecimalInput.parse(_:maximumFractionDigits:localeIdentifier:)`
in `Sources/VeyrandiApplication/Entry/`. It reads locale text and returns an `ExactDecimal`.
It throws on ambiguous text and on extra fraction digits. Test each new entry field against the
cases in [observed formats](references/observed-formats.md#input-parsing).
`ExactDecimal(_:)` accepts plain ASCII digits with an
optional leading `-` and at most one `.` with digits on both sides, and no group
separator (`DecimalText.normalize`). It removes leading and trailing zeros, so
`-1234.50` and `001` are accepted. The system parser is lenient: in `ru_RU` it reads the pasted text
`1234.56` as `123456`. On a parse failure, keep the draft.

Set the keyboard of a number field with `.fieldKeyboard(.decimalPad)`, not with
`.keyboardType`. Without it, the typed digits do not show in Arabic
([ADR 0067](../../../docs/adr/0067-veyrandi-ui.md#number-fields)).

## Tests

- Test formatting with Swift Testing, parameterized over EN and RU and the edge
  values, as `Tests/VeyrandiCardTests/HeroFigureTests.swift` does. Compare exact
  strings and write separators as `\u{00A0}` or `\u{202F}` escapes.
- Cover zero, negative, the largest accepted amount, a currency with other minor
  units, hidden mode, and an unavailable value. Select cases from
  `.agents/skills/ios-ui-stress-test/references/financial-cases.md`.
- A snapshot shows layout. A string test does not prove what VoiceOver speaks.
- The pattern and a typechecked test are in the reference.
