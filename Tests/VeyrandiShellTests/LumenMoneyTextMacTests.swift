#if os(macOS)
    import SwiftUI
    import Testing
    import VeyrandiCore
    import VeyrandiPresentation

    @MainActor struct LumenMoneyTextMacTests {
        private static func euro() throws -> Currency { try Currency(code: "EUR") }

        private static func money(_ amount: String) throws -> Money { try Money(amount, currency: euro()) }

        private static func render(_ text: LumenMoneyText, hidden: Bool = false) throws -> PresentationRender {
            try PresentationRender(
                text.environment(\.amountsHidden, hidden).environment(\.locale, Locale(identifier: "en_US")))
        }

        @Test func hiddenAmountsLookTheSameWhateverTheValue() throws {
            let large = try Self.render(LumenMoneyText(money: Self.money("987654.32")), hidden: true)
            #expect(try Self.render(LumenMoneyText(money: Self.money("9.99")), hidden: true) == large)
            #expect(try Self.render(LumenMoneyText(money: Self.money("-12.00"), signed: true), hidden: true) == large)
            #expect(try Self.render(LumenMoneyText(money: nil, currency: Self.euro()), hidden: true) == large)
            #expect(
                try Self.render(LumenMoneyText(money: Self.money("987654.32")))
                    != Self.render(LumenMoneyText(money: Self.money("9.99"))))
        }

        @Test func hiddenAmountsHideTheEstimateMarkAndTheTimeCost() throws {
            let hidden = try Self.render(LumenMoneyText(money: Self.money("66.00")), hidden: true)
            let estimated = try Self.render(LumenMoneyText(money: Self.money("66.00"), estimated: true), hidden: true)
            #expect(estimated == hidden)
            let timed = LumenMoneyText(money: try Self.money("66.00"), time: (shown: "3 h 20 min", spoken: "3 hours"))
            #expect(try Self.render(timed, hidden: true) == hidden)
        }

        @Test func anEstimateAddsItsMarkBeforeTheAmountAndTheTime() throws {
            let plain = try Self.render(LumenMoneyText(money: Self.money("66.00")))
            #expect(try Self.render(LumenMoneyText(money: Self.money("66.00"), estimated: true)).width > plain.width)
            let time = try Self.render(LumenMoneyText(money: nil, time: (shown: "3 h", spoken: "3 hours")))
            let estimate = try Self.render(LumenMoneyText(money: nil, time: (shown: "\u{2248}\u{00A0}3 h", spoken: "")))
            #expect(estimate.width > time.width)
            #expect(time != plain)
        }

        @Test func aMissingAmountWithNoCurrencyShowsAnUnavailableText() throws {
            let unavailable = try Self.render(LumenMoneyText(money: nil))
            #expect(unavailable.width > 0)
            #expect(try Self.render(LumenMoneyText(money: nil, currency: Self.euro())) == unavailable)
            #expect(try Self.render(LumenMoneyText(money: Self.money("0"))) != unavailable)
        }

        @Test func aSignedAmountShowsItsPlusSign() throws {
            let amount = try Self.money("412.80")
            let unsigned = try Self.render(LumenMoneyText(money: amount, size: .hero))
            #expect(try Self.render(LumenMoneyText(money: amount, size: .hero, signed: true)).width > unsigned.width)
            let zero = try Self.money("0")
            let signedZero = try Self.render(LumenMoneyText(money: zero, signed: true))
            #expect(try signedZero == Self.render(LumenMoneyText(money: zero)))
        }

        @Test func eachSizeIsSmallerThanTheSizeAboveIt() throws {
            let amount = try Self.money("1234.50")
            let hero = try Self.render(LumenMoneyText(money: amount, size: .hero))
            let card = try Self.render(LumenMoneyText(money: amount, size: .card))
            let row = try Self.render(LumenMoneyText(money: amount, size: .row))
            #expect(hero.height > card.height)
            #expect(card.height > row.height)
        }
    }
#endif
