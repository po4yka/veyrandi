#if os(iOS)
    import Testing
    import UIKit
    import VeyrandiPresentation
    @testable import VeyrandiUI

    @MainActor struct LumenFigureContrastTests {
        @Test(arguments: [UIUserInterfaceStyle.light, .dark])
        func secondaryInkKeepsItsContrastOnTheCard(style: UIUserInterfaceStyle) throws {
            let ratio = try Self.contrast(ink: "ShellSecondaryLabel", on: "LumenCard", style: style, high: false)
            #expect(ratio >= 4.5, "The contrast of the secondary ink on the card is \(ratio).")
        }

        @Test(arguments: [UIUserInterfaceStyle.light, .dark], ["LumenCard", "LumenVeil", "LumenPage"])
        func increaseContrastInkKeepsSevenToOne(style: UIUserInterfaceStyle, ground: String) throws {
            let ratio = try Self.contrast(ink: "ShellSecondaryLabel", on: ground, style: style, high: true)
            #expect(ratio >= 7, "The Increase Contrast secondary ink on \(ground) is \(ratio).")
        }

        private static func contrast(ink: String, on ground: String, style: UIUserInterfaceStyle, high: Bool) throws
            -> Double
        {
            let traits = UITraitCollection {
                $0.userInterfaceStyle = style; $0.accessibilityContrast = high ? .high : .normal
            }
            let bundle = Bundle.presentation
            let back = try #require(UIColor(named: ground, in: bundle, compatibleWith: traits)).resolvedColor(
                with: traits)
            let front = try #require(UIColor(named: ink, in: bundle, compatibleWith: traits)).resolvedColor(
                with: traits)
            let base = Self.components(back)
            try #require(base.alpha == 1, "\(ground) is opaque in this appearance.")
            let text = Self.components(front)
            let blended = (0..<3).map { text.rgb[$0] * text.alpha + base.rgb[$0] * (1 - text.alpha) }
            let first = Self.luminance(base.rgb)
            let second = Self.luminance(blended)
            return (max(first, second) + 0.05) / (min(first, second) + 0.05)
        }

        private static func components(_ color: UIColor) -> (rgb: [Double], alpha: Double) {
            var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
            color.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
            return ([Double(red), Double(green), Double(blue)], Double(alpha))
        }

        private static func luminance(_ color: [Double]) -> Double {
            let values = color.map { $0 <= 0.04045 ? $0 / 12.92 : pow(($0 + 0.055) / 1.055, 2.4) }
            return 0.2126 * values[0] + 0.7152 * values[1] + 0.0722 * values[2]
        }
    }
#endif

#if os(macOS)
    import Foundation
    import SwiftUI
    import Testing
    import VeyrandiCore
    import VeyrandiPresentation

    @testable import VeyrandiUI

    @MainActor
    struct MoneyRenderingMacTests {
        private let english = Locale(identifier: "en_US")
        private let russian = Locale(identifier: "ru_RU")

        private func pixels(_ content: some View, locale: Locale, hidden: Bool = false) throws -> Data {
            let view =
                content
                .frame(width: 360)
                .environment(\.locale, locale)
                .environment(\.amountsHidden, hidden)
                .environment(\.colorScheme, .light)
                .transaction { $0.disablesAnimations = true }
            let image = try #require(ImageRenderer(content: view).cgImage)
            let bitmap = try #require(
                CGContext(
                    data: nil, width: image.width, height: image.height, bitsPerComponent: 8,
                    bytesPerRow: image.width * 4, space: CGColorSpaceCreateDeviceRGB(),
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
            bitmap.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
            let bytes = try #require(bitmap.data)
            let result = Data(bytes: bytes, count: bitmap.height * bitmap.bytesPerRow)
            #expect(result.contains { $0 > 0 })
            return result
        }

        @Test(arguments: [LumenMoneyText.Size.hero, .card, .row])
        func hiddenPixelsDiscloseNeitherValueSignEstimateNorTime(size: LumenMoneyText.Size) throws {
            let loss = try Money("-123456789.56", currency: .eur)
            let gain = try Money("12.34", currency: .eur)
            let negative = LumenMoneyText(money: loss, size: size, signed: true, estimated: true)
            let positive = LumenMoneyText(money: gain, size: size, signed: true)
            let equivalent = LumenMoneyText(money: gain, size: size, time: ("≈\u{00A0}3 h", "About 3 hours"))
            for locale in [english, russian] {
                let mask = try pixels(
                    LumenMoneyText(money: nil, currency: .eur, size: size), locale: locale, hidden: true)
                for figure in [negative, positive, equivalent] {
                    let hidden = try pixels(figure, locale: locale, hidden: true)
                    let shown = try pixels(figure, locale: locale)
                    #expect(hidden == mask)
                    #expect(shown != hidden)
                }
                let plain = LumenMoneyText(money: gain, size: size, time: ("3 h", "3 hours"))
                #expect(try pixels(plain, locale: locale) != pixels(equivalent, locale: locale))
            }
        }

        @Test func unavailableZeroAndTheCurrencyAreDistinctOnScreen() throws {
            let missing = LumenMoneyText(money: nil, currency: .eur)
            let zero = try Money("0", currency: .eur)
            let euros = LumenMoneyText(money: zero, signed: true)
            let pixelsOfZero = try pixels(euros, locale: english)
            #expect(try pixels(missing, locale: english) != pixelsOfZero)
            #expect(try pixels(LumenMoneyText(money: zero, currency: .usd), locale: english) == pixelsOfZero)
            #expect(try pixels(euros, locale: russian) != pixelsOfZero)
            let dollars = LumenMoneyText(money: try Money("0", currency: .usd))
            #expect(try pixels(dollars, locale: english) != pixelsOfZero)
            #expect(try pixels(dollars, locale: english, hidden: true) != pixels(euros, locale: english, hidden: true))
        }

        @Test func threeMinorDigitsRemainVisibleUntilTheAmountIsHidden() throws {
            let currency = try Currency(code: "KWD")
            let first = LumenMoneyText(money: try Money("12.345", currency: currency), size: .row)
            let next = LumenMoneyText(money: try Money("12.346", currency: currency), size: .row)
            #expect(try pixels(first, locale: russian) != pixels(next, locale: russian))
            #expect(try pixels(first, locale: russian, hidden: true) == pixels(next, locale: russian, hidden: true))
        }

        @Test(arguments: [
            ("en_US", "USD", "-12.34", "−$12.34", "−12.34 US dollars"),
            ("ru_RU", "USD", "-12.34", "−12,34\u{00A0}$", "−12,34 доллара США"),
            ("ru_RU", "EUR", "12.34", "+12,34\u{00A0}€", "+12,34 евро"),
            ("en_US", "EUR", "0", "€0.00", "0.00 euros"),
            ("en_US", "JPY", "123", "+¥123", "+123 Japanese yen"),
        ])
        func spokenAmountsKeepTheSignAndNameTheCurrency(
            language: String, code: String, amount: String, shown: String, spoken: String
        ) throws {
            let locale = Locale(identifier: language)
            let money = try Money(amount, currency: Currency(code: code))
            let parts = LumenFigureParts.parts(
                money, currency: money.currency, hidden: false, signed: true, locale: locale)
            #expect(String(parts.characters) == shown)
            #expect(LumenFigureParts.spoken(money, signed: true, locale: locale) == spoken)
        }

        private func summary(_ phase: DifferenceSummary.Phase, hidden: Bool = false) -> DifferenceSummary {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = .gmt
            let start = Date(timeIntervalSince1970: 1_790_208_000)
            return DifferenceSummary(
                period: .init(start: start, end: start.addingTimeInterval(86400), calendar: calendar, timing: .past),
                currency: .eur, isHidden: hidden, phase: phase)
        }

        private func card(_ summary: DifferenceSummary, surface: DifferenceCardSurface = .page) throws -> Data {
            try pixels(
                DifferenceCard(summary: summary, surface: surface) { _ in Issue.record("Rendering sent a card action")
                },
                locale: english, hidden: summary.isHidden)
        }

        @Test func hiddenCashFlowRemovesTheCategoryFromTheCardAndItsAccessibleActions() throws {
            func spending(_ amount: String, name: String) throws -> DifferenceSummary.Phase {
                let chip = SummaryChip(kind: .category(.init(), color: .blue), name: name, glyph: "bus")
                let expense = try Money(amount, currency: .eur)
                return .loaded(
                    .init(
                        difference: expense.negated(), income: nil, expense: .init(amount: expense),
                        largest: [.init(chip: chip, amount: expense)]))
            }
            let bus = try spending("12.34", name: "Transit")
            let other = try spending("9876.54", name: "Other expense")
            let shown = summary(bus)
            let hidden = summary(bus, hidden: true)
            let masked = summary(other, hidden: true)
            let label = DifferenceCardContent(summary: hidden, locale: english)
            #expect(DifferenceCardContent(summary: shown, locale: english).accessibilityLabel.contains("Transit"))
            #expect(
                label.accessibilityLabel == DifferenceCardContent(summary: masked, locale: english).accessibilityLabel)
            #expect(label.accessibilityLabel.contains("Amounts are hidden."))
            #expect(!label.accessibilityLabel.contains("Transit"))
            #expect(!label.accessibilityLabel.contains("12.34"))
            #expect(label.menu.map(\.intent) == [.openDetail, .showAmounts])
            for surface in [DifferenceCardSurface.lead, .page] {
                let mask = try card(hidden, surface: surface)
                #expect(try card(masked, surface: surface) == mask)
                #expect(try card(shown, surface: surface) != mask)
            }
        }

        @Test func emptyFailedAndLoadingCardsHaveDistinctContentAndActions() throws {
            let loading = summary(.loading)
            let failed = summary(.failed)
            let empty = summary(.loaded(.init(difference: try Money("0", currency: .eur), income: nil, expense: nil)))
            #expect(DifferenceCardContent(summary: loading, locale: english).action == nil)
            #expect(DifferenceCardContent(summary: failed, locale: english).action?.intent == .retry)
            #expect(DifferenceCardContent(summary: empty, locale: english).action?.intent == .addTransaction)
            let frames = try [loading, failed, empty].map { try card($0) }
            #expect(Set(frames).count == 3)
        }

        @Test func chipContrastAndMotionRenderDistinctFrames() throws {
            func chip(
                _ form: LumenChipPaint.Form, neutral: Bool = false, cast: LumenChipCast = .rest
            ) throws -> Data {
                let paint = LumenChipPaint(
                    form: form, dark: false, body: .blue, lit: .cyan, neutral: neutral, pixel: 1, cast: cast)
                let mark = Text(verbatim: "T").customAttribute(ChipGlyphMark())
                let name = Text("\(mark) Transit").customAttribute(ChipMark())
                let sentence = Text("Most spent on \(name).").font(.system(size: 20))
                    .textRenderer(ChipRenderer(paint: paint, light: .init(dx: 0, dy: 1), unit: 20, mirrored: false))
                return try pixels(sentence, locale: english)
            }
            let lit = try chip(.lit)
            let neutral = try chip(.lit, neutral: true)
            let flat = try chip(.flat)
            let outlined = try chip(.outlined)
            #expect(Set([lit, neutral, flat, outlined]).count == 4)
            let arriving = try chip(.lit, cast: .init(role: .arriving, ease: 0.5))
            let leaving = try chip(.lit, cast: .init(role: .leaving, ease: 0.5))
            #expect(Set([lit, arriving, leaving]).count == 3)
            let calm = try chip(.lit, cast: .init(role: .arriving, ease: 0.5, calm: true))
            #expect(calm != arriving)
        }
    }
#endif
