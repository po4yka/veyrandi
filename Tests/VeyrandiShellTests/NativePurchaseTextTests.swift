#if os(iOS)
    import Foundation
    import Testing
    import VeyrandiCore

    @testable import VeyrandiApplication
    @testable import VeyrandiUI

    struct NativePurchaseTextTests {
        private func text(
            _ locale: String, hidden: Bool, figures: FigureRenderer? = nil, today: FinancialDate? = nil
        ) -> NativePurchaseText {
            NativePurchaseText(locale: Locale(identifier: locale), hidden: hidden, figures: figures, today: today)
        }

        @Test(
            "A hidden price keeps its currency symbol, with no digit and no sign",
            arguments: [("en_US", "€••••"), ("ru_RU", "••••\u{00A0}€")])
        func hiddenPriceKeepsTheSymbol(locale: String, expected: String) throws {
            let hidden = text(locale, hidden: true)
            for amount in ["80", "-80", "0"] {
                let price = try Money(amount, currency: Currency(code: "EUR"))
                #expect(hidden.money(price) == expected)
                #expect(hidden.signed(price) == expected)
                #expect(hidden.amount(price).shown == expected)
            }
            #expect(hidden.money(nil).isEmpty)
        }

        @Test("VoiceOver says that amounts are hidden and gets no value")
        func hiddenPriceIsNotSpoken() throws {
            let price = try Money("80", currency: Currency(code: "EUR"))
            #expect(text("en_US", hidden: true).amount(price).spoken == "Amounts are hidden")
            #expect(text("en_US", hidden: true).spokenMoney(price) == "Amounts are hidden")
            let shown = text("en_US", hidden: false).amount(price)
            #expect(shown.shown == "€80.00")
            #expect(shown.spoken == "€80.00")
        }

        @Test("A hidden price in life time shows no time")
        func hiddenPriceShowsNoTime() throws {
            let euro = try Currency(code: "EUR")
            let basis = try #require(
                NativeLifeTime(settings: .init(payPerHour: Money("20", currency: euro)), jobs: [], rates: nil))
            let locale = Locale(identifier: "en_US")
            let figures = FigureRenderer(selected: true, lifeTime: basis, hidden: true, locale: locale)
            let day = try FinancialDate(year: 2026, month: 12, day: 25)
            let hidden = text("en_US", hidden: true, figures: figures, today: day)
            #expect(try hidden.amount(Money("30", currency: euro)).shown == "€••••")
        }

        private func after(_ shown: String, exact: String, estimated: Bool) throws -> NativeEnvelopeAfter {
            let euro = try Currency(code: "EUR")
            let period = try FinancialDateRange(
                start: FinancialDate(year: 2026, month: 10, day: 1), end: FinancialDate(year: 2026, month: 10, day: 31))
            let remaining = try Money("10.00", currency: euro)
            let envelope = NativeEnvelope(
                name: "Household", period: period, remaining: remaining,
                exactRemaining: MoneyCalculations.quantity(remaining))
            let money = try Money(shown, currency: euro)
            let exactAfter = ExactQuantity(
                value: ExactRational(try ExactDecimal(exact)), unit: MoneyCalculations.quantity(money).unit)
            return NativeEnvelopeAfter(envelope: envelope, after: money, exactAfter: exactAfter, isEstimated: estimated)
        }

        @Test("An overrun of 0.004 that shows as 0.00 is over the budget, with the approximate mark")
        func overByLessThanACent() throws {
            let value = try after("0.00", exact: "-0.004", estimated: true)
            let shown = text("en_US", hidden: false)
            #expect(shown.envelope(value) == ("Over by ≈\u{00A0}€0.00", "Over by about 0.00 euros"))
            #expect(
                shown.envelope(value, confirmed: true)
                    == (
                        "Over Household by ≈\u{00A0}€0.00 if confirmed",
                        "Over Household by about 0.00 euros if confirmed"
                    ))
            #expect(text("ru_RU", hidden: false).envelope(value).shown.hasPrefix("Перерасход ≈\u{00A0}0,00"))
        }

        @Test("A converted price gives an approximate amount left, and an exact one gives none")
        func convertedPriceIsApproximate() throws {
            let shown = text("en_US", hidden: false)
            #expect(
                shown.envelope(try after("90.00", exact: "90.00", estimated: true))
                    == ("≈\u{00A0}€90.00 left in Household", "About 90.00 euros left in Household"))
            #expect(
                shown.envelope(try after("90.00", exact: "90.00", estimated: false))
                    == ("€90.00 left in Household", "90.00 euros left in Household"))
        }

        @Test("A hidden amount left shows no approximate mark and speaks no value")
        func hiddenEnvelopeHasNoMark() throws {
            let line = text("en_US", hidden: true).envelope(try after("0.00", exact: "-0.004", estimated: true))
            #expect(line == ("Over by €••••", "Over by Amounts are hidden"))
        }
    }
#endif
