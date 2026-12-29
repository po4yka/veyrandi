#if DEBUG
    #if os(iOS)
        import SwiftUI
        import VeyrandiCore
        import VeyrandiPresentation

        enum LumenLabMonthState: String, CaseIterable, Identifiable, Sendable {
            case calm
            case over
            case noBudget
            case noRate
            case hidden

            var id: String { rawValue }
        }

        enum LumenLabMonthVariant: String, CaseIterable, Identifiable, Sendable {
            case first = "a"
            case second = "b"
            case third = "c"

            var id: String { rawValue }
        }

        enum LumenLabMonthLaunch {
            static var variant: LumenLabMonthVariant {
                LumenLabLaunch.value("-lumen-lab-variant").flatMap(LumenLabMonthVariant.init) ?? .first
            }
            static var state: LumenLabMonthState { LumenLabMonthState(rawValue: LumenLabLaunch.state) ?? .calm }
            static var shadow: Bool { ProcessInfo.processInfo.arguments.contains("-lumen-lab-shadow") }
            static var scrub: Int? { LumenLabLaunch.value("-lumen-lab-scrub").flatMap(Int.init) }
        }

        struct LumenLabMonthText {
            let russian: Bool
            let locale: Locale

            init(_ locale: Locale) {
                self.locale = locale
                russian = locale.language.languageCode?.identifier == "ru"
            }

            func callAsFunction(_ english: String, _ russian: String) -> String { self.russian ? russian : english }

            func amount(_ value: Double) -> String {
                LumenLabMonthSample.money(value.rounded()).map { Localizer(locale: locale).money($0) } ?? ""
            }

            func date(_ day: Int, month: Int = 12) -> String {
                LumenLabMonthSample.date(day, month: month).formatted(.dateTime.day().month().shown(in: locale))
            }
        }

        struct LumenLabMonthSample {
            static let today = 18
            static let days = 31
            static let previousDays = 30
            static let limit = 1500.0
            static let previousBySameDay = 1105.0
            static let previousMonth = 1840.0

            private static let currentShape: [Double] = [
                42, 18, 65, 30, 120, 55, 22, 48, 90, 35, 60, 140, 25, 70, 38, 210, 66, 54,
            ]
            private static let previousShape: [Double] = [
                30, 55, 20, 80, 45, 25, 60, 110, 35, 40, 70, 28, 52, 95, 33, 48, 62, 90,
                40, 75, 120, 38, 66, 150, 44, 58, 70, 36, 82, 61,
            ]

            let state: LumenLabMonthState

            var hasBudget: Bool { state != .noBudget }
            var budgetSpent: Double { state == .over ? 1640 : 1020 }
            var left: Double { Self.limit - budgetSpent }
            var daysLeft: Int { Self.days - Self.today + 1 }
            var perDay: Double { (left / Double(daysLeft) * 100).rounded(.down) / 100 }
            var monthSpent: Double { state == .over ? 2180 : 1560 }
            var difference: Double { monthSpent - Self.previousBySameDay }

            var budgetCumulative: [Double] { Self.cumulative(Self.scaled(Self.currentShape, to: budgetSpent)) }
            var monthDaily: [Double] { Self.scaled(Self.currentShape, to: monthSpent) }
            var previousDaily: [Double] {
                let first = Self.previousShape.prefix(Self.today).reduce(0, +)
                let rest = Self.previousShape.dropFirst(Self.today).reduce(0, +)
                let head = Self.previousBySameDay / first
                let tail = (Self.previousMonth - Self.previousBySameDay) / rest
                return Self.previousShape.enumerated().map {
                    $0.offset < Self.today ? $0.element * head : $0.element * tail
                }
            }

            var reserve: LumenReserve {
                LumenReserve(
                    limit: Self.limit, days: Self.days, spent: budgetCumulative,
                    even: (1...Self.days).map { Self.limit * Double($0) / Double(Self.days) })
            }

            func left(after day: Int) -> Double { Self.limit - budgetCumulative[day] }

            static func money(_ value: Double) -> Money? {
                let cents = Int((abs(value) * 100).rounded())
                let text = "\(cents / 100)." + (cents % 100 < 10 ? "0" : "") + "\(cents % 100)"
                do {
                    return try Money(text, currency: .eur)
                } catch {
                    return nil
                }
            }

            static func date(_ day: Int, month: Int = 12) -> Date {
                var calendar = Calendar(identifier: .gregorian)
                calendar.timeZone = .gmt
                return calendar.date(from: DateComponents(year: 2026, month: month, day: day)) ?? .distantPast
            }

            static func cumulative(_ values: [Double]) -> [Double] {
                var total = 0.0
                return values.map {
                    total += $0
                    return total
                }
            }

            private static func scaled(_ values: [Double], to total: Double) -> [Double] {
                let sum = values.reduce(0, +)
                return values.map { $0 * total / sum }
            }
        }

        struct LumenLabMonthHero: View {
            let sample: LumenLabMonthSample
            @Environment(\.locale) private var locale

            var body: some View {
                let text = LumenLabMonthText(locale)
                VStack(alignment: .leading, spacing: 8) {
                    Text(verbatim: text("Spent in December", "Потрачено в декабре"))
                        .font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                    LumenMoneyText(money: LumenLabMonthSample.money(sample.monthSpent), size: .hero)
                    LumenHeroCurrent(
                        lit: sample.state == .over ? 4 : 12, mood: .neutral, pace: 0.58, spent: [], refill: 0
                    )
                    .accessibilityHidden(true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }

        struct LumenLabMonthControls: View {
            @Binding var variant: LumenLabMonthVariant
            @Binding var state: LumenLabMonthState
            let names: [LumenLabMonthVariant: String]

            var body: some View {
                VStack(alignment: .leading, spacing: 12) {
                    Picker(selection: $variant) {
                        ForEach(LumenLabMonthVariant.allCases) { Text(verbatim: names[$0] ?? $0.rawValue).tag($0) }
                    } label: {
                        Text(verbatim: "Variant")
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("lumenLab.month.variant")
                    Picker(selection: $state) {
                        ForEach(LumenLabMonthState.allCases) { Text(verbatim: $0.rawValue).tag($0) }
                    } label: {
                        Text(verbatim: "State")
                    }
                    .accessibilityIdentifier("lumenLab.month.state")
                }
                .lumenCard()
            }
        }
    #endif
#endif
