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
    }
#endif
