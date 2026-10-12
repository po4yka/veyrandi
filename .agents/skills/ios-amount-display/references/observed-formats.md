# Observed amount formats

These strings come from a probe on 2026-10-12 on the Mac host (Xcode 27.0 toolchain,
`Decimal.FormatStyle`). The iOS Simulator uses the same formatting data in normal
cases, but a test on the target is the proof. Do not copy these strings into
production code: let the system format, and use them as test expectations only after
a test on the target confirms them. `<U+00A0>` is a no-break space, `<U+202F>` a
narrow no-break space, `<U+20AC>` the euro sign, and `<U+20BD>` the ruble sign. The
system writes a hyphen-minus; the project formatters change it to U+2212.

## Currency

Style: `Decimal.FormatStyle.Currency(code:locale:).precision(.fractionLength(2))`.
The signed column adds `.sign(strategy: .always(showZero: false))`.

| Locale | Code | -1234.5 | +2031.78 signed | 0 signed | 1234.5, `.presentation(.isoCode)` |
| --- | --- | --- | --- | --- | --- |
| en_US | EUR | `-<U+20AC>1,234.50` | `+<U+20AC>2,031.78` | `<U+20AC>0.00` | `EUR<U+00A0>1,234.50` |
| en_US | USD | `-$1,234.50` | `+$2,031.78` | `$0.00` | `USD<U+00A0>1,234.50` |
| en_US | RUB | `-RUB<U+00A0>1,234.50` | `+RUB<U+00A0>2,031.78` | `RUB<U+00A0>0.00` | `RUB<U+00A0>1,234.50` |
| en_US | GEL | `-GEL<U+00A0>1,234.50` | `+GEL<U+00A0>2,031.78` | `GEL<U+00A0>0.00` | `GEL<U+00A0>1,234.50` |
| en_GB | USD | `-US$1,234.50` | `+US$2,031.78` | `US$0.00` | `USD<U+00A0>1,234.50` |
| ru_RU | EUR | `-1<U+00A0>234,50<U+00A0><U+20AC>` | `+2<U+00A0>031,78<U+00A0><U+20AC>` | `0,00<U+00A0><U+20AC>` | `1<U+00A0>234,50<U+00A0>EUR` |
| ru_RU | USD | `-1<U+00A0>234,50<U+00A0>$` | `+2<U+00A0>031,78<U+00A0>$` | `0,00<U+00A0>$` | `1<U+00A0>234,50<U+00A0>USD` |
| ru_RU | RUB | `-1<U+00A0>234,50<U+00A0><U+20BD>` | `+2<U+00A0>031,78<U+00A0><U+20BD>` | `0,00<U+00A0><U+20BD>` | `1<U+00A0>234,50<U+00A0>RUB` |
| ru_RU | GEL | `-1<U+00A0>234,50<U+00A0>GEL` | `+2<U+00A0>031,78<U+00A0>GEL` | `0,00<U+00A0>GEL` | `1<U+00A0>234,50<U+00A0>GEL` |

Other observations:

- The Russian group separator was U+00A0, not U+202F. Test with the escape that the
  target writes; do not normalize separators.
- `12345678901234567890123456789012345.678` EUR in en_US kept all 38 digits:
  `<U+20AC>12,345,678,901,234,567,890,123,456,789,012,345.678`.
- Rounding by `.fractionLength(2)` is half-even and silent: `1.005` gives `€1.00`,
  `1.015` and `1.025` give `€1.02`, and `0.129` gives `€0.13`.
- Whole units (`.fractionLength(0)`) of 1234.56 EUR: `1<U+00A0>235<U+00A0><U+20AC>` in
  ru_RU and `€1,235` in en_US. They round; use them only where DESIGN.md allows whole
  units, with an exact accessible value.
- `.presentation(.fullName)` writes `-12.50 euros` in en_US and `-12,50 евро` in
  ru_RU. Spoken text belongs to the accessibility patterns.

## Percent

`Decimal.FormatStyle.Percent` writes `45.12%` and `45%` in en_US, and
`45,12<U+00A0>%` and `45<U+00A0>%` in ru_RU. DESIGN.md section 4 asks for a narrow
no-break space (U+202F) before the sign in Russian, and the mockups write U+202F.
The system writes U+00A0, so the project needs this step:

```swift
/// A percent that the domain has already rounded, for example a tile share after the largest-remainder step.
func percentText(_ fraction: Decimal, fractionDigits: Int, locale: Locale) -> String {
    let text = fraction.formatted(.percent.precision(.fractionLength(fractionDigits)).locale(locale))
    guard locale.language.languageCode == .russian else { return text }
    return text.replacingOccurrences(of: "\u{00A0}%", with: "\u{202F}%")
}
```

A compact tile shows whole percents whose parts add up to 100% (largest remainder).
That allocation is domain work. If each share is rounded by the formatter, the parts
do not always add up to 100%.

## Input parsing

`Decimal(_:format:)` with `Decimal.FormatStyle(locale:)` is lenient:

| Locale | Input | Result |
| --- | --- | --- |
| ru_RU | `1 234,56`, `1<U+00A0>234,56`, `1<U+202F>234,56`, `1234,56` | 1234.56 |
| ru_RU | `1234.56` | 123456 (wrong) |
| ru_RU | `1,234.56` | 1.234 (wrong) |
| en_US | `1,234.56`, `1234.56` | 1234.56 |
| en_US | `1234,56` | 123456 (wrong) |
| en_US | `1.234,56` | 1.234 (wrong) |

A Veyrandi amount parser must accept the locale form with any of the three spaces as
a group separator, and reject the wrong rows above, text with more fraction digits
than the currency allows, and empty text. It keeps the draft and states the problem.
It gives `ExactDecimal(_:)` plain ASCII digits with an optional leading `-` and one
`.`, such as `-1234.56`. Put each row of
this table in its tests.

## Test pattern

This test typechecked and passed against `VeyrandiCore` on the Mac host, and the
code built for an iOS 26.0 Simulator target. `amountText` is the formatter in the
skill; `displayable` calls `money.requireEntryPrecision()`.

```swift
@Suite("Amount text")
struct AmountTextTests {
    @Test(
        "Exact amounts keep their sign, separators, and symbol position",
        arguments: [
            ("-1234.50", "en_US", "−€1,234.50"),
            ("-1234.50", "ru_RU", "−1\u{00A0}234,50\u{00A0}€"),
            ("0", "en_US", "€0.00"),
            ("9876543.21", "ru_RU", "9\u{00A0}876\u{00A0}543,21\u{00A0}€"),
        ]
    )
    func exactAmount(amount: String, locale: String, expected: String) throws {
        let money = try Money(amount, currency: .eur)
        #expect(amountText(money, signed: false, locale: Locale(identifier: locale)) == expected)
    }

    @Test("An amount finer than the currency precision is not shown")
    func excessPrecision() throws {
        #expect(throws: DomainValidationError.self) { try displayable(Money("0.129", currency: .eur)) }
    }

    @Test("Russian percents use a narrow no-break space")
    func russianPercent() {
        #expect(percentText(Decimal(string: "0.4512")!, fractionDigits: 2, locale: Locale(identifier: "ru_RU")) == "45,12\u{202F}%")
    }
}
```
